extends Node3D
## Seviye 0 dünyası: labirent, duvar/zemin/tavan malzemeleri, lambalar,
## çıkış kapısı ve badem suyu şişeleri. Aynı seed her bilgisayarda aynı haritayı üretir.

const CELL := 4.0
const WALL_H := 3.0
const WALL_T := 0.25
const EXTRA_OPEN := 0.38
const BROKEN_LIGHT := 0.08
const FLICKER_CHANCE := 0.14
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var grid := 22
var rng := RandomNumberGenerator.new()
var fx_rng := RandomNumberGenerator.new()
var east := []
var south := []
var start_cell := Vector2i.ZERO
var exit_pos := Vector3.ZERO
var bottles: Array = []
var lights: Array = []
var env: Environment
var demo := false
var demo_cam: Camera3D

var _demo_path: Array = []

# Sınıf (yakalanınca gidilen ceza odası)
const CLASS_ORIGIN := Vector3(-400.0, 0.0, -400.0)
var class_seat := Vector3.ZERO
var class_teacher_pos := Vector3.ZERO
var class_origin := CLASS_ORIGIN
var class_lights: Array = []
var _poster_note: Label3D
var _wall_crack: MeshInstance3D
var _wall_number: Label3D

# Hikaye
const Story := preload("res://scripts/story.gd")
var story_node: Node3D
var story_page := -1          # bu katmandaki günlük sayfası (0..8), yoksa -1
var elif_node: Node3D
var batteries: Array = []
var _elif_wave_arm: Node3D
var _story_t := 0.0
var board_label: Label3D

# Bahçe (beden eğitimi dersi)
const GARDEN_ORIGIN := Vector3(-400.0, 0.0, -300.0)
var garden_spot := Vector3.ZERO
var garden_coach_pos := Vector3.ZERO
var clock_label: Label3D
var wall_mat: ShaderMaterial
var floor_mat: ShaderMaterial
var ceil_mat: ShaderMaterial
var panel_mat: StandardMaterial3D
var dark_panel_mat: StandardMaterial3D


var broken_chance := 0.3
var flicker_chance := 0.15
var ambient_energy := 0.15
var bottle_count := 6
var corridor := false
var hides: Array = []   # [merkez, yarı_x, yarı_z] masa altı saklanma alanları
var _walls_body: StaticBody3D

# Görev modu
var fuses: Array = []
var fuse_box_pos := Vector3.ZERO
var exit_unlocked := true
var _exit_sign: Label3D
var exit_door: Node3D
var exit_leaf: Node3D
var exit_inward := Vector3(0, 0, 1)
var exit_portal := Vector3.ZERO
var exit_open := false
var _portal_light: OmniLight3D
var _exit_light: OmniLight3D
var _box_light: OmniLight3D
var _box_lamp_mat: StandardMaterial3D

# Katman teması (her katman farklı görünür ve farklı yapıdadır)
var theme_id := 1
var theme_name := ""
var wall_h := 3.0
var extra_open := 0.38
var pillars := false
var th: Dictionary = {}

const PANEL_GUC := 1.7
const PARCA := 2.0 * CELL        # duvar/zemin parça boyu: her parçaya az lamba düşer (mobil sınırı 8)
var kesinti := false             # elektrik kesintisi: bütün lambalar söner
var _kesinti_t := 50.0
var _aydin := 0.0
var _parcalar := {}


## dark_level: 0 (menü) .. 5 (en karanlık katman)
func build(seed_value: int, grid_size: int, is_demo: bool, quality: int, dark_level: int = 1, mission_count: int = 0) -> void:
	broken_chance = minf(0.55 + 0.03 * dark_level, 0.85)
	flicker_chance = 0.24 + 0.02 * dark_level
	ambient_energy = maxf(0.026 - 0.002 * dark_level, 0.008)
	theme_id = clampi(dark_level, 1, 10)
	th = _theme(theme_id)
	theme_name = str(th["name"])
	wall_h = float(th["wall_h"])
	extra_open = float(th["open"])
	pillars = bool(th["pillars"])
	corridor = bool(th.get("corridor", false))
	if corridor:
		broken_chance = 0.04
		flicker_chance = 0.12
		ambient_energy = 0.05
	grid = grid_size
	demo = is_demo
	rng.seed = seed_value
	fx_rng.randomize()
	_make_materials()
	if corridor:
		_generate_corridor()
	else:
		_generate_maze()
	_build_level()
	_setup_environment()
	start_cell = Vector2i(0, 0) if corridor else random_cell()
	_place_exit()
	_place_bottles(bottle_count)
	if not demo and not corridor:
		_place_hides()
	if not demo:
		_place_decor()
	if not demo and not corridor and theme_id >= 1 and theme_id <= Story.PAGE_COUNT:
		_place_story_page(theme_id - 1)
	if not demo and corridor:
		_place_corridor_notes()
		_build_elif()
	if mission_count > 0:
		_build_mission(mission_count)
	if not demo and not corridor:
		_place_batteries(maxi(2, grid * grid / 70))
	if not demo:
		_build_classroom()
		_build_garden()
	apply_quality(quality)
	_cull_small(self)
	if demo:
		_setup_demo_cam()


# ---------------------------------------------------------------- labirent

func _generate_maze() -> void:
	east.clear()
	south.clear()
	for x in grid:
		east.append([])
		south.append([])
		for y in grid:
			east[x].append(true)
			south[x].append(true)
	var visited := {}
	var stack: Array[Vector2i] = [Vector2i(0, 0)]
	visited[Vector2i(0, 0)] = true
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var nbrs: Array[Vector2i] = []
		for d in DIRS:
			var n: Vector2i = c + d
			if in_grid(n) and not visited.has(n):
				nbrs.append(n)
		if nbrs.is_empty():
			stack.pop_back()
		else:
			var n2: Vector2i = nbrs[rng.randi_range(0, nbrs.size() - 1)]
			_open_between(c, n2)
			visited[n2] = true
			stack.append(n2)
	for x in grid:
		for y in grid:
			if x < grid - 1 and east[x][y] and rng.randf() < extra_open:
				east[x][y] = false
			if y < grid - 1 and south[x][y] and rng.randf() < extra_open:
				south[x][y] = false


## Son bölüm: tek, dümdüz ve upuzun bir koridor (x = 0 sütunu).
func _generate_corridor() -> void:
	east.clear()
	south.clear()
	for x in grid:
		east.append([])
		south.append([])
		for y in grid:
			east[x].append(true)
			south[x].append(x != 0 or y == grid - 1)


func in_grid(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < grid and c.y < grid


func _open_between(a: Vector2i, b: Vector2i) -> void:
	if b.x == a.x + 1:
		east[a.x][a.y] = false
	elif b.x == a.x - 1:
		east[b.x][b.y] = false
	elif b.y == a.y + 1:
		south[a.x][a.y] = false
	else:
		south[b.x][b.y] = false


func can_move(c: Vector2i, n: Vector2i) -> bool:
	if not in_grid(n):
		return false
	if n.x == c.x + 1:
		return not east[c.x][c.y]
	if n.x == c.x - 1:
		return not east[n.x][n.y]
	if n.y == c.y + 1:
		return not south[c.x][c.y]
	if n.y == c.y - 1:
		return not south[n.x][n.y]
	return false


func cell_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (c.y + 0.5) * CELL)


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x / CELL)), 0, grid - 1), clampi(int(floor(p.z / CELL)), 0, grid - 1))


func random_cell() -> Vector2i:
	return Vector2i(rng.randi_range(0, grid - 1), rng.randi_range(0, grid - 1))


func fx_random_cell() -> Vector2i:
	return Vector2i(fx_rng.randi_range(0, grid - 1), fx_rng.randi_range(0, grid - 1))


func fx_random_cell_near(c: Vector2i, r: int) -> Vector2i:
	return Vector2i(clampi(c.x + fx_rng.randi_range(-r, r), 0, grid - 1), clampi(c.y + fx_rng.randi_range(-r, r), 0, grid - 1))


func bfs_dist(from: Vector2i) -> Dictionary:
	var dist := {}
	dist[from] = 0
	var q: Array[Vector2i] = [from]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d in DIRS:
			var n: Vector2i = c + d
			if not dist.has(n) and can_move(c, n):
				dist[n] = dist[c] + 1
				q.append(n)
	return dist


func bfs_path(from: Vector2i, to: Vector2i) -> Array:
	var prev := {}
	prev[from] = from
	var q: Array[Vector2i] = [from]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		if c == to:
			break
		for d in DIRS:
			var n: Vector2i = c + d
			if not prev.has(n) and can_move(c, n):
				prev[n] = c
				q.append(n)
	var path: Array = []
	if not prev.has(to):
		return path
	var cur := to
	while cur != from:
		path.push_front(cur)
		cur = prev[cur]
	return path


## Verilen konumdan yol olarak uzak, rastgele bir hücre.
func far_cell(from_pos: Vector3, min_steps: int) -> Vector2i:
	var dist := bfs_dist(world_to_cell(from_pos))
	var cands: Array[Vector2i] = []
	for k in dist:
		if dist[k] >= min_steps:
			cands.append(k)
	if cands.is_empty():
		for k in dist:
			cands.append(k)
	return cands[fx_rng.randi_range(0, cands.size() - 1)]


# ---------------------------------------------------------------- malzemeler

const SHADER_HEAD := """
shader_type spatial;
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
uniform int quality = 2;
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	int oct = quality >= 1 ? 4 : 2;
	for (int i = 0; i < 4; i++) {
		if (i >= oct) { break; }
		v += a * vnoise(p); p *= 2.03; a *= 0.5;
	}
	return v;
}
// Kabartma (normal map) - sadece yüksek kalitede
vec3 bump_nm(vec2 uv, float scale, float strength) {
	float e = 0.35 / scale;
	float h = vnoise(uv * scale) + 0.5 * vnoise(uv * scale * 2.7);
	float hx = vnoise((uv + vec2(e, 0.0)) * scale) + 0.5 * vnoise((uv + vec2(e, 0.0)) * scale * 2.7);
	float hy = vnoise((uv + vec2(0.0, e)) * scale) + 0.5 * vnoise((uv + vec2(0.0, e)) * scale * 2.7);
	return normalize(vec3((h - hx) * strength, (h - hy) * strength, 1.0)) * 0.5 + 0.5;
}
"""

const WALL_FRAG := """
void fragment() {
	vec2 uv;
	if (abs(wnorm.x) > 0.5) { uv = wpos.zy; } else if (abs(wnorm.z) > 0.5) { uv = wpos.xy; } else { uv = wpos.xz; }
	// düz boyalı duvar: desen yok, sadece hafif leke ve kir
	vec3 col = vec3(0.80, 0.74, 0.46);
	col *= mix(0.82, 1.0, smoothstep(0.3, 0.62, fbm(uv * 0.45 + 13.0)));
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.6, wpos.y));
	col *= 0.97 + 0.03 * fbm(uv * 6.0);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 12.0, 0.4); }
	ROUGHNESS = 0.85;
}
"""

const FLOOR_FRAG := """
void fragment() {
	vec2 uv = wpos.xz;
	// düz zemin (halı yok): hafif lekeli, mat
	vec3 col = vec3(0.50, 0.44, 0.30);
	col *= mix(0.75, 1.0, smoothstep(0.3, 0.6, fbm(uv * 0.3 + 7.0)));
	col *= 0.96 + 0.04 * fbm(uv * 3.0);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 8.0, 0.3); }
	ROUGHNESS = 0.8;
}
"""

const CEIL_FRAG := """
void fragment() {
	vec2 uv = wpos.xz / 0.6;
	vec2 g = abs(fract(uv) - 0.5);
	float line = step(0.47, max(g.x, g.y));
	vec3 col = vec3(0.83, 0.80, 0.67) * (0.9 + 0.1 * fbm(uv * 4.0));
	col = mix(col, vec3(0.45, 0.42, 0.32), line);
	col *= mix(0.68, 1.0, smoothstep(0.3, 0.55, fbm(wpos.xz * 0.4 + 3.0)));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 18.0, 1.0); }
	ROUGHNESS = 0.95;
}
"""


func _shader_mat(frag: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = SHADER_HEAD + frag
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _make_materials() -> void:
	wall_mat = _shader_mat(th["wall"])
	floor_mat = _shader_mat(th["floor"])
	ceil_mat = _shader_mat(th["ceil"])
	panel_mat = StandardMaterial3D.new()
	panel_mat.albedo_color = Color(1, 1, 0.95)
	panel_mat.emission_enabled = true
	panel_mat.emission = th["panel"]
	panel_mat.emission_energy_multiplier = PANEL_GUC
	dark_panel_mat = StandardMaterial3D.new()
	dark_panel_mat.albedo_color = Color(0.35, 0.33, 0.28)


# ---------------------------------------------------------------- seviye

func _add_wall(center: Vector3, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = center
	_walls_body.add_child(col)
	# görüntü PARCA boyunda bölünür (desen dünya konumundan geldiği için ek yeri görünmez)
	var a := center - size * 0.5
	var b := center + size * 0.5
	for ix in range(floori(a.x / PARCA), ceili(b.x / PARCA)):
		for iz in range(floori(a.z / PARCA), ceili(b.z / PARCA)):
			var x0 := maxf(a.x, ix * PARCA)
			var x1 := minf(b.x, (ix + 1) * PARCA)
			var z0 := maxf(a.z, iz * PARCA)
			var z1 := minf(b.z, (iz + 1) * PARCA)
			if x1 - x0 < 0.001 or z1 - z0 < 0.001:
				continue
			var key := Vector2i(ix, iz)
			if not _parcalar.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				_parcalar[key] = st
			var bm := BoxMesh.new()
			bm.size = Vector3(x1 - x0, size.y, z1 - z0)
			_parcalar[key].append_from(bm, 0, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, center.y, (z0 + z1) * 0.5)))


func _begin_walls() -> void:
	_walls_body = StaticBody3D.new()
	add_child(_walls_body)
	_parcalar.clear()


func _end_walls() -> void:
	for key in _parcalar:
		var mi := MeshInstance3D.new()
		mi.mesh = _parcalar[key].commit()
		mi.material_override = wall_mat
		add_child(mi)
	_parcalar.clear()


## Zemin / tavan: PARCA boyunda karelere bölünmüş düzlem
func _duzlem(size: float, y: float, ters: bool, m: Material) -> void:
	var n := ceili(size / PARCA)
	for ix in n:
		for iz in n:
			var w := minf(PARCA, size - ix * PARCA)
			var d := minf(PARCA, size - iz * PARCA)
			var pm := PlaneMesh.new()
			pm.size = Vector2(w, d)
			pm.flip_faces = ters
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = m
			mi.position = Vector3(ix * PARCA + w * 0.5, y, iz * PARCA + d * 0.5)
			add_child(mi)


func _build_level() -> void:
	var size := grid * CELL
	var center := Vector3(size * 0.5, 0.0, size * 0.5)

	_duzlem(size, 0.0, false, floor_mat)
	var fb := StaticBody3D.new()
	var fc := CollisionShape3D.new()
	var fs := BoxShape3D.new()
	fs.size = Vector3(size, 1.0, size)
	fc.shape = fs
	fb.add_child(fc)
	fb.position = center + Vector3(0, -0.5, 0)
	add_child(fb)

	_duzlem(size, wall_h, true, ceil_mat)

	_begin_walls()
	_add_wall(Vector3(size * 0.5, wall_h * 0.5, 0.0), Vector3(size + WALL_T, wall_h, WALL_T))
	_add_wall(Vector3(size * 0.5, wall_h * 0.5, size), Vector3(size + WALL_T, wall_h, WALL_T))
	_add_wall(Vector3(0.0, wall_h * 0.5, size * 0.5), Vector3(WALL_T, wall_h, size + WALL_T))
	_add_wall(Vector3(size, wall_h * 0.5, size * 0.5), Vector3(WALL_T, wall_h, size + WALL_T))

	for x in grid - 1:
		var y := 0
		while y < grid:
			if east[x][y]:
				var y0 := y
				while y < grid and east[x][y]:
					y += 1
				var z0 := y0 * CELL
				var z1 := y * CELL
				_add_wall(Vector3((x + 1) * CELL, wall_h * 0.5, (z0 + z1) * 0.5), Vector3(WALL_T, wall_h, z1 - z0 + WALL_T))
			else:
				y += 1
	for y in grid - 1:
		var x := 0
		while x < grid:
			if south[x][y]:
				var x0 := x
				while x < grid and south[x][y]:
					x += 1
				var a := x0 * CELL
				var b := x * CELL
				_add_wall(Vector3((a + b) * 0.5, wall_h * 0.5, (y + 1) * CELL), Vector3(b - a + WALL_T, wall_h, WALL_T))
			else:
				x += 1

	if pillars:
		_add_pillars()
	_end_walls()

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.2, 0.04, 0.6)
	var static_on: Array = []
	var static_off: Array = []
	for x in grid:
		for y in grid:
			if corridor and x != 0:
				continue
			var pos := cell_center(Vector2i(x, y)) + Vector3(0, wall_h - 0.02, 0)
			var broken := rng.randf() < broken_chance
			var flick := rng.randf() < flicker_chance
			if broken:
				static_off.append(pos)
				continue
			if x % 2 == 0 and y % 2 == 0:
				var mi := MeshInstance3D.new()
				mi.mesh = panel_mesh
				mi.position = pos
				var m := panel_mat.duplicate() as StandardMaterial3D
				mi.material_override = m
				add_child(mi)
				var l := OmniLight3D.new()
				l.position = pos + Vector3(0, -0.3, 0)
				l.light_color = th["light"]
				l.light_energy = float(th["light_energy"]) * 0.62
				l.omni_range = 6.0
				l.omni_attenuation = 1.2
				l.shadow_enabled = false
				l.distance_fade_enabled = true
				l.distance_fade_begin = 30.0
				l.distance_fade_length = 8.0
				add_child(l)
				lights.append({"light": l, "mat": m, "pos": l.position, "flicker": flick, "on": true, "t": 0.5})
			else:
				static_on.append(pos)
	_multimesh(panel_mesh, panel_mat, static_on)
	_multimesh(panel_mesh, dark_panel_mat, static_off)


## Aynı nesneden çok sayıda tek çizimde (performans)
func _multimesh(mesh: Mesh, mat: Material, positions: Array) -> void:
	if positions.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = positions.size()
	for k in positions.size():
		mm.set_instance_transform(k, Transform3D(Basis(), positions[k]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)


func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(th["bg"]) * 0.3
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = th["ambient"]
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(th["fog"]) * _sis_renk()
	env.fog_density = _sis_yogunluk()
	env.tonemap_exposure = 0.85
	# soluk, sert kontrastlı görüntü
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.78
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _sis_renk() -> float:
	return 0.5 if corridor else 0.16


func _sis_yogunluk() -> float:
	return float(th["fog_d"]) + (0.012 if corridor else 0.035)


func set_parlaklik(p: float) -> void:
	if env != null:
		env.tonemap_exposure = 0.85 * p


## Sınıfta, bahçede ve sinematiklerde normal ışık; labirentte karanlık
func aydinlik(delta: float, on: bool) -> void:
	if env == null:
		return
	_aydin = move_toward(_aydin, 1.0 if on else 0.0, delta * 4.0)
	env.ambient_light_energy = lerpf(ambient_energy, 0.085, _aydin)
	env.fog_density = lerpf(_sis_yogunluk(), 0.02, _aydin)
	env.fog_light_color = Color(th["fog"]) * lerpf(_sis_renk(), 1.0, _aydin)


func apply_quality(q: int) -> void:
	for m in [wall_mat, floor_mat, ceil_mat]:
		if m != null:
			m.set_shader_parameter("quality", q)
	if env == null:
		return
	env.ssao_enabled = q >= 2
	env.glow_enabled = q >= 1
	var fade := 32.0
	if q == 0:
		fade = 16.0
	elif q == 1:
		fade = 24.0
	for d in lights:
		d["light"].distance_fade_begin = fade


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _place_exit() -> void:
	var dist := bfs_dist(start_cell)
	var best := start_cell
	var bd := -1
	for k in dist:
		# kapı mutlaka bir duvara monte edilsin (ortada boşlukta durmasın)
		if dist[k] > bd and (corridor or _has_wall(k)):
			bd = dist[k]
			best = k
	var s := _wall_side(best)
	if corridor:
		s = Vector2i(0, 1)
	var door := Node3D.new()
	var inward := Vector3(0, 0, 1)
	var c := cell_center(best)
	if s == Vector2i.ZERO:
		door.position = c
	else:
		var off := CELL * 0.5 - WALL_T * 0.5 - 0.01
		door.position = c + Vector3(s.x * off, 0, s.y * off)
		inward = Vector3(-s.x, 0, -s.y)
	door.rotation.y = atan2(inward.x, inward.z)
	add_child(door)
	_build_exit_door(door)
	exit_door = door
	exit_inward = inward
	exit_pos = door.position + inward * 0.5
	exit_portal = door.position + inward * 0.12


## Hücrenin duvarlı bir kenarını seç (kapı / sigorta kutusu / not için). Yoksa ZERO.
func _has_wall(cell: Vector2i) -> bool:
	return cell.x == grid - 1 or cell.x == 0 or cell.y == grid - 1 or cell.y == 0 \
		or east[cell.x][cell.y] or east[cell.x - 1][cell.y] or south[cell.x][cell.y] or south[cell.x][cell.y - 1]


func _wall_side(cell: Vector2i) -> Vector2i:
	var sides: Array[Vector2i] = []
	if cell.x == grid - 1 or east[cell.x][cell.y]:
		sides.append(Vector2i(1, 0))
	if cell.x == 0 or east[cell.x - 1][cell.y]:
		sides.append(Vector2i(-1, 0))
	if cell.y == grid - 1 or south[cell.x][cell.y]:
		sides.append(Vector2i(0, 1))
	if cell.y == 0 or south[cell.x][cell.y - 1]:
		sides.append(Vector2i(0, -1))
	if sides.is_empty():
		return Vector2i.ZERO
	return sides[rng.randi_range(0, sides.size() - 1)]


## Güzel, açılan çıkış kapısı: kasa, panelli kanat, itme kolu, cam,
## ışıklı EXIT kutusu ve kapı açılınca görünen beyaz ışık (içine girilir).
func _build_exit_door(door: Node3D) -> void:
	var frame := _mat(Color(0.28, 0.29, 0.3), 0.35)
	frame.metallic = 0.7
	var leaf_m := _mat(Color(0.55, 0.38, 0.22), 0.55)
	var panel_m := _mat(Color(0.47, 0.32, 0.18), 0.6)
	var metal := _mat(Color(0.75, 0.75, 0.78), 0.25)
	metal.metallic = 1.0
	var glass := _mat(Color(0.1, 0.12, 0.14), 0.05)
	glass.metallic = 0.5
	# kasa
	_box(door, Vector3(0.12, 2.3, 0.16), Vector3(-0.61, 1.15, 0.02), frame)
	_box(door, Vector3(0.12, 2.3, 0.16), Vector3(0.61, 1.15, 0.02), frame)
	_box(door, Vector3(1.34, 0.12, 0.16), Vector3(0, 2.3, 0.02), frame)
	_box(door, Vector3(1.4, 0.04, 0.3), Vector3(0, 0.02, 0.05), frame)
	# kapının arkasındaki ışık (kapı açılınca görünür)
	var portal_m := StandardMaterial3D.new()
	portal_m.albedo_color = Color(1, 1, 1)
	portal_m.emission_enabled = true
	portal_m.emission = Color(1.0, 0.98, 0.9)
	portal_m.emission_energy_multiplier = 6.0
	portal_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(door, Vector3(1.1, 2.24, 0.01), Vector3(0, 1.12, 0.005), portal_m)
	# menteşeli kanat
	exit_leaf = Node3D.new()
	exit_leaf.position = Vector3(-0.55, 0, 0.03)
	door.add_child(exit_leaf)
	_box(exit_leaf, Vector3(1.08, 2.2, 0.06), Vector3(0.54, 1.1, 0), leaf_m)
	_box(exit_leaf, Vector3(0.8, 0.7, 0.02), Vector3(0.54, 0.55, 0.035), panel_m)
	_box(exit_leaf, Vector3(0.36, 0.5, 0.02), Vector3(0.54, 1.65, 0.035), glass)
	_box(exit_leaf, Vector3(0.82, 0.05, 0.06), Vector3(0.54, 1.08, 0.07), metal)
	_box(exit_leaf, Vector3(0.05, 0.12, 0.05), Vector3(0.16, 1.08, 0.05), metal)
	_box(exit_leaf, Vector3(0.05, 0.12, 0.05), Vector3(0.92, 1.08, 0.05), metal)
	# ışıklı EXIT kutusu
	var sign_box := _mat(Color(0.08, 0.08, 0.08), 0.4)
	_box(door, Vector3(0.7, 0.26, 0.12), Vector3(0, 2.6, 0.06), sign_box)
	var exit_sign := Label3D.new()
	exit_sign.text = "EXIT"
	exit_sign.font_size = 80
	exit_sign.pixel_size = 0.004
	exit_sign.modulate = Color(0.25, 1.0, 0.35)
	exit_sign.shaded = false
	exit_sign.position = Vector3(0, 2.6, 0.125)
	door.add_child(exit_sign)
	_exit_sign = exit_sign
	var gl := OmniLight3D.new()
	gl.light_color = Color(0.3, 1.0, 0.4)
	gl.light_energy = 1.4
	gl.omni_range = 6.0
	gl.position = Vector3(0, 2.5, 0.6)
	door.add_child(gl)
	_exit_light = gl
	_portal_light = OmniLight3D.new()
	_portal_light.light_color = Color(1.0, 0.97, 0.9)
	_portal_light.light_energy = 0.0
	_portal_light.omni_range = 7.0
	_portal_light.position = Vector3(0, 1.2, 0.5)
	door.add_child(_portal_light)


## Kilidi açıksa ve oyuncu yaklaşınca kapı açılır.
func update_exit_door(delta: float, ppos: Vector3) -> void:
	if exit_leaf == null or exit_door == null:
		return
	var near := corridor or Vector2(ppos.x - exit_pos.x, ppos.z - exit_pos.z).length() < 5.0
	var target := deg_to_rad(-105.0) if (exit_unlocked and near) else 0.0
	exit_leaf.rotation.y = move_toward(exit_leaf.rotation.y, target, 2.6 * delta)
	exit_open = exit_unlocked and absf(exit_leaf.rotation.y) > deg_to_rad(55.0)
	_portal_light.light_energy = lerpf(_portal_light.light_energy, 2.5 if exit_open else 0.0, minf(1.0, 3.0 * delta))


## Oyuncu açık kapının içine (ışığa) girdi mi?
func entered_exit(ppos: Vector3) -> bool:
	if not exit_open:
		return false
	if Vector2(ppos.x - exit_portal.x, ppos.z - exit_portal.z).length() < 1.1:
		return true
	# kapı eşiğinin önündeki dikdörtgen bölge (kapı genişliği boyunca)
	var rel := ppos - exit_door.global_position
	var side := exit_door.global_transform.basis.x
	return absf(rel.dot(side)) < 0.6 and rel.dot(exit_inward) > -0.1 and rel.dot(exit_inward) < 0.9


func _place_bottles(count: int) -> void:
	var bottle_mat := StandardMaterial3D.new()
	bottle_mat.albedo_color = Color(0.95, 0.92, 0.84)
	bottle_mat.roughness = 0.3
	bottle_mat.emission_enabled = true
	bottle_mat.emission = Color(0.9, 0.88, 0.8)
	bottle_mat.emission_energy_multiplier = 0.35
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.15, 0.35, 0.8)
	var placed := 0
	var tries := 0
	while placed < count and tries < 300:
		tries += 1
		var cell := random_cell()
		if cell == start_cell:
			continue
		var b := Node3D.new()
		var body := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.06
		cyl.bottom_radius = 0.07
		cyl.height = 0.26
		body.mesh = cyl
		body.position.y = 0.13
		body.material_override = bottle_mat
		b.add_child(body)
		var cap := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.03
		cc.bottom_radius = 0.03
		cc.height = 0.05
		cap.mesh = cc
		cap.position.y = 0.285
		cap.material_override = cap_mat
		b.add_child(cap)
		b.position = cell_center(cell) + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
		add_child(b)
		bottles.append(b)
		placed += 1


func remove_bottle(i: int) -> void:
	if i >= 0 and i < bottles.size() and bottles[i] != null:
		bottles[i].queue_free()
		bottles[i] = null


# ---------------------------------------------------------------- canlı efektler

func _set_light(d: Dictionary, on: bool) -> void:
	d["light"].visible = on
	d["mat"].emission_energy_multiplier = PANEL_GUC if on else 0.03


## threats: aktif kovalayanların konumları (yakınlarındaki lambalar çıldırır)
func update_lights(delta: float, threats: Array) -> void:
	if not demo and not corridor:
		_kesinti_t -= delta
		if _kesinti_t <= 0.0:
			kesinti = not kesinti
			_kesinti_t = fx_rng.randf_range(5.0, 10.0) if kesinti else fx_rng.randf_range(55.0, 110.0)
			panel_mat.emission_energy_multiplier = 0.03 if kesinti else PANEL_GUC
			for d in lights:
				_set_light(d, not kesinti and bool(d["on"]))
		if kesinti:
			return
	for d in lights:
		var p: Vector3 = d["pos"]
		var near := false
		for t in threats:
			var tp: Vector3 = t
			if Vector2(p.x - tp.x, p.z - tp.z).length() < 9.0:
				near = true
				break
		if d["flicker"] or near:
			d["t"] -= delta
			if d["t"] <= 0.0:
				d["on"] = not d["on"]
				if d["on"]:
					d["t"] = fx_rng.randf_range(0.05, 0.3 if near else 2.0)
				else:
					d["t"] = fx_rng.randf_range(0.03, 0.25)
				_set_light(d, d["on"])
		elif not d["on"]:
			d["on"] = true
			_set_light(d, true)


func _setup_demo_cam() -> void:
	demo_cam = Camera3D.new()
	demo_cam.fov = 75.0
	add_child(demo_cam)
	demo_cam.position = cell_center(start_cell) + Vector3(0, 1.6, 0)
	demo_cam.current = true


func _process(delta: float) -> void:
	_story_t += delta
	if story_node != null and is_instance_valid(story_node):
		story_node.rotation.y += delta * 0.6
		var paper: Node3D = story_node.get_child(0)
		paper.position.y = 0.32 + sin(_story_t * 2.0) * 0.05
	if elif_node != null:
		elif_node.rotation.z = sin(_story_t * 0.9) * 0.012
	for b in bottles:
		if b != null:
			b.rotation.y += delta
	if demo and demo_cam != null:
		if _demo_path.is_empty():
			_demo_path = bfs_path(world_to_cell(demo_cam.position), fx_random_cell())
		else:
			var t := cell_center(_demo_path[0]) + Vector3(0, 1.6, 0)
			var mv := t - demo_cam.position
			if mv.length() < 0.2:
				_demo_path.pop_front()
			else:
				demo_cam.position += mv.normalized() * 1.3 * delta
				demo_cam.rotation.y = lerp_angle(demo_cam.rotation.y, atan2(-mv.x, -mv.z), 1.5 * delta)


# ---------------------------------------------------------------- sınıf

func _cbox(size: Vector3, pos: Vector3, mat: Material, solid: bool) -> void:
	var o := CLASS_ORIGIN
	if solid:
		var body := StaticBody3D.new()
		body.position = o + pos
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		body.add_child(col)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		body.add_child(mi)
		add_child(body)
	else:
		var mi2 := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = size
		mi2.mesh = bm2
		mi2.material_override = mat
		mi2.position = o + pos
		add_child(mi2)


func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _build_classroom() -> void:
	var wall := _mat(Color(0.62, 0.72, 0.6))
	var floor_m := _mat(Color(0.45, 0.3, 0.18), 0.6)
	var ceil_m := _mat(Color(0.9, 0.9, 0.86))
	var board := _mat(Color(0.08, 0.22, 0.14), 0.95)
	var wood := _mat(Color(0.6, 0.42, 0.24), 0.7)
	var metal := _mat(Color(0.3, 0.3, 0.32), 0.4)
	var frame := _mat(Color(0.5, 0.35, 0.2))

	# oda: x -5..5, z -6..6, yükseklik 3.2
	_cbox(Vector3(10.4, 0.4, 12.4), Vector3(0, -0.2, 0), floor_m, true)
	_cbox(Vector3(10.4, 0.2, 12.4), Vector3(0, 3.3, 0), ceil_m, true)
	_cbox(Vector3(10.4, 3.2, 0.2), Vector3(0, 1.6, -6.1), wall, true)
	_cbox(Vector3(10.4, 3.2, 0.2), Vector3(0, 1.6, 6.1), wall, true)
	_cbox(Vector3(0.2, 3.2, 12.4), Vector3(-5.1, 1.6, 0), wall, true)
	_cbox(Vector3(0.2, 3.2, 12.4), Vector3(5.1, 1.6, 0), wall, true)

	# kara tahta
	_cbox(Vector3(5.6, 1.9, 0.08), Vector3(0, 1.75, -5.96), frame, false)
	_cbox(Vector3(5.4, 1.7, 0.1), Vector3(0, 1.75, -5.94), board, false)
	board_label = Label3D.new()
	board_label.position = CLASS_ORIGIN + Vector3(0, 1.75, -5.86)
	board_label.font_size = 48
	board_label.pixel_size = 0.0045
	board_label.width = 1100.0
	board_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board_label.modulate = Color(0.95, 0.95, 0.9)
	board_label.shaded = false
	board_label.text = "SINAV"
	add_child(board_label)
	# tahtanın köşesinde nöbetçi öğrenci (Elif'in günlüğü: "Tahtada benim adım yazıyordu")
	var duty := Label3D.new()
	duty.position = CLASS_ORIGIN + Vector3(1.95, 1.06, -5.86)
	duty.font_size = 30
	duty.pixel_size = 0.0045
	duty.modulate = Color(0.95, 0.93, 0.8, 0.9)
	duty.shaded = false
	duty.text = "Nöbetçi: " + Story.HERO
	add_child(duty)

	# saat
	clock_label = Label3D.new()
	clock_label.position = CLASS_ORIGIN + Vector3(0, 2.95, -5.98)
	clock_label.font_size = 64
	clock_label.pixel_size = 0.004
	clock_label.modulate = Color(1.0, 0.3, 0.25)
	clock_label.shaded = false
	clock_label.text = "05:00"
	add_child(clock_label)

	# öğretmen masası
	_cbox(Vector3(1.8, 0.08, 0.8), Vector3(2.2, 0.8, -4.2), wood, true)
	_cbox(Vector3(1.7, 0.76, 0.05), Vector3(2.2, 0.4, -3.85), wood, false)

	# öğrenci sıraları 3x3 (masa + ön panel + metal ayak + raf, sandalye + sırtlık)
	var panel_m := _mat(Color(0.52, 0.36, 0.2), 0.75)
	var seat_m := _mat(Color(0.2, 0.32, 0.55), 0.6)
	for row in 3:
		for colm in 3:
			var x := -3.0 + colm * 3.0
			var z := -1.2 + row * 2.4
			_cbox(Vector3(1.2, 0.05, 0.56), Vector3(x, 0.76, z), wood, false)
			_cbox(Vector3(1.16, 0.32, 0.03), Vector3(x, 0.58, z - 0.26), panel_m, false)
			_cbox(Vector3(1.1, 0.02, 0.4), Vector3(x, 0.6, z), metal, false)
			for lx in [-0.55, 0.55]:
				for lz in [-0.24, 0.24]:
					_cbox(Vector3(0.035, 0.74, 0.035), Vector3(x + lx, 0.37, z + lz), metal, false)
			# tek kişilik sandalye (ortada)
			var chz := z + 0.65
			_cbox(Vector3(0.42, 0.04, 0.4), Vector3(x, 0.45, chz), seat_m, false)
			_cbox(Vector3(0.42, 0.34, 0.03), Vector3(x, 0.72, chz + 0.21), seat_m, false)
			for cx in [-0.18, 0.18]:
				for cz2 in [-0.17, 0.17]:
					_cbox(Vector3(0.025, 0.45, 0.025), Vector3(x + cx, 0.225, chz + cz2), metal, false)
			# masaların üstünde unutulmuş şeyler
			if (row + colm) % 2 == 0:
				_cbox(Vector3(0.21, 0.02, 0.3), Vector3(x - 0.25, 0.795, z + 0.02), _mat(Color(0.9, 0.88, 0.8)), false)
			if (row * 3 + colm) % 3 == 1:
				_cbox(Vector3(0.15, 0.01, 0.012), Vector3(x + 0.3, 0.79, z - 0.05), _mat(Color(0.95, 0.75, 0.1)), false)

	# pencereler (sol duvar) + kalorifer
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.04, 0.06, 0.1)
	glass.roughness = 0.05
	glass.metallic = 0.4
	glass.emission_enabled = true
	glass.emission = Color(0.05, 0.08, 0.16)
	glass.emission_energy_multiplier = 0.6
	var wframe := _mat(Color(0.9, 0.9, 0.88), 0.5)
	var rad_m := _mat(Color(0.85, 0.85, 0.82), 0.4)
	for wz in [-3.2, 0.0, 3.2]:
		_cbox(Vector3(0.04, 1.4, 1.7), Vector3(-4.97, 1.75, wz), glass, false)
		_cbox(Vector3(0.08, 0.06, 1.78), Vector3(-4.95, 2.47, wz), wframe, false)
		_cbox(Vector3(0.08, 0.06, 1.78), Vector3(-4.95, 1.03, wz), wframe, false)
		_cbox(Vector3(0.08, 1.44, 0.05), Vector3(-4.95, 1.75, wz), wframe, false)
		_cbox(Vector3(0.2, 0.04, 1.8), Vector3(-4.88, 1.0, wz), wframe, false)
		_cbox(Vector3(0.1, 0.55, 1.2), Vector3(-4.92, 0.55, wz), rad_m, false)
		for f in 8:
			_cbox(Vector3(0.12, 0.5, 0.02), Vector3(-4.9, 0.55, wz - 0.52 + f * 0.15), rad_m, false)

	# kapı (sağ duvar, önde) - öğretmenler buradan girer
	var door_m := _mat(Color(0.45, 0.3, 0.18), 0.6)
	_cbox(Vector3(0.06, 2.2, 1.0), Vector3(4.96, 1.1, -5.2), door_m, false)
	_cbox(Vector3(0.08, 2.3, 0.08), Vector3(4.95, 1.15, -5.74), wframe, false)
	_cbox(Vector3(0.08, 2.3, 0.08), Vector3(4.95, 1.15, -4.66), wframe, false)
	_cbox(Vector3(0.08, 0.08, 1.16), Vector3(4.95, 2.3, -5.2), wframe, false)
	_cbox(Vector3(0.05, 0.04, 0.16), Vector3(4.9, 1.05, -4.85), metal, false)
	_cbox(Vector3(0.03, 0.4, 0.3), Vector3(4.92, 1.7, -5.2), glass, false)

	# tebeşir rafı, öğretmen sandalyesi, çöp kutusu
	_cbox(Vector3(5.4, 0.04, 0.12), Vector3(0, 0.88, -5.84), frame, false)
	_cbox(Vector3(0.08, 0.02, 0.02), Vector3(-1.0, 0.91, -5.82), _mat(Color(0.95, 0.95, 0.95)), false)
	_cbox(Vector3(0.45, 0.05, 0.45), Vector3(2.2, 0.5, -4.85), seat_m, false)
	_cbox(Vector3(0.45, 0.5, 0.04), Vector3(2.2, 0.8, -5.08), seat_m, false)
	_cbox(Vector3(0.3, 0.38, 0.3), Vector3(4.5, 0.19, -3.6), _mat(Color(0.25, 0.3, 0.28), 0.6), false)
	# masada küre ve kitaplar
	_cbox(Vector3(0.3, 0.06, 0.22), Vector3(1.7, 0.87, -4.3), _mat(Color(0.6, 0.1, 0.1)), false)
	_cbox(Vector3(0.28, 0.05, 0.2), Vector3(1.72, 0.925, -4.3), _mat(Color(0.1, 0.3, 0.5)), false)
	var globe := MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 0.14
	gs.height = 0.28
	globe.mesh = gs
	globe.material_override = _mat(Color(0.2, 0.45, 0.7), 0.5)
	globe.position = CLASS_ORIGIN + Vector3(2.8, 1.04, -4.2)
	add_child(globe)
	_cbox(Vector3(0.04, 0.2, 0.04), Vector3(2.8, 0.9, -4.2), metal, false)

	# arka duvar: pano ve kitaplık
	var cork := _mat(Color(0.6, 0.45, 0.28), 0.95)
	_cbox(Vector3(1.9, 1.1, 0.04), Vector3(-3.0, 1.65, 5.97), cork, false)
	for k in 7:
		var px := -3.7 + (k % 4) * 0.45
		var py := 1.35 + float(k / 4) * 0.5
		_cbox(Vector3(0.3, 0.38, 0.01), Vector3(px, py, 5.94), _mat(Color(0.92, 0.9, 0.82).darkened(0.05 * k)), false)
	var shelf_m := _mat(Color(0.4, 0.27, 0.15), 0.8)
	_cbox(Vector3(1.4, 2.0, 0.4), Vector3(4.2, 1.0, 5.75), shelf_m, false)
	for sy in [0.45, 0.95, 1.45]:
		for b in 9:
			var bh := 0.22 + float((b * 7) % 5) * 0.03
			var col := Color.from_hsv(float((b * 37) % 100) / 100.0, 0.5, 0.45)
			_cbox(Vector3(0.1, bh, 0.26), Vector3(3.62 + b * 0.13, sy + bh * 0.5, 5.52), _mat(col), false)

	# zemin karoları (ince derz çizgileri) ve süpürgelik
	var grout := _mat(Color(0.3, 0.2, 0.12), 0.9)
	for gx in range(-4, 5):
		_cbox(Vector3(0.015, 0.005, 12.0), Vector3(float(gx), 0.003, 0), grout, false)
	for gz in range(-5, 6):
		_cbox(Vector3(10.0, 0.005, 0.015), Vector3(0, 0.003, float(gz)), grout, false)
	var skirt := _mat(Color(0.35, 0.3, 0.25), 0.7)
	_cbox(Vector3(10.0, 0.12, 0.03), Vector3(0, 0.06, 5.985), skirt, false)
	_cbox(Vector3(10.0, 0.12, 0.03), Vector3(0, 0.06, -5.985), skirt, false)
	_cbox(Vector3(0.03, 0.12, 12.0), Vector3(-4.985, 0.06, 0), skirt, false)
	_cbox(Vector3(0.03, 0.12, 12.0), Vector3(4.985, 0.06, 0), skirt, false)

	# lambalar
	var pm := StandardMaterial3D.new()
	pm.emission_enabled = true
	pm.emission = Color(1, 0.98, 0.92)
	pm.emission_energy_multiplier = 2.5
	for z in [-3.0, 2.0]:
		_cbox(Vector3(1.4, 0.05, 0.5), Vector3(0, 3.17, z), pm, false)
		var l := OmniLight3D.new()
		l.position = CLASS_ORIGIN + Vector3(0, 2.8, z)
		l.light_color = Color(1, 0.97, 0.9)
		l.light_energy = 1.6
		l.omni_range = 9.0
		add_child(l)
		class_lights.append(l)

	class_seat = CLASS_ORIGIN + Vector3(0, 0.05, 1.85)
	class_teacher_pos = CLASS_ORIGIN + Vector3(-1.2, 0.0, -4.6)
	_build_class_story()



func _gbox(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = GARDEN_ORIGIN + pos
	add_child(mi)


func _build_garden() -> void:
	var o := GARDEN_ORIGIN
	var grass := _mat(Color(0.28, 0.55, 0.22), 1.0)
	var line_m := _mat(Color(0.95, 0.95, 0.9))
	var wall := _mat(Color(0.86, 0.78, 0.62))
	var window_m := _mat(Color(0.25, 0.4, 0.55), 0.2)
	var fence := _mat(Color(0.35, 0.35, 0.38), 0.5)
	var trunk := _mat(Color(0.4, 0.27, 0.15))
	var leaves := _mat(Color(0.2, 0.45, 0.18))
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color(0.55, 0.78, 1.0)
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.cull_mode = BaseMaterial3D.CULL_FRONT
	sky.disable_fog = true

	# zemin (çarpışmalı)
	var body := StaticBody3D.new()
	body.position = o + Vector3(0, -0.2, 0)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(40, 0.4, 40)
	col.shape = sh
	body.add_child(col)
	var gm := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(40, 0.4, 40)
	gm.mesh = gb
	gm.material_override = grass
	body.add_child(gm)
	add_child(body)

	# saha çizgileri
	_gbox(Vector3(12, 0.02, 0.12), Vector3(0, 0.01, -6), line_m)
	_gbox(Vector3(12, 0.02, 0.12), Vector3(0, 0.01, 6), line_m)
	_gbox(Vector3(0.12, 0.02, 12), Vector3(-6, 0.01, 0), line_m)
	_gbox(Vector3(0.12, 0.02, 12), Vector3(6, 0.01, 0), line_m)

	# okul binası (arkada)
	_gbox(Vector3(30, 9, 2), Vector3(0, 4.5, -16), wall)
	for wx in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		for wy in [2.5, 6.0]:
			_gbox(Vector3(2.2, 1.6, 0.1), Vector3(wx, wy, -14.95), window_m)

	# çit
	for i in 21:
		var t := -15.0 + i * 1.5
		_gbox(Vector3(0.08, 1.2, 0.08), Vector3(t, 0.6, 15), fence)
		_gbox(Vector3(0.08, 1.2, 0.08), Vector3(-15, 0.6, t), fence)
		_gbox(Vector3(0.08, 1.2, 0.08), Vector3(15, 0.6, t), fence)
	_gbox(Vector3(30, 0.06, 0.06), Vector3(0, 1.1, 15), fence)
	_gbox(Vector3(0.06, 0.06, 30), Vector3(-15, 1.1, 0), fence)
	_gbox(Vector3(0.06, 0.06, 30), Vector3(15, 1.1, 0), fence)

	# ağaçlar
	for tp in [Vector3(-11, 0, 9), Vector3(11, 0, 10), Vector3(-12, 0, -6), Vector3(12, 0, -8)]:
		_gbox(Vector3(0.4, 2.4, 0.4), tp + Vector3(0, 1.2, 0), trunk)
		var lm := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.6
		sm.height = 3.0
		lm.mesh = sm
		lm.material_override = leaves
		lm.position = o + tp + Vector3(0, 3.4, 0)
		add_child(lm)

	# basket potası
	_gbox(Vector3(0.15, 3.0, 0.15), Vector3(0, 1.5, -11), fence)
	_gbox(Vector3(1.8, 1.1, 0.06), Vector3(0, 3.2, -10.9), line_m)

	# gökyüzü kubbesi
	var dome := MeshInstance3D.new()
	var ds := SphereMesh.new()
	ds.radius = 38.0
	ds.height = 76.0
	dome.mesh = ds
	dome.material_override = sky
	dome.position = o
	add_child(dome)

	# güneş gibi aydınlatma (sadece bahçeyi etkiler)
	for lp in [Vector3(-8, 10, -4), Vector3(8, 10, -4), Vector3(-8, 10, 8), Vector3(8, 10, 8), Vector3(0, 12, 2)]:
		var l := OmniLight3D.new()
		l.position = o + lp
		l.light_color = Color(1.0, 0.97, 0.9)
		l.light_energy = 2.2
		l.omni_range = 22.0
		l.omni_attenuation = 0.6
		add_child(l)

	garden_spot = o + Vector3(0, 0.05, 2.5)
	garden_coach_pos = o + Vector3(0, 0.0, -2.5)



# ---------------------------------------------------------------- katman temaları

func _add_pillars() -> void:
	# Açık depo alanlarında köşelere beton kolonlar
	for x in range(1, grid):
		for y in range(1, grid):
			if rng.randf() < 0.45:
				_add_wall(Vector3(x * CELL, wall_h * 0.5, y * CELL), Vector3(0.7, wall_h, 0.7))


func _theme(t: int) -> Dictionary:
	match t:
		2:
			return {
				"name": "Beton Depo", "wall": CONCRETE_WALL, "floor": CONCRETE_FLOOR, "ceil": CONCRETE_CEIL,
				"light": Color(0.85, 0.92, 1.0), "light_energy": 1.4, "panel": Color(0.85, 0.92, 1.0),
				"ambient": Color(0.7, 0.75, 0.82), "fog": Color(0.3, 0.32, 0.35), "fog_d": 0.035,
				"bg": Color(0.03, 0.035, 0.04), "open": 0.72, "wall_h": 4.0, "pillars": true,
			}
		3:
			return {
				"name": "Boru Koridorları", "wall": PIPE_WALL, "floor": PIPE_FLOOR, "ceil": PIPE_CEIL,
				"light": Color(1.0, 0.62, 0.3), "light_energy": 1.3, "panel": Color(1.0, 0.6, 0.3),
				"ambient": Color(0.9, 0.55, 0.3), "fog": Color(0.3, 0.17, 0.08), "fog_d": 0.04,
				"bg": Color(0.04, 0.02, 0.01), "open": 0.12, "wall_h": 2.7, "pillars": false,
			}
		4:
			return {
				"name": "Terk Edilmiş Ofis", "wall": OFFICE_WALL, "floor": OFFICE_FLOOR, "ceil": CEIL_FRAG,
				"light": Color(0.88, 1.0, 0.9), "light_energy": 1.2, "panel": Color(0.9, 1.0, 0.92),
				"ambient": Color(0.75, 0.85, 0.8), "fog": Color(0.25, 0.3, 0.28), "fog_d": 0.035,
				"bg": Color(0.02, 0.03, 0.03), "open": 0.45, "wall_h": 3.0, "pillars": false,
			}
		5:
			return {
				"name": "Kırmızı Koridorlar", "wall": RED_WALL, "floor": RED_FLOOR, "ceil": RED_CEIL,
				"light": Color(1.0, 0.25, 0.2), "light_energy": 1.5, "panel": Color(1.0, 0.3, 0.25),
				"ambient": Color(0.9, 0.2, 0.15), "fog": Color(0.25, 0.03, 0.02), "fog_d": 0.04,
				"bg": Color(0.04, 0.0, 0.0), "open": 0.3, "wall_h": 3.2, "pillars": false,
			}
		6:
			return {
				"name": "Havuz Odaları", "wall": POOL_WALL, "floor": POOL_FLOOR, "ceil": POOL_CEIL,
				"light": Color(0.8, 0.95, 1.0), "light_energy": 1.3, "panel": Color(0.85, 0.97, 1.0),
				"ambient": Color(0.7, 0.85, 0.95), "fog": Color(0.25, 0.35, 0.4), "fog_d": 0.03,
				"bg": Color(0.02, 0.03, 0.04), "open": 0.5, "wall_h": 3.5, "pillars": false,
			}
		7:
			return {
				"name": "Karanlık Otopark", "wall": PARK_WALL, "floor": PARK_FLOOR, "ceil": CONCRETE_CEIL,
				"light": Color(1.0, 0.72, 0.38), "light_energy": 1.3, "panel": Color(1.0, 0.75, 0.4),
				"ambient": Color(0.8, 0.6, 0.4), "fog": Color(0.15, 0.12, 0.08), "fog_d": 0.04,
				"bg": Color(0.02, 0.015, 0.01), "open": 0.8, "wall_h": 3.2, "pillars": true,
			}
		8:
			return {
				"name": "Terk Edilmiş Hastane", "wall": HOSP_WALL, "floor": HOSP_FLOOR, "ceil": CEIL_FRAG,
				"light": Color(0.85, 1.0, 0.88), "light_energy": 1.2, "panel": Color(0.85, 1.0, 0.9),
				"ambient": Color(0.7, 0.9, 0.75), "fog": Color(0.18, 0.24, 0.2), "fog_d": 0.04,
				"bg": Color(0.01, 0.02, 0.015), "open": 0.35, "wall_h": 3.0, "pillars": false,
			}
		9:
			return {
				"name": "Karanlık Boşluk", "wall": VOID_WALL, "floor": VOID_FLOOR, "ceil": VOID_CEIL,
				"light": Color(0.8, 0.82, 0.9), "light_energy": 0.9, "panel": Color(0.75, 0.78, 0.9),
				"ambient": Color(0.5, 0.5, 0.6), "fog": Color(0.02, 0.02, 0.03), "fog_d": 0.055,
				"bg": Color(0.0, 0.0, 0.0), "open": 0.3, "wall_h": 3.4, "pillars": false,
			}
		10:
			return {
				"name": "Sonsuz Koridor", "wall": WALL_FRAG, "floor": FLOOR_FRAG, "ceil": CEIL_FRAG,
				"light": Color(1.0, 0.95, 0.8), "light_energy": 1.3, "panel": Color(1.0, 0.97, 0.85),
				"ambient": Color(0.95, 0.88, 0.6), "fog": Color(0.45, 0.4, 0.25), "fog_d": 0.02,
				"bg": Color(0.05, 0.045, 0.025), "open": 0.0, "wall_h": 3.0, "pillars": false,
				"corridor": true,
			}
		_:
			return {
				"name": "Sarı Odalar", "wall": WALL_FRAG, "floor": FLOOR_FRAG, "ceil": CEIL_FRAG,
				"light": Color(1.0, 0.93, 0.72), "light_energy": 1.15, "panel": Color(1.0, 0.96, 0.82),
				"ambient": Color(0.95, 0.86, 0.55), "fog": Color(0.5, 0.45, 0.27), "fog_d": 0.03,
				"bg": Color(0.06, 0.055, 0.03), "open": 0.38, "wall_h": 3.0, "pillars": false,
			}


const WALL_UV := """
	vec2 uv;
	if (abs(wnorm.x) > 0.5) { uv = wpos.zy; } else if (abs(wnorm.z) > 0.5) { uv = wpos.xy; } else { uv = wpos.xz; }
"""

const CONCRETE_WALL := "void fragment() {" + WALL_UV + """
	float n = fbm(uv * 3.0);
	float big = fbm(uv * 0.4 + 5.0);
	vec3 col = vec3(0.55, 0.55, 0.53) * (0.8 + n * 0.3);
	float seam = step(0.97, fract(uv.y / 1.2)) + step(0.985, fract(uv.x / 2.4));
	col *= 1.0 - 0.25 * clamp(seam, 0.0, 1.0);
	col *= mix(0.7, 1.0, smoothstep(0.3, 0.6, big));
	col *= mix(0.75, 1.0, smoothstep(0.0, 0.5, wpos.y));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 10.0, 2.5); }
	ROUGHNESS = 0.95;
}
"""

const CONCRETE_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	float n = fbm(uv * 4.0);
	float wet = fbm(uv * 0.25 + 11.0);
	vec3 col = vec3(0.42, 0.42, 0.41) * (0.8 + n * 0.35);
	float crack = 1.0 - smoothstep(0.0, 0.02, abs(fbm(uv * 1.5 + 3.0) - 0.5));
	col *= 1.0 - crack * 0.5;
	float w = smoothstep(0.55, 0.62, wet);
	col *= mix(1.0, 0.6, w);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 12.0, 2.0); }
	ROUGHNESS = mix(0.9, 0.15, w);
}
"""

const CONCRETE_CEIL := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.38, 0.38, 0.37) * (0.8 + fbm(uv * 2.0) * 0.3);
	float beam = step(0.92, fract(uv.x / 8.0));
	col *= 1.0 - beam * 0.4;
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 8.0, 2.0); }
	ROUGHNESS = 1.0;
}
"""

const PIPE_WALL := "void fragment() {" + WALL_UV + """
	vec3 base = vec3(0.30, 0.27, 0.24);
	float panel = step(0.96, fract(uv.x / 1.5));
	float rust = smoothstep(0.45, 0.7, fbm(uv * 1.3 + 2.0));
	vec3 col = mix(base, vec3(0.45, 0.22, 0.10), rust * 0.8);
	col *= 0.85 + 0.15 * fbm(uv * 8.0);
	col *= 1.0 - panel * 0.5;
	float p1 = 1.0 - smoothstep(0.0, 0.09, abs(wpos.y - 2.2));
	float p2 = 1.0 - smoothstep(0.0, 0.06, abs(wpos.y - 1.85));
	float p3 = 1.0 - smoothstep(0.0, 0.05, abs(wpos.y - 0.35));
	vec3 pipe = vec3(0.5, 0.48, 0.45);
	if (abs(wnorm.y) < 0.5) {
		col = mix(col, pipe * (0.7 + 0.3 * p1), p1);
		col = mix(col, vec3(0.55, 0.3, 0.15) * (0.7 + 0.3 * p2), p2);
		col = mix(col, pipe * 0.8, p3);
	}
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 20.0, 1.5); }
	METALLIC = 0.5;
	ROUGHNESS = 0.6;
}
"""

const PIPE_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec2 g = abs(fract(uv * 4.0) - 0.5);
	float grid_l = step(0.4, max(g.x, g.y));
	vec3 col = mix(vec3(0.08, 0.075, 0.07), vec3(0.32, 0.3, 0.28), grid_l);
	col *= 0.8 + 0.3 * fbm(uv * 3.0);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 16.0, 1.5); }
	METALLIC = 0.7;
	ROUGHNESS = 0.5;
}
"""

const PIPE_CEIL := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.12, 0.11, 0.1) * (0.8 + 0.4 * fbm(uv * 2.0));
	float pipe = 1.0 - smoothstep(0.0, 0.12, abs(fract(uv.x / 1.3) - 0.5));
	col = mix(col, vec3(0.35, 0.33, 0.3), pipe * 0.8);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 10.0, 1.5); }
	METALLIC = 0.4;
	ROUGHNESS = 0.7;
}
"""

const OFFICE_WALL := "void fragment() {" + WALL_UV + """
	vec3 upper = vec3(0.78, 0.80, 0.78);
	vec3 lower = vec3(0.42, 0.48, 0.52);
	vec3 col = mix(lower, upper, step(1.0, wpos.y));
	float trim = 1.0 - smoothstep(0.0, 0.03, abs(wpos.y - 1.0));
	col = mix(col, vec3(0.3, 0.3, 0.32), trim);
	col *= mix(0.75, 1.0, smoothstep(0.3, 0.6, fbm(uv * 0.5 + 4.0)));
	col *= 0.94 + 0.06 * fbm(uv * 10.0);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 25.0, 0.8); }
	ROUGHNESS = 0.8;
}
"""

const OFFICE_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.34, 0.36, 0.38);
	col *= mix(0.75, 1.0, smoothstep(0.3, 0.6, fbm(uv * 0.3 + 9.0)));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 8.0, 0.3); }
	ROUGHNESS = 0.7;
}
"""

const RED_WALL := "void fragment() {" + WALL_UV + """
	vec3 col = vec3(0.42, 0.06, 0.05);
	col *= mix(0.7, 1.0, smoothstep(0.3, 0.65, fbm(uv * 0.5 + 3.0)));
	col *= mix(0.6, 1.0, smoothstep(0.0, 0.8, wpos.y));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 12.0, 0.5); }
	ROUGHNESS = 0.75;
}
"""

const RED_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.12, 0.03, 0.03) * (0.8 + 0.4 * fbm(uv * 6.0));
	float stain = smoothstep(0.55, 0.6, fbm(uv * 0.4 + 1.0));
	col = mix(col, vec3(0.2, 0.01, 0.01), stain);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 40.0, 2.0); }
	ROUGHNESS = mix(1.0, 0.2, stain);
}
"""

const RED_CEIL := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.18, 0.08, 0.07) * (0.8 + 0.3 * fbm(uv * 3.0));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 10.0, 1.5); }
	ROUGHNESS = 1.0;
}
"""


# ---------------------------------------------------------------- görev modu

func _build_mission(count: int) -> void:
	var exit_cell := world_to_cell(exit_pos)
	var from_exit := bfs_dist(exit_cell)
	var from_start := bfs_dist(start_cell)
	# Sigortalar: başlangıçtan ve birbirinden uzak hücreler
	var fuse_mat := StandardMaterial3D.new()
	fuse_mat.albedo_color = Color(1.0, 0.75, 0.1)
	fuse_mat.emission_enabled = true
	fuse_mat.emission = Color(1.0, 0.6, 0.05)
	fuse_mat.emission_energy_multiplier = 2.0
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.75, 0.75, 0.78)
	cap_mat.metallic = 1.0
	cap_mat.roughness = 0.3
	var used: Array[Vector2i] = [start_cell, exit_cell]
	var tries := 0
	while fuses.size() < count and tries < 500:
		tries += 1
		var c := random_cell()
		if int(from_start.get(c, 0)) < 5:
			continue
		var ok := true
		for u in used:
			if absi(u.x - c.x) + absi(u.y - c.y) < 4:
				ok = false
				break
		if not ok:
			continue
		var fpos := cell_center(c) + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
		if in_hide(fpos):
			continue
		used.append(c)
		var f := Node3D.new()
		var body := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = 0.3
		body.mesh = cyl
		body.material_override = fuse_mat
		body.position.y = 0.5
		f.add_child(body)
		for yy in [0.33, 0.67]:
			var capm := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.08
			cc.bottom_radius = 0.08
			cc.height = 0.05
			capm.mesh = cc
			capm.material_override = cap_mat
			capm.position.y = yy
			f.add_child(capm)
		var gl := OmniLight3D.new()
		gl.light_color = Color(1.0, 0.65, 0.15)
		gl.light_energy = 0.9
		gl.omni_range = 3.0
		gl.position.y = 0.6
		f.add_child(gl)
		f.position = fpos
		add_child(f)
		fuses.append(f)

	# Sigorta kutusu: çıkıştan uzak bir hücrede, bir duvara monte
	var best := start_cell
	var bd := -1
	for k in from_exit:
		var cell: Vector2i = k
		if used.has(cell) or _wall_side(cell) == Vector2i.ZERO:
			continue
		var score := int(from_exit[k]) + rng.randi_range(0, 4)
		if score > bd and int(from_start.get(cell, 0)) >= 3:
			bd = score
			best = cell
	var side := _wall_side(best)
	if side == Vector2i.ZERO:
		side = Vector2i(1, 0)
	var inward := Vector3(-side.x, 0, -side.y)
	var box := Node3D.new()
	box.position = cell_center(best) + Vector3(side.x, 0, side.y) * (CELL * 0.5 - WALL_T * 0.5)
	box.rotation.y = atan2(inward.x, inward.z)
	add_child(box)
	fuse_box_pos = box.position + inward * 0.6
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.4, 0.42, 0.45)
	metal.metallic = 0.8
	metal.roughness = 0.4
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color(0.95, 0.8, 0.1)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.09)
	_box(box, Vector3(0.9, 1.2, 0.3), Vector3(0, 1.4, 0.15), metal)          # dolap
	_box(box, Vector3(0.84, 1.14, 0.02), Vector3(0, 1.4, 0.31), dark)        # kapak çizgisi
	_box(box, Vector3(0.8, 1.1, 0.02), Vector3(0, 1.4, 0.32), metal)         # kapak
	_box(box, Vector3(0.92, 0.08, 0.32), Vector3(0, 0.78, 0.15), stripe)
	_box(box, Vector3(0.92, 0.08, 0.32), Vector3(0, 2.02, 0.15), stripe)
	for k2 in 4:
		_box(box, Vector3(0.1, 0.16, 0.05), Vector3(-0.27 + k2 * 0.18, 1.2, 0.34), dark)   # sigorta yuvaları
	_box(box, Vector3(0.06, 0.3, 0.06), Vector3(0.3, 1.65, 0.36), stripe)   # şalter kolu
	_box(box, Vector3(0.06, 0.06, 0.4), Vector3(0, 2.2, 0.0), dark)         # kablo
	_box_lamp_mat = StandardMaterial3D.new()
	_box_lamp_mat.albedo_color = Color(1, 0.1, 0.1)
	_box_lamp_mat.emission_enabled = true
	_box_lamp_mat.emission = Color(1, 0.1, 0.05)
	_box_lamp_mat.emission_energy_multiplier = 3.0
	_box(box, Vector3(0.12, 0.12, 0.06), Vector3(-0.28, 1.8, 0.35), _box_lamp_mat)
	_box_light = OmniLight3D.new()
	_box_light.light_color = Color(1, 0.15, 0.1)
	_box_light.light_energy = 1.4
	_box_light.omni_range = 5.0
	_box_light.position = Vector3(0, 1.9, 0.6)
	box.add_child(_box_light)
	var lbl := Label3D.new()
	lbl.text = "SİGORTA KUTUSU"
	lbl.font_size = 40
	lbl.pixel_size = 0.005
	lbl.outline_size = 8
	lbl.modulate = Color(1, 0.9, 0.4)
	lbl.position = Vector3(0, 2.3, 0.35)
	box.add_child(lbl)
	set_exit_unlocked(false)


func remove_fuse(i: int) -> void:
	if i >= 0 and i < fuses.size() and fuses[i] != null:
		fuses[i].queue_free()
		fuses[i] = null


func set_power_on() -> void:
	if _box_lamp_mat != null:
		_box_lamp_mat.albedo_color = Color(0.1, 1, 0.2)
		_box_lamp_mat.emission = Color(0.1, 1, 0.2)
	if _box_light != null:
		_box_light.light_color = Color(0.2, 1, 0.3)
	set_exit_unlocked(true)


func set_exit_unlocked(on: bool) -> void:
	exit_unlocked = on
	if _exit_sign != null:
		_exit_sign.text = "EXIT" if on else "KİLİTLİ"
		_exit_sign.modulate = Color(0.25, 1.0, 0.35) if on else Color(1.0, 0.2, 0.15)
	if _exit_light != null:
		_exit_light.light_color = Color(0.3, 1.0, 0.4) if on else Color(1.0, 0.2, 0.1)


# ---------------------------------------------------------------- doğma noktaları

func is_edge(c: Vector2i) -> bool:
	return c.x == 0 or c.y == 0 or c.x == grid - 1 or c.y == grid - 1


func fx_random_edge_cell() -> Vector2i:
	var side := fx_rng.randi_range(0, 3)
	var v := fx_rng.randi_range(0, grid - 1)
	if side == 0:
		return Vector2i(0, v)
	elif side == 1:
		return Vector2i(grid - 1, v)
	elif side == 2:
		return Vector2i(v, 0)
	return Vector2i(v, grid - 1)


## Oyunculara yol olarak uzak bir doğma hücresi; çoğu zaman haritanın kenarlarından.
func spawn_cell(targets: Array, min_steps: int) -> Vector2i:
	var dists: Array = []
	for t in targets:
		dists.append(bfs_dist(world_to_cell(t)))
	var edge_c: Array[Vector2i] = []
	var any_c: Array[Vector2i] = []
	for x in grid:
		for y in grid:
			var c := Vector2i(x, y)
			var md := 1000000
			for d in dists:
				md = mini(md, int(d.get(c, 1000000)))
			if md >= min_steps:
				any_c.append(c)
				if is_edge(c):
					edge_c.append(c)
	if not edge_c.is_empty() and fx_rng.randf() < 0.65:
		return edge_c[fx_rng.randi_range(0, edge_c.size() - 1)]
	if not any_c.is_empty():
		return any_c[fx_rng.randi_range(0, any_c.size() - 1)]
	return fx_random_edge_cell()



# ---------------------------------------------------------------- katman 6-10 dokuları

const POOL_WALL := "void fragment() {" + WALL_UV + """
	vec2 g = abs(fract(uv / 0.25) - 0.5);
	float grout = step(0.45, max(g.x, g.y));
	vec3 col = mix(vec3(0.86, 0.91, 0.93), vec3(0.5, 0.57, 0.6), grout);
	col *= 0.95 + 0.08 * hash(floor(uv / 0.25));
	col *= mix(0.78, 1.0, smoothstep(0.3, 0.6, fbm(uv * 0.5 + 2.0)));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 30.0, 0.8); }
	ROUGHNESS = mix(0.12, 0.7, grout);
}
"""

const POOL_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec2 g = abs(fract(uv / 0.3) - 0.5);
	float grout = step(0.45, max(g.x, g.y));
	vec3 col = mix(vec3(0.8, 0.86, 0.88), vec3(0.45, 0.52, 0.55), grout);
	float w = smoothstep(0.5, 0.56, fbm(uv * 0.3 + 4.0));
	col = mix(col, vec3(0.3, 0.55, 0.65), w * 0.55);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 25.0, 0.6); }
	ROUGHNESS = mix(0.3, 0.02, w);
}
"""

const POOL_CEIL := """
void fragment() {
	vec2 uv = wpos.xz;
	vec2 g = abs(fract(uv / 0.5) - 0.5);
	float grout = step(0.46, max(g.x, g.y));
	vec3 col = mix(vec3(0.82, 0.86, 0.88), vec3(0.5, 0.55, 0.58), grout);
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 20.0, 0.6); }
	ROUGHNESS = 0.4;
}
"""

const PARK_WALL := "void fragment() {" + WALL_UV + """
	vec3 col = vec3(0.4, 0.4, 0.39) * (0.8 + 0.3 * fbm(uv * 3.0));
	float band = step(wpos.y, 0.9) * step(0.5, wpos.y);
	float stripe = step(0.5, fract((uv.x + wpos.y) * 2.0));
	col = mix(col, mix(vec3(0.08, 0.08, 0.08), vec3(0.85, 0.65, 0.1), stripe), band);
	col *= mix(0.7, 1.0, smoothstep(0.3, 0.6, fbm(uv * 0.4 + 7.0)));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 10.0, 2.0); }
	ROUGHNESS = 0.9;
}
"""

const PARK_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.16, 0.16, 0.16) * (0.8 + 0.4 * fbm(uv * 8.0));
	float line = 1.0 - smoothstep(0.0, 0.06, abs(fract(uv.x / 2.6) - 0.5));
	col = mix(col, vec3(0.75, 0.6, 0.12), line * 0.8);
	float oil = smoothstep(0.58, 0.62, fbm(uv * 0.5 + 3.0));
	col *= 1.0 - oil * 0.5;
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 35.0, 2.0); }
	ROUGHNESS = mix(0.85, 0.2, oil);
}
"""

const HOSP_WALL := "void fragment() {" + WALL_UV + """
	vec2 g = abs(fract(uv / 0.2) - 0.5);
	float grout = step(0.44, max(g.x, g.y));
	vec3 tiles = mix(vec3(0.55, 0.7, 0.6), vec3(0.35, 0.42, 0.38), grout);
	vec3 paint = vec3(0.8, 0.82, 0.78);
	vec3 col = mix(tiles, paint, step(1.3, wpos.y));
	float dirt = fbm(uv * 0.7 + 1.0);
	col *= mix(0.65, 1.0, smoothstep(0.3, 0.6, dirt));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 24.0, 1.0); }
	ROUGHNESS = 0.6;
}
"""

const HOSP_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec2 cell = floor(uv / 0.5);
	float checker = mod(cell.x + cell.y, 2.0);
	vec3 col = mix(vec3(0.72, 0.74, 0.7), vec3(0.3, 0.36, 0.34), checker);
	col *= mix(0.7, 1.0, smoothstep(0.3, 0.6, fbm(uv * 0.6 + 6.0)));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 30.0, 0.8); }
	ROUGHNESS = 0.35;
}
"""

const WOOD_WALL := "void fragment() {" + WALL_UV + """
	float plank = floor(uv.x / 0.18);
	float ph = hash(vec2(plank, 3.0));
	float grain = fbm(vec2(uv.x * 40.0, uv.y * 2.0) + ph * 10.0);
	vec3 col = vec3(0.36, 0.22, 0.12) * (0.7 + 0.4 * ph) * (0.8 + 0.35 * grain);
	float gap = step(0.94, fract(uv.x / 0.18));
	col *= 1.0 - gap * 0.6;
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 18.0, 1.2); }
	ROUGHNESS = 0.75;
}
"""

const WOOD_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	float board = floor(uv.x / 0.22);
	float bh = hash(vec2(board, 7.0));
	float grain = fbm(vec2(uv.x * 35.0, uv.y * 1.5) + bh * 9.0);
	vec3 col = vec3(0.3, 0.19, 0.1) * (0.7 + 0.4 * bh) * (0.8 + 0.35 * grain);
	float gap = step(0.95, fract(uv.x / 0.22)) + step(0.985, fract(uv.y / 1.8 + bh));
	col *= 1.0 - clamp(gap, 0.0, 1.0) * 0.6;
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 20.0, 1.0); }
	ROUGHNESS = 0.7;
}
"""

const WOOD_CEIL := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.14, 0.09, 0.05) * (0.8 + 0.3 * fbm(uv * 3.0));
	float beam = step(0.85, fract(uv.x / 1.2));
	col *= 1.0 - beam * 0.5;
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 12.0, 1.5); }
	ROUGHNESS = 0.9;
}
"""

const VOID_WALL := "void fragment() {" + WALL_UV + """
	vec3 col = vec3(0.025, 0.025, 0.03) * (0.8 + 0.4 * fbm(uv * 2.0));
	vec2 g = abs(fract(uv / 1.0) - 0.5);
	float lines = step(0.49, max(g.x, g.y));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 14.0, 0.6); }
	EMISSION = vec3(0.12, 0.13, 0.18) * lines * (0.5 + 0.5 * sin(TIME * 0.7 + uv.x));
	ROUGHNESS = 0.2;
	METALLIC = 0.3;
}
"""

const VOID_FLOOR := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.02, 0.02, 0.025) * (0.8 + 0.4 * fbm(uv * 3.0));
	ALBEDO = col;
	if (quality >= 2) { NORMAL_MAP = bump_nm(uv, 16.0, 0.6); }
	ROUGHNESS = 0.08;
	METALLIC = 0.4;
}
"""

const VOID_CEIL := """
void fragment() {
	vec2 uv = wpos.xz;
	vec3 col = vec3(0.015, 0.015, 0.02);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
"""


# ---------------------------------------------------------------- saklanma yerleri (masa altı)

## Çok nadir, güzel masalar: hücrelerin köşelerine konur (canavarın yolu
## hücre ortalarından geçtiği için masanın altına hiç girmez).
func _place_hides() -> void:
	var count := maxi(2, grid * grid / 150)
	var wood := _mat(Color(0.5, 0.34, 0.2), 0.45)
	var dark_wood := _mat(Color(0.32, 0.21, 0.12), 0.6)
	var metal := _mat(Color(0.2, 0.2, 0.22), 0.35)
	metal.metallic = 0.8
	var paper := _mat(Color(0.92, 0.9, 0.84), 0.9)
	var st_w := SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_d := SurfaceTool.new()
	st_d.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_m := SurfaceTool.new()
	st_m.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_p := SurfaceTool.new()
	st_p.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	add_child(body)
	var exit_cell := world_to_cell(exit_pos)
	var used := {}
	var tries := 0
	while hides.size() < count and tries < count * 20:
		tries += 1
		var c := random_cell()
		if c == start_cell or c == exit_cell or used.has(c):
			continue
		used[c] = true
		var rot90 := rng.randf() < 0.5
		var hx := 0.62 if not rot90 else 0.42
		var hz := 0.42 if not rot90 else 0.62
		var qx := 1.0 if rng.randf() < 0.5 else -1.0
		var qz := 1.0 if rng.randf() < 0.5 else -1.0
		var ctr := cell_center(c) + Vector3(qx * 1.15, 0, qz * 1.15)
		var top_h := 0.92
		# üst tabla (çarpışmalı) + kenar çıtası
		_hide_box(st_w, body, Vector3(hx * 2.0, 0.05, hz * 2.0), ctr + Vector3(0, top_h, 0), true)
		_hide_box(st_d, body, Vector3(hx * 2.0 + 0.03, 0.025, hz * 2.0 + 0.03), ctr + Vector3(0, top_h - 0.035, 0), false)
		# metal bacaklar
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_hide_box(st_m, body, Vector3(0.045, top_h - 0.05, 0.045), ctr + Vector3((hx - 0.05) * sx, (top_h - 0.05) * 0.5, (hz - 0.05) * sz), false)
		# çekmece bloğu (bir yanda) ve önlük
		if rot90:
			_hide_box(st_d, body, Vector3(0.03, 0.45, hz * 1.9), ctr + Vector3(-qx * (hx - 0.03), top_h - 0.27, 0), false)
		else:
			_hide_box(st_d, body, Vector3(hx * 1.9, 0.45, 0.03), ctr + Vector3(0, top_h - 0.27, -qz * (hz - 0.03)), false)
		# masa üstü: kağıtlar ve bir kupa
		_hide_box(st_p, body, Vector3(0.3, 0.008, 0.22), ctr + Vector3(rng.randf_range(-0.2, 0.2), top_h + 0.03, rng.randf_range(-0.1, 0.1)), false)
		_hide_box(st_p, body, Vector3(0.22, 0.008, 0.3), ctr + Vector3(rng.randf_range(-0.2, 0.2), top_h + 0.035, rng.randf_range(-0.1, 0.1)), false)
		_hide_box(st_m, body, Vector3(0.08, 0.1, 0.08), ctr + Vector3(rng.randf_range(-0.3, 0.3), top_h + 0.075, rng.randf_range(-0.15, 0.15)), false)
		hides.append([ctr, hx, hz])
	for pair in [[st_w, wood], [st_d, dark_wood], [st_m, metal], [st_p, paper]]:
		var mi := MeshInstance3D.new()
		mi.mesh = pair[0].commit()
		mi.material_override = pair[1]
		add_child(mi)


func _hide_box(st: SurfaceTool, body: StaticBody3D, size: Vector3, pos: Vector3, solid: bool) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	st.append_from(bm, 0, Transform3D(Basis(), pos))
	if solid:
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		col.position = pos
		body.add_child(col)


## Bu nokta bir masanın altında mı?
## Bu nokta bir masanın altında mı? (biraz toleranslı)
func in_hide(p: Vector3) -> bool:
	return _near_hide(p, 0.15)


## Canavar bu noktaya giremez (masanın altı ve çevresi).
func blocked_for_chaser(p: Vector3) -> bool:
	return _near_hide(p, 0.45)


func _near_hide(p: Vector3, margin: float) -> bool:
	for h in hides:
		var c: Vector3 = h[0]
		if absf(p.x - c.x) < float(h[1]) + margin and absf(p.z - c.z) < float(h[2]) + margin:
			return true
	return false

# ---------------------------------------------------------------- yaşanmışlık: önceki kaşiflerden kalanlar

const NOTES := [
	"Gün 34.\nHâlâ çıkış yok.",
	"SESİ DUYARSAN\nSAKLAN",
	"Badem suyu iç.\nİyi geliyor.",
	"Masaların altına sığ.\nOrayı göremiyor.",
	"BURADAN GİTME",
	"Ahmet geri dönmedi...",
	"Işıklar titreşiyorsa\nyakındadır.",
	"Yürü. Koşma.\nDUYUYOR.",
	"Kapı yeşil yanınca\nkoş.",
	"Kimse yok mu?",
	"Burada uyudum.\n3 gün oldu galiba.",
	"Annem beni\nmerak ediyordur.",
	"Duvarlar\nhareket ediyor.",
	"SAYMAYI BIRAKTIM",
	"Eğil, sessiz ol.",
	"Sigortaları bul.\nKutuyu çalıştır.",
	"Elif + Ahmet\nburadaydı",
	"Sayılar insanları\nsayıyor. — E.",
	"Kapıyı biri\ntutmalı. — E.",
	"Geri dönme.\nArkanda.",
]

var _decor_mats := {}


func _dmat(key: String, c: Color, rough: float = 0.8) -> StandardMaterial3D:
	if not _decor_mats.has(key):
		_decor_mats[key] = _mat(c, rough)
	return _decor_mats[key]


func _dbox(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _dcyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Önceki insanlardan kalan eşyalar: duvar notları, çentikler, kamp yerleri,
## çantalar, uyku tulumları, boş şişeler, kağıtlar, devrilmiş sandalyeler, koliler.
func _place_decor() -> void:
	var count := maxi(6, grid * grid / 12)
	var exit_cell := world_to_cell(exit_pos)
	for k in count:
		var c := random_cell()
		if c == exit_cell:
			continue
		var side := _wall_side(c)
		if side == Vector2i.ZERO:
			continue
		var inward := Vector3(-side.x, 0, -side.y)
		var along := Vector3(inward.z, 0, -inward.x)
		var wall_pt := cell_center(c) + Vector3(side.x, 0, side.y) * (CELL * 0.5 - WALL_T * 0.5)
		var spot := Node3D.new()
		spot.position = wall_pt + along * rng.randf_range(-1.1, 1.1)
		spot.rotation.y = atan2(inward.x, inward.z)   # +Z yerel = odaya doğru
		add_child(spot)
		var kind := rng.randi_range(0, 15)
		match kind:
			0, 1:
				_decor_note(spot)
			2:
				_decor_tally(spot)
			3:
				_decor_camp(spot)
			4:
				_decor_backpack(spot, Vector3(rng.randf_range(-0.4, 0.4), 0, 0.35))
				_decor_papers(spot)
			5:
				_decor_bottles(spot)
			6:
				_decor_chair(spot)
			7:
				_decor_boxes(spot)
			8:
				_decor_papers(spot)
				_decor_note(spot)
			9:
				_decor_shoe_flashlight(spot)
			10:
				_decor_water_cooler(spot)
			11:
				_decor_cabinet(spot)
			12:
				_decor_extinguisher(spot)
				_decor_outlet(spot)
			13:
				_decor_bin(spot)
				_decor_papers(spot)
			14:
				_decor_vent(spot)
				_decor_outlet(spot)
			_:
				_decor_office_chair(spot)


func _decor_note(spot: Node3D) -> void:
	var paper := _dmat("paper", Color(0.9, 0.88, 0.8), 0.95)
	var h := rng.randf_range(1.2, 1.7)
	var tilt := rng.randf_range(-0.12, 0.12)
	_dbox(spot, Vector3(0.42, 0.32, 0.005), Vector3(0, h, 0.01), paper, Vector3(0, 0, tilt))
	var lbl := Label3D.new()
	lbl.text = NOTES[rng.randi_range(0, NOTES.size() - 1)]
	lbl.font_size = 30
	lbl.pixel_size = 0.0045
	lbl.modulate = Color(0.12, 0.1, 0.1)
	lbl.outline_size = 0
	lbl.shaded = true
	lbl.position = Vector3(0, h, 0.016)
	lbl.rotation.z = tilt
	spot.add_child(lbl)


func _decor_tally(spot: Node3D) -> void:
	var lbl := Label3D.new()
	var n := rng.randi_range(6, 28)
	var t := ""
	for i in n:
		t += "|"
		if i % 5 == 4:
			t += "  "
	lbl.text = t
	lbl.font_size = 56
	lbl.pixel_size = 0.005
	lbl.modulate = Color(0.15, 0.12, 0.1, 0.85)
	lbl.outline_size = 0
	lbl.position = Vector3(0, rng.randf_range(0.9, 1.5), 0.008)
	spot.add_child(lbl)


func _decor_camp(spot: Node3D) -> void:
	var bag := _dmat("sleep", Color(0.2, 0.3, 0.45), 0.9)
	var sb := _dbox(spot, Vector3(1.6, 0.12, 0.7), Vector3(0, 0.06, 0.55), bag)
	sb.rotation.y = PI * 0.5 * (1.0 if rng.randf() < 0.5 else 0.0)
	_dbox(spot, Vector3(0.4, 0.14, 0.3), Vector3(0.55, 0.13, 0.55), _dmat("pillow", Color(0.7, 0.68, 0.62)))
	# fener (sönük, sarı ışık)
	var lamp := Node3D.new()
	lamp.position = Vector3(-0.6, 0, 0.9)
	spot.add_child(lamp)
	_dcyl(lamp, 0.08, 0.22, Vector3(0, 0.11, 0), _dmat("lampbody", Color(0.15, 0.15, 0.15), 0.4))
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1, 0.85, 0.5)
	glow.emission_enabled = true
	glow.emission = Color(1, 0.75, 0.35)
	glow.emission_energy_multiplier = 1.5
	_dcyl(lamp, 0.06, 0.1, Vector3(0, 0.27, 0), glow)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.7, 0.35)
	l.light_energy = 0.6
	l.omni_range = 3.0
	l.position = Vector3(0, 0.35, 0)
	lamp.add_child(l)
	_decor_bottles(spot)
	_decor_backpack(spot, Vector3(0.9, 0, 0.3))


func _decor_backpack(spot: Node3D, at: Vector3) -> void:
	var cloth := _dmat("pack", Color(0.3, 0.33, 0.22), 0.9)
	var strap := _dmat("strap", Color(0.1, 0.1, 0.1), 0.8)
	var b := Node3D.new()
	b.position = at
	b.rotation.y = rng.randf_range(-0.6, 0.6)
	spot.add_child(b)
	_dbox(b, Vector3(0.36, 0.48, 0.22), Vector3(0, 0.24, 0), cloth, Vector3(-0.15, 0, 0))
	_dbox(b, Vector3(0.3, 0.2, 0.08), Vector3(0, 0.18, 0.13), cloth)
	_dbox(b, Vector3(0.05, 0.4, 0.03), Vector3(0.1, 0.25, -0.12), strap)
	_dbox(b, Vector3(0.05, 0.4, 0.03), Vector3(-0.1, 0.25, -0.12), strap)


func _decor_bottles(spot: Node3D) -> void:
	var bottle := _dmat("bottle", Color(0.92, 0.9, 0.82), 0.3)
	for i in rng.randi_range(2, 5):
		var lying := rng.randf() < 0.6
		var pos := Vector3(rng.randf_range(-0.8, 0.8), 0.07 if lying else 0.13, rng.randf_range(0.2, 0.9))
		var rot := Vector3(PI * 0.5, rng.randf() * TAU, 0) if lying else Vector3.ZERO
		_dcyl(spot, 0.065, 0.26, pos, bottle, rot)


func _decor_papers(spot: Node3D) -> void:
	var paper := _dmat("paper", Color(0.9, 0.88, 0.8), 0.95)
	for i in rng.randi_range(3, 7):
		_dbox(spot, Vector3(0.21, 0.004, 0.29), Vector3(rng.randf_range(-1.0, 1.0), 0.003 + i * 0.001, rng.randf_range(0.2, 1.4)), paper, Vector3(0, rng.randf() * TAU, 0))


func _decor_chair(spot: Node3D) -> void:
	var m := _dmat("chair", Color(0.18, 0.18, 0.2), 0.4)
	var seat := _dmat("seat", Color(0.25, 0.12, 0.08), 0.7)
	var ch := Node3D.new()
	ch.position = Vector3(rng.randf_range(-0.6, 0.6), 0.22, 0.8)
	ch.rotation = Vector3(PI * 0.5, rng.randf() * TAU, 0)   # devrilmiş
	spot.add_child(ch)
	_dbox(ch, Vector3(0.45, 0.05, 0.45), Vector3(0, 0.45, 0), seat)
	_dbox(ch, Vector3(0.45, 0.45, 0.04), Vector3(0, 0.7, -0.2), seat)
	for sx in [-0.2, 0.2]:
		for sz in [-0.2, 0.2]:
			_dbox(ch, Vector3(0.03, 0.45, 0.03), Vector3(sx, 0.22, sz), m)


func _decor_boxes(spot: Node3D) -> void:
	var card := _dmat("card", Color(0.55, 0.42, 0.26), 0.9)
	var tape := _dmat("tape", Color(0.7, 0.6, 0.4), 0.5)
	var n := rng.randi_range(1, 3)
	for i in n:
		var sz := rng.randf_range(0.35, 0.55)
		var pos := Vector3(rng.randf_range(-0.5, 0.5), sz * 0.5 + (0.0 if i == 0 else 0.0), 0.35 + i * 0.05)
		if i == 2:
			pos.y += 0.5
		var b := _dbox(spot, Vector3(sz, sz, sz), pos, card, Vector3(0, rng.randf_range(-0.4, 0.4), 0))
		_dbox(b, Vector3(sz * 1.01, 0.02, 0.06), Vector3(0, sz * 0.5, 0), tape)


func _decor_shoe_flashlight(spot: Node3D) -> void:
	var shoe := _dmat("shoe", Color(0.12, 0.1, 0.09), 0.7)
	_dbox(spot, Vector3(0.11, 0.09, 0.28), Vector3(rng.randf_range(-0.5, 0.5), 0.045, 0.5), shoe, Vector3(0, rng.randf() * TAU, 0))
	var fl := _dmat("fl", Color(0.2, 0.2, 0.22), 0.3)
	var f := _dcyl(spot, 0.03, 0.22, Vector3(rng.randf_range(-0.6, 0.6), 0.03, 0.8), fl, Vector3(PI * 0.5, rng.randf() * TAU, 0))
	if rng.randf() < 0.5:
		var sl := SpotLight3D.new()
		sl.light_energy = 0.8
		sl.spot_range = 3.0
		sl.spot_angle = 25.0
		sl.light_color = Color(1, 0.95, 0.8)
		f.add_child(sl)
		sl.rotation.x = -PI * 0.5



# ---------------------------------------------------------------- hikaye: sınıf (giriş ve final sahneleri)

func _build_class_story() -> void:
	var o := CLASS_ORIGIN
	# Kayıp afişi (doğu duvarı, iç yüz x = 5.0)
	var poster := Node3D.new()
	poster.position = o + Vector3(4.985, 1.55, 1.0)
	poster.rotation.y = -PI * 0.5
	add_child(poster)
	var paper := _mat(Color(0.93, 0.91, 0.84), 0.95)
	var photo := _mat(Color(0.16, 0.15, 0.14), 0.8)
	_box(poster, Vector3(0.62, 0.86, 0.008), Vector3(0, 0, 0.004), paper)
	_box(poster, Vector3(0.3, 0.34, 0.01), Vector3(0, 0.1, 0.009), photo)
	var head := Label3D.new()
	head.text = "KAYIP"
	head.font_size = 72
	head.pixel_size = 0.0035
	head.modulate = Color(0.75, 0.08, 0.06)
	head.outline_size = 0
	head.position = Vector3(0, 0.34, 0.012)
	poster.add_child(head)
	var body := Label3D.new()
	body.text = "ELİF Y. (17)\nBu okulda kayboldu.\nGörenlerin aramasını\nrica ederiz."
	body.font_size = 24
	body.pixel_size = 0.0032
	body.modulate = Color(0.1, 0.1, 0.1)
	body.outline_size = 0
	body.position = Vector3(0, -0.24, 0.012)
	poster.add_child(body)
	_poster_note = Label3D.new()
	_poster_note.text = "Kapıyı tutuyorum.\n— E."
	_poster_note.font_size = 26
	_poster_note.pixel_size = 0.0035
	_poster_note.modulate = Color(0.12, 0.2, 0.55)
	_poster_note.outline_size = 0
	_poster_note.position = Vector3(0.05, -0.56, 0.012)
	_poster_note.rotation.z = -0.06
	_poster_note.visible = false
	poster.add_child(_poster_note)

	# Arka duvar (iç yüz z = 6.0): vızıldayan yarık ve kazınmış sayı
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1, 0.9, 0.5)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.85, 0.35)
	glow.emission_energy_multiplier = 4.0
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wall_crack = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.04, 1.7, 0.01)
	_wall_crack.mesh = cm
	_wall_crack.material_override = glow
	_wall_crack.position = o + Vector3(1.0, 1.35, 5.99)
	_wall_crack.rotation.z = 0.08
	_wall_crack.visible = false
	add_child(_wall_crack)
	_wall_number = Label3D.new()
	_wall_number.text = "84524897598724"
	_wall_number.font_size = 46
	_wall_number.pixel_size = 0.004
	_wall_number.modulate = Color(0.22, 0.2, 0.17)
	_wall_number.outline_size = 0
	_wall_number.position = o + Vector3(1.0, 2.35, 5.985)
	_wall_number.rotation.y = PI
	_wall_number.visible = false
	add_child(_wall_number)


func set_class_night(on: bool) -> void:
	for l in class_lights:
		l.light_energy = 0.6 if on else 1.6


func flicker_class() -> void:
	var tw := create_tween()
	for k in 6:
		tw.tween_callback(func() -> void: set_class_night(true))
		tw.tween_callback(func() -> void:
			for l in class_lights:
				l.light_energy = 0.05
		)
		tw.tween_interval(0.07 + 0.05 * k)
	tw.tween_callback(func() -> void: set_class_night(true))


func show_crack(on: bool) -> void:
	if _wall_crack != null:
		_wall_crack.visible = on


func show_story_end(on: bool) -> void:
	if _poster_note != null:
		_poster_note.visible = on
	if _wall_number != null:
		_wall_number.visible = on
	show_crack(on)


# ---------------------------------------------------------------- hikaye: günlük sayfası

func _place_story_page(idx: int) -> void:
	story_page = idx
	var dist := bfs_dist(start_cell)
	var maxd := 1
	for k in dist:
		maxd = maxi(maxd, int(dist[k]))
	var cands: Array[Vector2i] = []
	var exit_cell := world_to_cell(exit_pos)
	for k in dist:
		var d := int(dist[k])
		var c: Vector2i = k
		if c == exit_cell or c == start_cell:
			continue
		if d >= int(maxd * 0.35) and d <= int(maxd * 0.8):
			cands.append(c)
	if cands.is_empty():
		for k in dist:
			cands.append(k)
	var cell := cands[rng.randi_range(0, cands.size() - 1)]
	var pos := cell_center(cell) + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
	if in_hide(pos):
		pos = cell_center(cell)
	story_node = Node3D.new()
	story_node.position = pos
	add_child(story_node)
	var paper_root := Node3D.new()
	paper_root.position.y = 0.32
	story_node.add_child(paper_root)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.96, 0.93, 0.85)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.9, 0.7)
	pm.emission_energy_multiplier = 0.8
	var pg := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.3, 0.004)
	pg.mesh = bm
	pg.material_override = pm
	pg.rotation.x = -0.25
	paper_root.add_child(pg)
	var lines := StandardMaterial3D.new()
	lines.albedo_color = Color(0.25, 0.28, 0.5)
	for k in 5:
		var ln := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.16, 0.006, 0.002)
		ln.mesh = lb
		ln.material_override = lines
		ln.position = Vector3(0, 0.09 - k * 0.04, 0.003)
		pg.add_child(ln)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.55)
	l.light_energy = 1.0
	l.omni_range = 3.0
	l.position.y = 0.5
	story_node.add_child(l)
	var sp := CPUParticles3D.new()
	sp.amount = 14
	sp.lifetime = 1.6
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.3
	sp.direction = Vector3(0, 1, 0)
	sp.spread = 30.0
	sp.initial_velocity_min = 0.1
	sp.initial_velocity_max = 0.35
	sp.gravity = Vector3(0, 0.15, 0)
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.0
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.radial_segments = 4
	sm.rings = 2
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1, 0.9, 0.6)
	smat.emission_enabled = true
	smat.emission = Color(1, 0.85, 0.5)
	smat.emission_energy_multiplier = 3.0
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	sp.mesh = sm
	sp.position.y = 0.3
	story_node.add_child(sp)


func story_pos() -> Vector3:
	if story_node != null and is_instance_valid(story_node):
		return story_node.global_position
	return Vector3(99999, 0, 99999)


func take_story_page() -> void:
	if story_node != null and is_instance_valid(story_node):
		story_node.queue_free()
	story_node = null


# ---------------------------------------------------------------- hikaye: son koridor

func _place_corridor_notes() -> void:
	var notes: Array = Story.CORRIDOR_NOTES
	var total := float(grid) * CELL
	for k in notes.size():
		var z := 14.0 + float(k) * ((total - 30.0) / float(notes.size()))
		var left := k % 2 == 0
		var lbl := Label3D.new()
		lbl.text = str(notes[k])
		lbl.font_size = 64
		lbl.pixel_size = 0.006
		lbl.outline_size = 0
		lbl.modulate = Color(0.35, 0.1, 0.08, 0.92)
		lbl.shaded = true
		if left:
			lbl.position = Vector3(WALL_T * 0.5 + 0.01, 1.6, z)
			lbl.rotation.y = PI * 0.5
		else:
			lbl.position = Vector3(CELL - WALL_T * 0.5 - 0.01, 1.6, z)
			lbl.rotation.y = -PI * 0.5
		lbl.rotation.z = randf_range(-0.05, 0.05)
		add_child(lbl)


## Kapıyı içeriden tutan kız: ışığın önünde kapkara bir siluet.
func _build_elif() -> void:
	if exit_door == null:
		return
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.015, 0.015, 0.02)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif_node = Node3D.new()
	elif_node.position = Vector3(0.26, 0, 0.32)
	exit_door.add_child(elif_node)
	var parts := [
		[_cap(0.14, 0.6), Vector3(0, 1.18, 0), Vector3(1.0, 1.0, 0.75)],    # gövde
		[_cone(0.16, 0.3, 0.5), Vector3(0, 0.78, 0), Vector3.ONE],           # etek
		[_cap(0.055, 0.55), Vector3(-0.07, 0.3, 0), Vector3.ONE],           # bacaklar
		[_cap(0.055, 0.55), Vector3(0.07, 0.3, 0), Vector3.ONE],
		[_cap(0.04, 0.12), Vector3(0, 1.52, 0), Vector3.ONE],                # boyun
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.material_override = dark
		mi.position = p[1]
		mi.scale = p[2]
		elif_node.add_child(mi)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.11
	hs.height = 0.24
	head.mesh = hs
	head.material_override = dark
	head.position = Vector3(0, 1.68, 0)
	elif_node.add_child(head)
	var hair := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.22, 0.42, 0.1)
	hair.mesh = hb
	hair.material_override = dark
	hair.position = Vector3(0, 1.5, -0.08)
	elif_node.add_child(hair)
	# kapıyı tutan kol (kasaya uzanır)
	var hold := Node3D.new()
	hold.position = Vector3(0.15, 1.42, 0)
	# omuzdan kapı kasasının iç yüzüne doğru (kapı yerelinde ~(0.55, 1.95, 0.1))
	hold.quaternion = Quaternion(Vector3.DOWN, Vector3(0.14, 0.53, -0.22).normalized())
	elif_node.add_child(hold)
	var ha := MeshInstance3D.new()
	ha.mesh = _cap(0.035, 0.62)
	ha.material_override = dark
	ha.position = Vector3(0, -0.3, 0)
	hold.add_child(ha)
	# sallanacak kol
	_elif_wave_arm = Node3D.new()
	_elif_wave_arm.position = Vector3(-0.15, 1.42, 0)
	_elif_wave_arm.rotation.z = -0.12
	elif_node.add_child(_elif_wave_arm)
	var wa := MeshInstance3D.new()
	wa.mesh = _cap(0.035, 0.62)
	wa.material_override = dark
	wa.position = Vector3(0, -0.3, 0)
	_elif_wave_arm.add_child(wa)


func elif_wave() -> void:
	if _elif_wave_arm == null:
		return
	var tw := create_tween()
	tw.tween_property(_elif_wave_arm, "rotation:z", -2.5, 1.2)
	tw.tween_property(_elif_wave_arm, "rotation:x", 0.25, 0.4)
	tw.tween_property(_elif_wave_arm, "rotation:x", -0.25, 0.4)
	tw.tween_property(_elif_wave_arm, "rotation:x", 0.0, 0.4)


func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0 + 0.01)
	c.radial_segments = 12
	c.rings = 4
	return c


func _cone(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 14
	return c



# ---------------------------------------------------------------- gerçekçi eşyalar

func _decor_water_cooler(spot: Node3D) -> void:
	var white := _mat(Color(0.88, 0.88, 0.86), 0.5)
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.45, 0.65, 0.95, 0.55)
	blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blue.roughness = 0.1
	_box(spot, Vector3(0.34, 0.95, 0.34), Vector3(0, 0.475, 0.25), white)
	_box(spot, Vector3(0.08, 0.05, 0.06), Vector3(-0.07, 0.72, 0.44), _mat(Color(0.8, 0.15, 0.1)))
	_box(spot, Vector3(0.08, 0.05, 0.06), Vector3(0.07, 0.72, 0.44), _mat(Color(0.15, 0.3, 0.8)))
	var bottle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.15
	cm.height = 0.42
	bottle.mesh = cm
	bottle.material_override = blue
	bottle.position = Vector3(0, 1.16, 0.25)
	spot.add_child(bottle)


func _decor_cabinet(spot: Node3D) -> void:
	var metal := _mat(Color(0.42, 0.44, 0.42), 0.45)
	metal.metallic = 0.6
	var dark := _mat(Color(0.12, 0.12, 0.12), 0.5)
	var open_d := rng.randi_range(0, 3)
	_box(spot, Vector3(0.48, 1.32, 0.6), Vector3(0, 0.66, 0.32), metal)
	for k in 4:
		var y := 0.2 + k * 0.32
		var dz := 0.32 if k == open_d else 0.0
		_box(spot, Vector3(0.44, 0.28, 0.03), Vector3(0, y, 0.63 + dz), metal)
		_box(spot, Vector3(0.14, 0.03, 0.03), Vector3(0, y + 0.06, 0.66 + dz), dark)
		if k == open_d:
			_box(spot, Vector3(0.42, 0.22, 0.3), Vector3(0, y, 0.5 + dz * 0.5), _mat(Color(0.85, 0.82, 0.72)))


func _decor_extinguisher(spot: Node3D) -> void:
	var red := _mat(Color(0.75, 0.06, 0.05), 0.35)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.085
	cyl.height = 0.5
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = red
	mi.position = Vector3(rng.randf_range(-0.6, 0.6), 0.85, 0.12)
	spot.add_child(mi)
	_box(spot, Vector3(0.05, 0.08, 0.05), mi.position + Vector3(0, 0.29, 0), _mat(Color(0.1, 0.1, 0.1)))
	_box(spot, Vector3(0.2, 0.03, 0.12), mi.position + Vector3(0, -0.27, 0), _mat(Color(0.25, 0.25, 0.25)))
	var sign_l := Label3D.new()
	sign_l.text = "YANGIN\nTÜPÜ"
	sign_l.font_size = 28
	sign_l.pixel_size = 0.004
	sign_l.modulate = Color(0.95, 0.2, 0.15)
	sign_l.position = mi.position + Vector3(0, 0.45, -0.07)
	spot.add_child(sign_l)


func _decor_outlet(spot: Node3D) -> void:
	var plate := _mat(Color(0.9, 0.88, 0.84), 0.6)
	var x := rng.randf_range(-0.9, 0.9)
	_box(spot, Vector3(0.09, 0.09, 0.015), Vector3(x, 0.3, 0.008), plate)
	_box(spot, Vector3(0.012, 0.025, 0.01), Vector3(x - 0.02, 0.3, 0.017), _mat(Color(0.05, 0.05, 0.05)))
	_box(spot, Vector3(0.012, 0.025, 0.01), Vector3(x + 0.02, 0.3, 0.017), _mat(Color(0.05, 0.05, 0.05)))


func _decor_vent(spot: Node3D) -> void:
	var metal := _mat(Color(0.6, 0.6, 0.58), 0.4)
	var x := rng.randf_range(-0.7, 0.7)
	var y := wall_h - 0.45
	_box(spot, Vector3(0.6, 0.34, 0.03), Vector3(x, y, 0.015), metal)
	for k in 6:
		_box(spot, Vector3(0.54, 0.018, 0.03), Vector3(x, y - 0.13 + k * 0.052, 0.03), _mat(Color(0.12, 0.12, 0.12)))


func _decor_bin(spot: Node3D) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 0.15
	cyl.height = 0.42
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = _mat(Color(0.25, 0.27, 0.3), 0.6)
	mi.position = Vector3(rng.randf_range(-0.8, 0.8), 0.21, 0.3)
	if rng.randf() < 0.4:
		mi.rotation.z = PI * 0.5
		mi.position.y = 0.18
	spot.add_child(mi)


func _decor_office_chair(spot: Node3D) -> void:
	var black := _mat(Color(0.08, 0.08, 0.09), 0.7)
	var metal := _mat(Color(0.5, 0.5, 0.52), 0.3)
	var ch := Node3D.new()
	ch.position = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(0.5, 1.0))
	ch.rotation.y = rng.randf_range(-PI, PI)
	spot.add_child(ch)
	if rng.randf() < 0.35:
		ch.rotation.x = PI * 0.5   # devrilmiş
		ch.position.y = 0.3
	_box(ch, Vector3(0.48, 0.08, 0.46), Vector3(0, 0.48, 0), black)
	_box(ch, Vector3(0.46, 0.55, 0.07), Vector3(0, 0.82, 0.22), black)
	_box(ch, Vector3(0.05, 0.4, 0.05), Vector3(0, 0.25, 0), metal)
	for k in 5:
		var a := TAU * float(k) / 5.0
		_box(ch, Vector3(0.04, 0.04, 0.3), Vector3(sin(a) * 0.14, 0.05, cos(a) * 0.14), metal)


# ---------------------------------------------------------------- el feneri pilleri

func _place_batteries(count: int) -> void:
	var body_m := _mat(Color(0.1, 0.1, 0.1), 0.4)
	var top_m := StandardMaterial3D.new()
	top_m.albedo_color = Color(0.95, 0.75, 0.1)
	top_m.emission_enabled = true
	top_m.emission = Color(1.0, 0.75, 0.1)
	top_m.emission_energy_multiplier = 0.9
	var placed := 0
	var tries := 0
	while placed < count and tries < 200:
		tries += 1
		var cell := random_cell()
		if cell == start_cell:
			continue
		var b := Node3D.new()
		for k in 2:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.035
			cyl.bottom_radius = 0.035
			cyl.height = 0.14
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = body_m if k == 0 else top_m
			mi.scale = Vector3.ONE if k == 0 else Vector3(1.02, 0.4, 1.02)
			mi.position = Vector3(0, 0.07 if k == 0 else 0.12, 0)
			b.add_child(mi)
		b.rotation.z = PI * 0.5
		b.position = cell_center(cell) + Vector3(rng.randf_range(-1.2, 1.2), 0.04, rng.randf_range(-1.2, 1.2))
		add_child(b)
		batteries.append(b)
		placed += 1


func take_battery(i: int) -> void:
	if i >= 0 and i < batteries.size() and batteries[i] != null:
		batteries[i].queue_free()
		batteries[i] = null


# ---------------------------------------------------------------- performans

## Küçük eşyaları uzaktan çizme (FPS için)
func _cull_small(n: Node) -> void:
	for ch in n.get_children():
		if ch is MeshInstance3D:
			var mi: MeshInstance3D = ch
			if mi.mesh != null:
				var sz := mi.mesh.get_aabb().size * mi.scale
				if maxf(sz.x, maxf(sz.y, sz.z)) < 2.0:
					mi.visibility_range_end = 30.0
					mi.visibility_range_end_margin = 3.0
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif ch is Label3D:
			var lb: Label3D = ch
			lb.visibility_range_end = 24.0
		if ch.get_child_count() > 0:
			_cull_small(ch)
