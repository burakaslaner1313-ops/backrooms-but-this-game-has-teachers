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
var _elif_anim: AnimationPlayer
var poster_yazi: Label3D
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
var titreme := true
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

const PANEL_GUC := 3.4
const PARCA := 2.0 * CELL        # duvar/zemin parça boyu: her parçaya az lamba düşer (mobil sınırı 8)
var anomali := "":
	set(v):
		anomali = v
		if v == "zifiri":
			for i in lights.size():
				if i % 4 != 0:
					lights[i]["olu"] = true
					_set_light(lights[i], false)
var kesinti := false             # elektrik kesintisi: bütün lambalar söner
var _kesinti_t := 50.0
var _aydin := 0.0
const Dekor := preload("res://scripts/dekor.gd")
const GURULTU := preload("res://dokular/gurultu.png")
var kalite := 2
var _ortucu: Array = []
var _komsu := {}             # yol bulma için hazır komşuluk tablosu
var _hazir := false
var ek_golge: Array = []
var su_h := 0.0              # >0: zemin katta su var
var _don_t := 0.0
var _golge_t := 0.0
var _parcalar := {}
var _supurge := {}
var supurge_mat: StandardMaterial3D

# Katlar ve merdivenler
const Katman := preload("res://scripts/katman.gd")
const FX := preload("res://scripts/fx.gd")
const Yazi := preload("res://scripts/yazi.gd")
var kat := 1
var merdivenler: Array = []
var _mer_xz := {}                # zemin kat hücresi -> merdiven
var gecersiz := {}               # merdiven hücreleri: eşya / doğma noktası olmaz
var baglar := {}                 # katlar arası bağlantı: hücre -> hücre
var guvenli := Vector2i(-1, -1)  # güvenli oda hücresi

# Etkileşimli eşyalar
const Esyalar := preload("res://scripts/esyalar.gd")
var etk: Array = []
var dolu := {}                   # duvarında eşya olan hücreler
var gorev := ""
var kod := ""
var fuse_box: Node3D


## dark_level: 0 (menü) .. 5 (en karanlık katman)
func build(seed_value: int, grid_size: int, is_demo: bool, quality: int, dark_level: int = 1, mission_count: int = 0, kat_say: int = 1, gorevli: bool = false) -> void:
	kat = kat_say
	kalite = quality
	broken_chance = minf(0.42 + 0.03 * dark_level, 0.74)
	flicker_chance = 0.24 + 0.02 * dark_level
	ambient_energy = maxf(0.105 - 0.006 * dark_level, 0.05)
	theme_id = clampi(dark_level, 1, 10)
	if theme_id == 9 or theme_id == 5:
		ambient_energy = 0.1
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
		if not is_demo:
			_guvenli_sec()
	_build_level()
	_setup_environment()
	start_cell = Vector2i(0, 0)
	if not corridor:
		start_cell = random_cell()
		while start_cell.x >= grid:
			start_cell = random_cell()
	_place_exit()
	_place_bottles(bottle_count)
	if not demo and not corridor:
		_place_hides()
	if mission_count > 0:
		_build_mission(mission_count)
	if not demo and not corridor:
		Esyalar.yerlestir(self, Katman.bilgi(theme_id), gorevli)
	if not demo:
		_place_decor()
	if not demo and not corridor and theme_id >= 1 and theme_id <= Story.PAGE_COUNT:
		_place_story_page(theme_id - 1)
	if not demo and corridor:
		_place_corridor_notes()
		_build_elif()
	if not demo and not corridor:
		_place_batteries(maxi(2, grid * genislik() / 70))
	if not demo:
		_build_classroom()
		_build_garden()
	if not demo and not corridor:
		Dekor.yerlestir(self)
	apply_quality(quality)
	_cull_small(self)
	_ortucu_kur()
	_hazir = true
	# sürekli kıpırdayan küçük eşyalar yakındaki lambanın gölgesini her kare yeniden çizdirir
	for n in bottles + [story_node]:
		if n != null:
			for g in n.find_children("*", "GeometryInstance3D", true, false):
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if demo:
		_setup_demo_cam()


# ---------------------------------------------------------------- labirent

func kat_h() -> float:
	return wall_h + 0.3


func genislik() -> int:
	return grid * kat


## Her kat ayrı bir labirent; katlar merdiven hücreleriyle bağlanır.
## Hücre (x + kat * grid, y): üst kat, ızgarada sağa eklenmiş gibi numaralanır.
func _generate_maze() -> void:
	east.clear()
	south.clear()
	for x in genislik():
		east.append([])
		south.append([])
		for y in grid:
			east[x].append(true)
			south[x].append(true)
	if kat > 1:
		_merdiven_sec()
	for k in kat:
		var ilk := Vector2i(k * grid, 0)
		var visited := {ilk: true}
		var stack: Array[Vector2i] = [ilk]
		while not stack.is_empty():
			var c: Vector2i = stack.back()
			var nbrs: Array[Vector2i] = []
			for d in DIRS:
				var n: Vector2i = c + d
				if in_grid(n) and n.x / grid == k and not visited.has(n) and not gecersiz.has(n):
					nbrs.append(n)
			if nbrs.is_empty():
				stack.pop_back()
			else:
				var n2: Vector2i = nbrs[rng.randi_range(0, nbrs.size() - 1)]
				_open_between(c, n2)
				visited[n2] = true
				stack.append(n2)
		for x in range(k * grid, (k + 1) * grid):
			for y in grid:
				if x % grid < grid - 1 and east[x][y] and rng.randf() < extra_open:
					east[x][y] = false
				if y < grid - 1 and south[x][y] and rng.randf() < extra_open:
					south[x][y] = false
	for m in merdivenler:
		var g := Vector2i(grid, 0)
		for c in [m["s1"], m["s2"], m["s1"] + g, m["s2"] + g]:
			_duvarla(c)
		_open_between(m["giris"], m["s1"])
		_open_between(m["s1"], m["s2"])
		_open_between(m["s1"] + g, m["s2"] + g)
		_open_between(m["s2"] + g, m["cikis"])
		baglar[m["s2"]] = m["cikis"]
		baglar[m["cikis"]] = m["s2"]


## Tek girişi olan (ya da öyle yapılabilen) bir hücreyi güvenli oda seç
func _guvenli_sec() -> void:
	var toplam := bfs_dist(Vector2i(0, 0)).size()
	for i in 200:
		var c := random_cell()
		if c.x >= grid or c == Vector2i.ZERO:
			continue
		var acik := komsular(c)
		if acik.is_empty() or baglar.has(c):
			continue
		var yakin_mer := false
		for n in acik:
			if gecersiz.has(n):
				yakin_mer = true
		if yakin_mer or (acik.size() > 1 and i < 90):
			continue
		if acik.size() > 1:
			var e0 := [east[c.x][c.y], south[c.x][c.y], east[c.x - 1][c.y] if c.x > 0 else true, south[c.x][c.y - 1] if c.y > 0 else true]
			_duvarla(c)
			_open_between(c, acik[0])
			if bfs_dist(Vector2i(0, 0)).size() != toplam:
				east[c.x][c.y] = e0[0]
				south[c.x][c.y] = e0[1]
				if c.x > 0:
					east[c.x - 1][c.y] = e0[2]
				if c.y > 0:
					south[c.x][c.y - 1] = e0[3]
				continue
		guvenli = c
		return


func _duvarla(c: Vector2i) -> void:
	east[c.x][c.y] = true
	south[c.x][c.y] = true
	if c.x > 0:
		east[c.x - 1][c.y] = true
	if c.y > 0:
		south[c.x][c.y - 1] = true


func _merdiven_sec() -> void:
	var sayi := 2 if grid >= 14 else 1
	var deneme := 0
	while merdivenler.size() < sayi and deneme < 200:
		deneme += 1
		var d := 1 if rng.randf() < 0.5 else -1
		var s1 := Vector2i(rng.randi_range(3, grid - 4), rng.randi_range(2, grid - 3))
		var s2 := s1 + Vector2i(d, 0)
		var ok := true
		for x in [s1.x - d, s2.x + d]:
			if x < 1 or x > grid - 2:
				ok = false
		for m in merdivenler:
			if absi(m["s1"].x - s1.x) + absi(m["s1"].y - s1.y) < grid / 2:
				ok = false
		if not ok:
			continue
		merdivenler.append({"s1": s1, "s2": s2, "d": d, "giris": s1 - Vector2i(d, 0), "cikis": s2 + Vector2i(d + grid, 0)})
		for c in [s1, s2]:
			gecersiz[c] = true
			gecersiz[c + Vector2i(grid, 0)] = true
			_mer_xz[c] = merdivenler.back()


## Verilen noktanın bulunduğu yerin zemin yüksekliği (rampa dahil)
func zemin_y(p: Vector3) -> float:
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if _mer_xz.has(c):
		var m: Dictionary = _mer_xz[c]
		var bas: float = (m["s1"].x + (0.0 if m["d"] > 0 else 1.0)) * CELL
		var t: float = ((p.x - bas) * m["d"] - 0.6) / (CELL * 2.0 - 1.2)
		return clampf(t, 0.0, 1.0) * kat_h()
	return clampi(floori((p.y + 0.8) / kat_h()), 0, kat - 1) * kat_h()


## Kat farkını da sayan uzaklık (üst kattaki şey yakında sayılmaz)
func mesafe(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() + maxf(absf(a.y - b.y) - 1.2, 0.0) * 6.0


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
	return c.x >= 0 and c.y >= 0 and c.x < genislik() and c.y < grid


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
	if not in_grid(n) or (n.x >= grid and gecersiz.has(n)):
		return false   # üst kattaki merdiven boşluğu yürünemez
	if n.x == c.x + 1 and n.y == c.y:
		return not east[c.x][c.y]
	if n.x == c.x - 1 and n.y == c.y:
		return not east[n.x][n.y]
	if n.y == c.y + 1:
		return not south[c.x][c.y]
	if n.y == c.y - 1:
		return not south[n.x][n.y]
	return false


func komsular(c: Vector2i) -> Array[Vector2i]:
	if _hazir and _komsu.has(c):
		return _komsu[c]
	var out: Array[Vector2i] = []
	for d in DIRS:
		if can_move(c, c + d):
			out.append(c + d)
	if baglar.has(c):
		out.append(baglar[c])
	if _hazir:
		_komsu[c] = out
	return out


func cell_center(c: Vector2i) -> Vector3:
	var y := float(c.x / grid) * kat_h()
	if _mer_xz.has(c):
		y = kat_h() * (0.25 if _mer_xz[c]["s1"] == c else 0.75)
	return Vector3((c.x % grid + 0.5) * CELL, y, (c.y + 0.5) * CELL)


func world_to_cell(p: Vector3) -> Vector2i:
	var c := Vector2i(clampi(int(floor(p.x / CELL)), 0, grid - 1), clampi(int(floor(p.z / CELL)), 0, grid - 1))
	if kat > 1 and not _mer_xz.has(c):
		c.x += clampi(floori((p.y + 0.8) / kat_h()), 0, kat - 1) * grid
	return c


func random_cell() -> Vector2i:
	for i in 60:
		var c := Vector2i(rng.randi_range(0, genislik() - 1), rng.randi_range(0, grid - 1))
		if not gecersiz.has(c) and c != guvenli:
			return c
	return Vector2i.ZERO


func fx_random_cell() -> Vector2i:
	for i in 60:
		var c := Vector2i(fx_rng.randi_range(0, genislik() - 1), fx_rng.randi_range(0, grid - 1))
		if not gecersiz.has(c) and c != guvenli:
			return c
	return Vector2i.ZERO


func fx_random_cell_near(c: Vector2i, r: int) -> Vector2i:
	var k := c.x / grid * grid
	for i in 30:
		var n := Vector2i(clampi(c.x + fx_rng.randi_range(-r, r), k, k + grid - 1), clampi(c.y + fx_rng.randi_range(-r, r), 0, grid - 1))
		if not gecersiz.has(n) and n != guvenli:
			return n
	return c


func bfs_dist(from: Vector2i) -> Dictionary:
	var dist := {}
	dist[from] = 0
	var q: Array[Vector2i] = [from]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for n in komsular(c):
			if not dist.has(n):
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
		for n in komsular(c):
			if not prev.has(n):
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

func _yuzey(v: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/yuzey.gdshader")
	m.set_shader_parameter("doku", Katman.doku(v[0]))
	m.set_shader_parameter("doku_n", Katman.doku(v[0] + "_n"))
	m.set_shader_parameter("gurultu", GURULTU)
	m.set_shader_parameter("olcek", v[1])
	m.set_shader_parameter("renk", Color(v[2]))
	m.set_shader_parameter("kir", v[3])
	m.set_shader_parameter("islak", v[4])
	m.set_shader_parameter("n_guc", v[5])
	m.set_shader_parameter("kat_h", kat_h())
	m.set_shader_parameter("duvar_h", wall_h)
	if v.size() > 6:
		m.set_shader_parameter("alt_renk", Color(v[6]))
		m.set_shader_parameter("alt_h", v[7])
	return m


func _make_materials() -> void:
	var y: Array = Katman.YUZEY[theme_id]
	wall_mat = _yuzey(y[0])
	floor_mat = _yuzey(y[1])
	ceil_mat = _yuzey(y[2])
	supurge_mat = _mat(Color(th.get("supurge", Color(0.23, 0.18, 0.11))), 0.45)
	panel_mat = StandardMaterial3D.new()
	panel_mat.albedo_color = Color(1, 1, 0.95)
	panel_mat.emission_enabled = true
	panel_mat.emission = th["panel"]
	panel_mat.emission_energy_multiplier = PANEL_GUC
	dark_panel_mat = StandardMaterial3D.new()
	dark_panel_mat.albedo_color = Color(0.35, 0.33, 0.28)


# ---------------------------------------------------------------- seviye

func _add_wall(center: Vector3, size: Vector3) -> void:
	_parcala(_parcalar, center, size)
	_parcala(_supurge, Vector3(center.x, center.y - size.y * 0.5 + 0.055, center.z), Vector3(size.x + 0.035, 0.11, size.z + 0.035))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = center
	_walls_body.add_child(col)
	_ortucu.append([center, size])


## Duvarların arkasında kalan her şey (nesne, yaratık, ışık) çizilmez
func _ortucu_kur() -> void:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for w in _ortucu:
		var c: Vector3 = w[0]
		# biraz ince: duvarın kendi yüzeyindeki nesneler yanlışlıkla gizlenmesin
		var h: Vector3 = (w[1] as Vector3) * 0.5 - Vector3(0.03, 0.02, 0.03)
		if h.x <= 0.0 or h.y <= 0.0 or h.z <= 0.0:
			continue
		var n := v.size()
		for k in 8:
			v.append(c + Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
		for f in [0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4, 2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5]:
			ix.append(n + f)
	_ortucu.clear()
	if v.is_empty():
		return
	var o := ArrayOccluder3D.new()
	o.set_arrays(v, ix)
	var oi := OccluderInstance3D.new()
	oi.occluder = o
	add_child(oi)


func _parcala(hedef: Dictionary, center: Vector3, size: Vector3) -> void:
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
			if not hedef.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				hedef[key] = st
			var bm := BoxMesh.new()
			bm.size = Vector3(x1 - x0, size.y, z1 - z0)
			hedef[key].append_from(bm, 0, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, center.y, (z0 + z1) * 0.5)))


func _begin_walls() -> void:
	_walls_body = StaticBody3D.new()
	add_child(_walls_body)
	_parcalar.clear()


func _end_walls() -> void:
	for cift in [[_parcalar, wall_mat], [_supurge, supurge_mat]]:
		for key in cift[0]:
			var mi := MeshInstance3D.new()
			mi.mesh = cift[0][key].commit()
			mi.material_override = cift[1]
			if cift[1] == supurge_mat:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		cift[0].clear()


## Bir katın zemini ya da tavanı: PARCA boyunda karelere bölünür, merdiven boşlukları delik kalır
func _duzlem(k: int, y: float, ters: bool, m: Material) -> void:
	var parca := {}
	for x in grid:
		for z in grid:
			if kat > 1 and _mer_xz.has(Vector2i(x, z)) and ((ters and k == 0) or (not ters and k == 1)):
				continue
			var key := Vector2i(x / 2, z / 2)
			if not parca.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				parca[key] = st
			var pm := PlaneMesh.new()
			pm.size = Vector2(CELL, CELL)
			pm.flip_faces = ters
			parca[key].append_from(pm, 0, Transform3D(Basis(), Vector3((x + 0.5) * CELL, y, (z + 0.5) * CELL)))
	for key in parca:
		var mi := MeshInstance3D.new()
		mi.mesh = parca[key].commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(mi)


## Üst katın döşemesi (çarpışma): merdiven boşlukları açık
func _doseme(k: int) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	for z in grid:
		var x := 0
		while x < grid:
			if _mer_xz.has(Vector2i(x, z)):
				x += 1
				continue
			var x0 := x
			while x < grid and not _mer_xz.has(Vector2i(x, z)):
				x += 1
			var col := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3((x - x0) * CELL, 0.3, CELL)
			col.shape = sh
			col.position = Vector3((x0 + x) * 0.5 * CELL, k * kat_h() - 0.15, (z + 0.5) * CELL)
			body.add_child(col)


func _build_merdiven(m: Dictionary) -> void:
	var d: float = m["d"]
	var h := kat_h()
	var bas := Vector3((m["s1"].x + (0.0 if d > 0 else 1.0)) * CELL + d * 0.6, 0, (m["s1"].y + 0.5) * CELL)
	var boy := CELL * 2.0 - 1.2
	var kok := Node3D.new()
	kok.position = bas
	kok.rotation.y = 0.0 if d > 0 else PI
	add_child(kok)
	# basamaklar (yerel +X yukarı)
	var n := ceili(h / 0.175)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var ust := h * (i + 1) / n
		var bm := BoxMesh.new()
		bm.size = Vector3(boy / n, ust, CELL - WALL_T)
		st.append_from(bm, 0, Transform3D(Basis(), Vector3((i + 0.5) * boy / n, ust * 0.5, 0)))
		var bu := BoxMesh.new()
		bu.size = Vector3(0.05, 0.022, CELL - WALL_T)
		st2.append_from(bu, 0, Transform3D(Basis(), Vector3(i * boy / n + 0.012, ust, 0)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = floor_mat
	kok.add_child(mi)
	var mi2 := MeshInstance3D.new()
	mi2.mesh = st2.commit()
	mi2.material_override = _dmat("basamak", Color(0.55, 0.46, 0.2), 0.5)
	kok.add_child(mi2)
	# merdiven boşluğunun üst kat hizasındaki alın döşemesi
	_box(kok, Vector3(0.6, 0.3, CELL - WALL_T), Vector3(boy + 0.3, h - 0.151, 0), floor_mat)
	# çarpışma: düz rampa + üst sahanlık
	var body := StaticBody3D.new()
	kok.add_child(body)
	var rampa := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	var uz := sqrt(boy * boy + h * h)
	sh.size = Vector3(uz + 0.3, 0.2, CELL)
	rampa.shape = sh
	rampa.rotation.z = atan2(h, boy)
	rampa.position = Vector3(boy * 0.5, h * 0.5, 0) + Vector3(sin(rampa.rotation.z), -cos(rampa.rotation.z), 0) * 0.1
	body.add_child(rampa)
	var sah := CollisionShape3D.new()
	var sb := BoxShape3D.new()
	sb.size = Vector3(0.6, 0.3, CELL)
	sah.shape = sb
	sah.position = Vector3(boy + 0.38, h - 0.15, 0)   # rampanın ucu sahanlığın biraz üstüne biner: takılma olmaz
	body.add_child(sah)
	# korkuluklar
	var metal := _dmat("korkuluk", Color(0.32, 0.32, 0.33), 0.35)
	metal.metallic = 0.8
	for z in [-1.0, 1.0]:
		var zz: float = z * (CELL * 0.5 - WALL_T * 0.5 - 0.09)
		var r := _dcyl(kok, 0.025, uz, Vector3(boy * 0.5, h * 0.5 + 0.92, zz), metal, Vector3(0, 0, atan2(h, boy) - PI * 0.5))
		r.name = "korkuluk"
		for i in 5:
			_dbox(kok, Vector3(0.03, 0.03, 0.1), Vector3(boy * (0.1 + i * 0.2), h * (0.1 + i * 0.2) + 0.9, zz + z * 0.05), metal)
	# yön levhaları
	for i in 2:
		var lb := Label3D.new()
		lb.text = "2. KAT  ↑" if i == 0 else "1. KAT  ↓"
		lb.font = Yazi.baslik()
		lb.font_size = 90
		lb.pixel_size = 0.004
		lb.outline_size = 0
		lb.modulate = Color(0.95, 0.9, 0.7)
		lb.shaded = true
		lb.position = Vector3(0.9 if i == 0 else boy - 0.6, 1.9 if i == 0 else h + 1.9, -(CELL * 0.5 - WALL_T * 0.5 - 0.02))
		kok.add_child(lb)
	var l := OmniLight3D.new()
	l.light_color = th["light"]
	l.light_energy = float(th["light_energy"]) * 0.7
	l.omni_range = 7.5
	l.position = Vector3(boy * 0.5, h + wall_h - 0.5, 0)
	kok.add_child(l)


func _build_level() -> void:
	var size := grid * CELL
	var fb := StaticBody3D.new()
	var fc := CollisionShape3D.new()
	var fs := BoxShape3D.new()
	fs.size = Vector3(size, 1.0, size)
	fc.shape = fs
	fb.add_child(fc)
	fb.position = Vector3(size * 0.5, -0.5, size * 0.5)
	add_child(fb)
	_begin_walls()
	for k in kat:
		var y0 := k * kat_h()
		var hh := wall_h if k == kat - 1 else kat_h()
		var yc := y0 + hh * 0.5
		var kx := k * grid
		_duzlem(k, y0, false, floor_mat)
		_duzlem(k, y0 + wall_h, true, ceil_mat)
		if k > 0:
			_doseme(k)
		_add_wall(Vector3(size * 0.5, yc, 0.0), Vector3(size + WALL_T, hh, WALL_T))
		_add_wall(Vector3(size * 0.5, yc, size), Vector3(size + WALL_T, hh, WALL_T))
		_add_wall(Vector3(0.0, yc, size * 0.5), Vector3(WALL_T, hh, size + WALL_T))
		_add_wall(Vector3(size, yc, size * 0.5), Vector3(WALL_T, hh, size + WALL_T))
		for x in grid - 1:
			var y := 0
			while y < grid:
				if east[kx + x][y]:
					var i0 := y
					while y < grid and east[kx + x][y]:
						y += 1
					_add_wall(Vector3((x + 1) * CELL, yc, (i0 + y) * CELL * 0.5), Vector3(WALL_T, hh, (y - i0) * CELL + WALL_T))
				else:
					y += 1
		for y in grid - 1:
			var x := 0
			while x < grid:
				if south[kx + x][y]:
					var j0 := x
					while x < grid and south[kx + x][y]:
						x += 1
					_add_wall(Vector3((j0 + x) * CELL * 0.5, yc, (y + 1) * CELL), Vector3((x - j0) * CELL + WALL_T, hh, WALL_T))
				else:
					x += 1
		if pillars:
			for x in range(1, grid):
				for y in range(1, grid):
					if rng.randf() < 0.45 and not _mer_yakin(x, y):
						_add_wall(Vector3(x * CELL, yc, y * CELL), Vector3(0.7, hh, 0.7))
	_end_walls()
	for m in merdivenler:
		_build_merdiven(m)

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.14, 0.03, 0.54)
	var kasa_mesh := BoxMesh.new()
	kasa_mesh.size = Vector3(1.26, 0.07, 0.66)
	var static_on: Array = []
	var static_off: Array = []
	var kasa: Array = []
	for k in kat:
		for x in grid:
			for y in grid:
				if corridor and x != 0:
					continue
				if kat > 1 and _mer_xz.has(Vector2i(x, y)):
					continue
				var pos := cell_center(Vector2i(k * grid + x, y)) + Vector3(0, wall_h - 0.055, 0)
				var broken := rng.randf() < broken_chance
				var flick := rng.randf() < flicker_chance
				kasa.append(pos + Vector3(0, 0.03, 0))
				if broken:
					static_off.append(pos)
					continue
				if x % 2 == 0 and y % 2 == 0 or corridor:
					var mi := MeshInstance3D.new()
					mi.mesh = panel_mesh
					mi.position = pos
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var m := panel_mat.duplicate() as StandardMaterial3D
					mi.material_override = m
					add_child(mi)
					var l := OmniLight3D.new()
					l.position = pos + Vector3(0, -0.35, 0)
					l.light_color = th["light"]
					l.light_energy = float(th["light_energy"]) * 1.15
					l.light_size = 0.25
					l.light_volumetric_fog_energy = 0.7
					l.light_specular = 0.3      # ıslak zeminde patlamasın
					l.omni_range = 7.0
					l.omni_attenuation = 1.35
					l.shadow_enabled = false
					l.distance_fade_enabled = true
					l.distance_fade_begin = 30.0
					l.distance_fade_length = 8.0
					add_child(l)
					lights.append({"light": l, "mat": m, "pos": l.position, "flicker": flick, "on": true, "t": 0.5})
				else:
					static_on.append(pos)
	_multimesh(kasa_mesh, _dmat("lamba_kasa", Color(0.7, 0.69, 0.62), 0.5), kasa)
	_multimesh(panel_mesh, panel_mat, static_on)
	_multimesh(panel_mesh, dark_panel_mat, static_off)


func _mer_yakin(x: int, y: int) -> bool:
	for c in [Vector2i(x, y), Vector2i(x - 1, y), Vector2i(x, y - 1), Vector2i(x - 1, y - 1)]:
		if _mer_xz.has(c) or _mer_xz.has(c + Vector2i(1, 0)) or _mer_xz.has(c - Vector2i(1, 0)):
			return true
	return false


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
	env.background_color = Color(th["bg"]) * 0.2
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = th["ambient"]
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.4
	env.ssao_power = 1.6
	env.ssil_intensity = 0.8
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.2
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = false
	env.sdfgi_min_cell_size = 0.25
	env.sdfgi_cascades = 3
	env.sdfgi_energy = 0.8
	env.sdfgi_bounce_feedback = 0.3
	env.volumetric_fog_albedo = Color(th["light"]).lerp(Color.WHITE, 0.5)
	env.volumetric_fog_density = 0.022
	env.volumetric_fog_length = 26.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.3
	env.fog_enabled = true
	env.fog_light_color = Color(th["fog"]) * _sis_renk()
	env.fog_density = _sis_yogunluk()
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.92
	set_parlaklik(1.0)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _sis_renk() -> float:
	return 0.5 if corridor else 0.1


func _sis_yogunluk() -> float:
	return float(th["fog_d"]) * 0.8 + (0.01 if corridor else 0.018)


func set_parlaklik(p: float) -> void:
	if env != null:
		env.tonemap_exposure = 1.35 * p


## Sınıfta, bahçede ve sinematiklerde normal ışık; labirentte karanlık
func aydinlik(delta: float, on: bool) -> void:
	if env == null:
		return
	_aydin = move_toward(_aydin, 1.0 if on else 0.0, delta * 4.0)
	env.ambient_light_energy = lerpf(ambient_energy, 0.16, _aydin)
	var sis := anomali == "sis"
	env.fog_density = lerpf(_sis_yogunluk() * (3.2 if sis else 1.0), 0.004, _aydin)
	env.fog_light_color = Color(th["fog"]).lerp(Color(0.42, 0.45, 0.48), 0.6 if sis else 0.0) * lerpf(0.3 if sis else _sis_renk(), 1.0, _aydin)
	env.volumetric_fog_density = lerpf(0.05 if sis else 0.022, 0.022, _aydin)


## 0 düşük, 1 orta, 2 yüksek, 3 ultra
func apply_quality(q: int) -> void:
	kalite = q
	for m in [wall_mat, floor_mat, ceil_mat]:
		if m != null:
			m.set_shader_parameter("quality", q)
	if env == null:
		return
	var ileri := RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = q >= 1 and ileri
	env.ssil_enabled = q >= 3 and ileri
	env.ssr_enabled = q >= 2 and ileri
	env.ssr_max_steps = 56 if q >= 3 else 32
	env.sdfgi_enabled = q >= 3 and ileri and not demo
	env.volumetric_fog_enabled = q >= 2 and ileri
	env.glow_enabled = q >= 1
	var fade: float = [14.0, 22.0, 32.0, 40.0][clampi(q, 0, 3)]
	for d in lights:
		d["light"].distance_fade_begin = fade


## En yakın lambalara gerçek gölge verir (hepsine vermek çok pahalı)
func golge_guncelle(p: Vector3) -> void:
	var adet: int = [0, 0, 3, 6][clampi(kalite, 0, 3)]
	for l in ek_golge:
		var yakin: bool = kalite >= 1 and l.global_position.distance_to(p) < 11.0
		if l.shadow_enabled != yakin:
			l.shadow_enabled = yakin
	var sirali: Array = []
	if adet == 0:
		for d in lights:
			if d["light"].shadow_enabled:
				d["light"].shadow_enabled = false
		return
	for d in lights:
		var u: float = (d["pos"] as Vector3).distance_squared_to(p)
		sirali.append([u, d["light"]])
	sirali.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for i in sirali.size():
		var l: OmniLight3D = sirali[i][1]
		var on := i < adet
		if l.shadow_enabled != on:
			l.shadow_enabled = on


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
		if dist[k] > bd and k != guvenli and not gecersiz.has(k) and (corridor or _has_wall(k)):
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
	return cell.x % grid == grid - 1 or cell.x % grid == 0 or cell.y == grid - 1 or cell.y == 0 \
		or east[cell.x][cell.y] or east[cell.x - 1][cell.y] or south[cell.x][cell.y] or south[cell.x][cell.y - 1]


func _wall_side(cell: Vector2i) -> Vector2i:
	var sides: Array[Vector2i] = []
	if cell.x % grid == grid - 1 or east[cell.x][cell.y]:
		sides.append(Vector2i(1, 0))
	if cell.x % grid == 0 or east[cell.x - 1][cell.y]:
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
	var leaf_m := _ahsap(Color(0.55, 0.38, 0.22), 0.55)
	var panel_m := _ahsap(Color(0.47, 0.32, 0.18), 0.6)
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
	exit_sign.text = "ÇIKIŞ"
	exit_sign.font = Yazi.baslik(2)
	exit_sign.outline_size = 0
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
	var near := corridor or mesafe(ppos, exit_pos) < 5.0
	var target := deg_to_rad(-105.0) if (exit_unlocked and near) else 0.0
	exit_leaf.rotation.y = move_toward(exit_leaf.rotation.y, target, 2.6 * delta)
	exit_open = exit_unlocked and absf(exit_leaf.rotation.y) > deg_to_rad(55.0)
	_portal_light.light_energy = lerpf(_portal_light.light_energy, 2.5 if exit_open else 0.0, minf(1.0, 3.0 * delta))


## Oyuncu açık kapının içine (ışığa) girdi mi?
func entered_exit(ppos: Vector3) -> bool:
	if not exit_open or absf(ppos.y - exit_pos.y) > 1.5:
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
				_set_light(d, not kesinti and bool(d["on"]) and not d.has("olu"))
		if kesinti:
			return
	for d in lights:
		if d.has("olu"):
			continue
		var p: Vector3 = d["pos"]
		var near := false
		for t in threats:
			var tp: Vector3 = t
			if Vector2(p.x - tp.x, p.z - tp.z).length() < 9.0:
				near = true
				break
		if titreme and (d["flicker"] or near):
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
		if b != null and b.is_visible_in_tree():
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
	# düz renk plastik durmasın: çizik / leke / pürüz
	m.albedo_texture = Katman.doku("detay")
	m.normal_enabled = true
	m.normal_texture = Katman.doku("detay_n")
	m.normal_scale = 0.35
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.9
	return m


## Ahşap malzeme (sıra, masa, kapı)
func _ahsap(c: Color, rough: float = 0.55) -> StandardMaterial3D:
	var m := _mat(c.lerp(Color(0.5, 0.45, 0.4) * c.v, 0.35) * 1.75, rough)
	m.albedo_texture = Katman.doku("ahsap")
	m.normal_texture = Katman.doku("ahsap_n")
	m.normal_scale = 0.5
	return m


func _build_classroom() -> void:
	var wall := _mat(Color(0.62, 0.72, 0.6))
	var floor_m := _mat(Color(0.45, 0.3, 0.18), 0.6)
	var ceil_m := _mat(Color(0.9, 0.9, 0.86))
	var board := _mat(Color(0.08, 0.22, 0.14), 0.95)
	var wood := _ahsap(Color(0.6, 0.42, 0.24), 0.5)
	var metal := _mat(Color(0.3, 0.3, 0.32), 0.4)
	var frame := _mat(Color(0.5, 0.35, 0.2))

	# oda: x -5..5, z -6..6, yükseklik 3.2
	_cbox(Vector3(10.4, 0.4, 12.4), Vector3(0, -0.2, 0), floor_m, true)
	_cbox(Vector3(10.4, 0.2, 12.4), Vector3(0, 3.3, 0), ceil_m, true)
	_cbox(Vector3(10.4, 3.2, 0.2), Vector3(0, 1.6, -6.1), wall, true)
	_cbox(Vector3(10.4, 3.2, 0.2), Vector3(0, 1.6, 6.1), wall, true)
	_cbox(Vector3(0.2, 3.2, 12.4), Vector3(-5.1, 1.6, 0), wall, true)
	# doğu duvarı: kapı boşluklu
	_cbox(Vector3(0.2, 3.2, 0.5), Vector3(5.1, 1.6, -5.97), wall, true)
	_cbox(Vector3(0.2, 3.2, 10.86), Vector3(5.1, 1.6, 0.77), wall, true)
	_cbox(Vector3(0.2, 0.95, 1.1), Vector3(5.1, 2.725, -5.2), wall, true)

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
	var panel_m := _ahsap(Color(0.52, 0.36, 0.2), 0.6)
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
			if (row + colm) % 2 == 0 and not (row == 1 and colm == 1):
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
	var door_m := _ahsap(Color(0.45, 0.3, 0.18), 0.6)
	sinif_kapi = Node3D.new()
	sinif_kapi.position = CLASS_ORIGIN + Vector3(5.1, 0, -4.7)
	add_child(sinif_kapi)
	_dbox(sinif_kapi, Vector3(0.05, 2.2, 1.0), Vector3(0, 1.1, -0.5), door_m)
	_dbox(sinif_kapi, Vector3(0.06, 0.4, 0.3), Vector3(0, 1.7, -0.5), glass)
	for hz in [-0.05, 0.05]:
		_dbox(sinif_kapi, Vector3(0.05, 0.04, 0.16), Vector3(hz, 1.05, -0.85), metal)
	_build_koridor()
	_cbox(Vector3(0.08, 2.3, 0.08), Vector3(4.95, 1.15, -5.74), wframe, false)
	_cbox(Vector3(0.08, 2.3, 0.08), Vector3(4.95, 1.15, -4.66), wframe, false)
	_cbox(Vector3(0.08, 0.08, 1.16), Vector3(4.95, 2.3, -5.2), wframe, false)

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
	var shelf_m := _ahsap(Color(0.4, 0.27, 0.15), 0.8)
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



## Okul koridoru: sınıf kapısından bahçe kapısına (PTU kaçışı)
const KORIDOR_SON := 46.0
var sinif_kapi: Node3D
var _kor_isik: Array = []

func _build_koridor() -> void:
	var duvar := _yuzey(["siva", 2.4, "e9e4d0", 0.7, 0.0, 0.7, "7f9c86", 1.3])
	var zemin := _yuzey(["linolyum", 2.4, "ffffff", 0.6, 0.35, 0.6])
	var tavan := _yuzey(["tavan", 1.2, "ffffff", 0.6, 0.0, 0.8])
	for m in [duvar, zemin, tavan]:
		m.set_shader_parameter("kat_h", 50.0)
		m.set_shader_parameter("duvar_h", 3.2)
	var boy := KORIDOR_SON + 7.0
	var zc := (KORIDOR_SON - 7.0) * 0.5
	_cbox(Vector3(4.0, 0.4, boy), Vector3(7.2, -0.2, zc), zemin, true)
	_cbox(Vector3(4.0, 0.2, boy), Vector3(7.2, 3.3, zc), tavan, true)
	_cbox(Vector3(0.2, 3.2, boy), Vector3(9.3, 1.6, zc), duvar, true)
	_cbox(Vector3(0.05, 3.2, KORIDOR_SON - 6.2), Vector3(5.18, 1.6, (KORIDOR_SON + 6.2) * 0.5), duvar, true)
	_cbox(Vector3(0.04, 3.2, 10.86), Vector3(5.22, 1.6, 0.77), duvar, false)
	_cbox(Vector3(4.2, 3.2, 0.2), Vector3(7.2, 1.6, -7.0), duvar, true)
	_cbox(Vector3(4.2, 3.2, 0.2), Vector3(7.2, 1.6, KORIDOR_SON), duvar, true)
	# bahçe kapısı: camdan gün ışığı sızar
	var gun := StandardMaterial3D.new()
	gun.albedo_color = Color(1, 1, 1)
	gun.emission_enabled = true
	gun.emission = Color(1.0, 0.96, 0.82)
	gun.emission_energy_multiplier = 5.0
	var kasa := _mat(Color(0.2, 0.3, 0.26), 0.4)
	for sx in [-0.62, 0.62]:
		_cbox(Vector3(1.0, 1.9, 0.04), Vector3(7.2 + sx, 1.15, KORIDOR_SON - 0.12), gun, false)
		_cbox(Vector3(1.2, 0.1, 0.08), Vector3(7.2 + sx, 1.05, KORIDOR_SON - 0.16), kasa, false)
		_cbox(Vector3(0.1, 2.3, 0.1), Vector3(7.2 + sx * 1.95, 1.15, KORIDOR_SON - 0.15), kasa, false)
	_cbox(Vector3(0.12, 2.3, 0.1), Vector3(7.2, 1.15, KORIDOR_SON - 0.15), kasa, false)
	_cbox(Vector3(2.6, 0.12, 0.1), Vector3(7.2, 2.3, KORIDOR_SON - 0.15), kasa, false)
	var lb := Label3D.new()
	lb.text = "BAHÇE"
	lb.font = Yazi.baslik(3)
	lb.font_size = 120
	lb.pixel_size = 0.004
	lb.outline_size = 0
	lb.modulate = Color(0.3, 1.0, 0.45)
	lb.position = CLASS_ORIGIN + Vector3(7.2, 2.68, KORIDOR_SON - 0.13)
	lb.rotation.y = PI
	add_child(lb)
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.95, 0.8)
	gl.light_energy = 5.0
	gl.omni_range = 14.0
	gl.position = CLASS_ORIGIN + Vector3(7.2, 1.5, KORIDOR_SON - 1.6)
	add_child(gl)
	_kor_isik.append(gl)
	# dolaplar, banklar, panolar: koşarken etrafından dolaşılır
	var dm := _mat(Color(0.2, 0.36, 0.42), 0.4)
	var bank := _ahsap(Color(0.5, 0.34, 0.2))
	var koyu := _mat(Color(0.08, 0.08, 0.09), 0.5)
	for i in 20:
		var z := 8.0 + i * 1.8
		if i % 5 != 4:
			_cbox(Vector3(0.45, 1.9, 0.86), Vector3(5.45, 0.95, z), dm, true)
			for y in [1.55, 1.63, 1.71]:
				_cbox(Vector3(0.01, 0.02, 0.5), Vector3(5.68, y, z), koyu, false)
			_cbox(Vector3(0.02, 0.12, 0.03), Vector3(5.69, 1.05, z + 0.3), koyu, false)
	for q in [[8.7, 6.0], [6.6, 13.0], [8.3, 20.0], [6.7, 27.0], [8.5, 33.5], [6.9, 39.0]]:
		_cbox(Vector3(0.5, 0.05, 1.7), Vector3(q[0], 0.46, q[1]), bank, true)
		for dz in [-0.7, 0.7]:
			_cbox(Vector3(0.44, 0.44, 0.05), Vector3(q[0], 0.22, q[1] + dz), koyu, false)
	for z in [2.0, 16.0, 30.0]:
		_cbox(Vector3(0.04, 1.1, 1.9), Vector3(9.18, 1.65, z), _mat(Color(0.55, 0.4, 0.25), 0.95), false)
		for j in 5:
			_cbox(Vector3(0.01, 0.34, 0.26), Vector3(9.15, 1.45 + (j % 2) * 0.42, z - 0.7 + j * 0.34), _mat(Color(0.92, 0.9, 0.82).darkened(j * 0.05), 0.95), false)
	var pm := StandardMaterial3D.new()
	pm.emission_enabled = true
	pm.emission = Color(1, 0.97, 0.88)
	pm.emission_energy_multiplier = 2.5
	for i in 6:
		var z := -4.0 + i * 8.0
		_cbox(Vector3(0.5, 0.04, 1.3), Vector3(7.2, 3.17, z), pm, false)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.96, 0.85)
		l.light_energy = 2.0
		l.omni_range = 8.0
		l.position = CLASS_ORIGIN + Vector3(7.2, 2.8, z)
		add_child(l)
		_kor_isik.append(l)
	set_kapi_isik(false)


## Koridor ışıkları yalnızca kaçışta yanar (performans)
func set_kapi_isik(on: bool) -> void:
	for l in _kor_isik:
		l.visible = on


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

func _theme(t: int) -> Dictionary:
	match t:
		2:
			return {
				"name": "Beton Depo", "light": Color(0.85, 0.92, 1.0), "light_energy": 1.4, "panel": Color(0.85, 0.92, 1.0),
				"ambient": Color(0.7, 0.75, 0.82), "fog": Color(0.3, 0.32, 0.35), "fog_d": 0.035,
				"bg": Color(0.03, 0.035, 0.04), "open": 0.72, "wall_h": 4.0, "pillars": true,
			}
		3:
			return {
				"name": "Boru Koridorları", "light": Color(1.0, 0.62, 0.3), "light_energy": 1.3, "panel": Color(1.0, 0.6, 0.3),
				"ambient": Color(0.9, 0.55, 0.3), "fog": Color(0.3, 0.17, 0.08), "fog_d": 0.04,
				"bg": Color(0.04, 0.02, 0.01), "open": 0.12, "wall_h": 2.7, "pillars": false,
			}
		4:
			return {
				"name": "Terk Edilmiş Ofis", "light": Color(0.88, 1.0, 0.9), "light_energy": 1.2, "panel": Color(0.9, 1.0, 0.92),
				"ambient": Color(0.75, 0.85, 0.8), "fog": Color(0.25, 0.3, 0.28), "fog_d": 0.035,
				"bg": Color(0.02, 0.03, 0.03), "open": 0.45, "wall_h": 3.0, "pillars": false,
			}
		5:
			return {
				"name": "Kırmızı Koridorlar", "light": Color(1.0, 0.25, 0.2), "light_energy": 1.5, "panel": Color(1.0, 0.3, 0.25),
				"ambient": Color(0.9, 0.2, 0.15), "fog": Color(0.25, 0.03, 0.02), "fog_d": 0.04,
				"bg": Color(0.04, 0.0, 0.0), "open": 0.3, "wall_h": 3.2, "pillars": false,
			}
		6:
			return {
				"name": "Havuz Odaları", "light": Color(0.8, 0.95, 1.0), "light_energy": 1.3, "panel": Color(0.85, 0.97, 1.0),
				"ambient": Color(0.7, 0.85, 0.95), "fog": Color(0.25, 0.35, 0.4), "fog_d": 0.03,
				"bg": Color(0.02, 0.03, 0.04), "open": 0.5, "wall_h": 3.5, "pillars": false,
			}
		7:
			return {
				"name": "Karanlık Otopark", "light": Color(1.0, 0.72, 0.38), "light_energy": 1.3, "panel": Color(1.0, 0.75, 0.4),
				"ambient": Color(0.8, 0.6, 0.4), "fog": Color(0.15, 0.12, 0.08), "fog_d": 0.04,
				"bg": Color(0.02, 0.015, 0.01), "open": 0.8, "wall_h": 3.2, "pillars": true,
			}
		8:
			return {
				"name": "Terk Edilmiş Hastane", "light": Color(0.85, 1.0, 0.88), "light_energy": 1.2, "panel": Color(0.85, 1.0, 0.9),
				"ambient": Color(0.7, 0.9, 0.75), "fog": Color(0.18, 0.24, 0.2), "fog_d": 0.04,
				"bg": Color(0.01, 0.02, 0.015), "open": 0.35, "wall_h": 3.0, "pillars": false,
			}
		9:
			return {
				"name": "Karanlık Boşluk", "light": Color(0.8, 0.82, 0.9), "light_energy": 0.9, "panel": Color(0.75, 0.78, 0.9),
				"ambient": Color(0.5, 0.5, 0.6), "fog": Color(0.02, 0.02, 0.03), "fog_d": 0.055,
				"bg": Color(0.0, 0.0, 0.0), "open": 0.3, "wall_h": 3.4, "pillars": false,
			}
		10:
			return {
				"name": "Sonsuz Koridor", "light": Color(1.0, 0.95, 0.8), "light_energy": 1.3, "panel": Color(1.0, 0.97, 0.85),
				"ambient": Color(0.95, 0.88, 0.6), "fog": Color(0.45, 0.4, 0.25), "fog_d": 0.02,
				"bg": Color(0.05, 0.045, 0.025), "open": 0.0, "wall_h": 3.0, "pillars": false,
				"corridor": true,
			}
		_:
			return {
				"name": "Sarı Odalar", "light": Color(1.0, 0.93, 0.72), "light_energy": 1.15, "panel": Color(1.0, 0.96, 0.82),
				"ambient": Color(0.95, 0.86, 0.55), "fog": Color(0.5, 0.45, 0.27), "fog_d": 0.03,
				"bg": Color(0.06, 0.055, 0.03), "open": 0.38, "wall_h": 3.0, "pillars": false,
			}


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
		if used.has(cell) or cell == guvenli or gecersiz.has(cell) or _wall_side(cell) == Vector2i.ZERO:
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
	fuse_box = box
	dolu[best] = true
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
		_exit_sign.text = "ÇIKIŞ" if on else "KİLİTLİ"
		_exit_sign.modulate = Color(0.25, 1.0, 0.35) if on else Color(1.0, 0.2, 0.15)
	if _exit_light != null:
		_exit_light.light_color = Color(0.3, 1.0, 0.4) if on else Color(1.0, 0.2, 0.1)


# ---------------------------------------------------------------- doğma noktaları

func is_edge(c: Vector2i) -> bool:
	return c.x % grid == 0 or c.y == 0 or c.x % grid == grid - 1 or c.y == grid - 1


func fx_random_edge_cell() -> Vector2i:
	var side := fx_rng.randi_range(0, 3)
	var v := fx_rng.randi_range(0, grid - 1)
	var kk := fx_rng.randi_range(0, kat - 1) * grid
	if side == 0:
		return Vector2i(kk, v)
	elif side == 1:
		return Vector2i(kk + grid - 1, v)
	elif side == 2:
		return Vector2i(kk + v, 0)
	return Vector2i(kk + v, grid - 1)


## Oyunculara yol olarak uzak bir doğma hücresi; çoğu zaman haritanın kenarlarından.
func spawn_cell(targets: Array, min_steps: int) -> Vector2i:
	var dists: Array = []
	for t in targets:
		dists.append(bfs_dist(world_to_cell(t)))
	var edge_c: Array[Vector2i] = []
	var any_c: Array[Vector2i] = []
	for x in genislik():
		for y in grid:
			var c := Vector2i(x, y)
			if gecersiz.has(c) or c == guvenli:
				continue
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

# ---------------------------------------------------------------- saklanma yerleri (masa altı)

## Çok nadir, güzel masalar: hücrelerin köşelerine konur (canavarın yolu
## hücre ortalarından geçtiği için masanın altına hiç girmez).
func _place_hides() -> void:
	var count := maxi(2, grid * genislik() / 110)
	var wood := _ahsap(Color(0.5, 0.34, 0.2), 0.45)
	var dark_wood := _ahsap(Color(0.32, 0.21, 0.12), 0.6)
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
		dolu[c] = true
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
		if absf(p.y - c.y) < 1.8 and absf(p.x - c.x) < float(h[1]) + margin and absf(p.z - c.z) < float(h[2]) + margin:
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
	var count := maxi(6, grid * genislik() / (7 if theme_id == 1 or theme_id == 10 else 14))
	var exit_cell := world_to_cell(exit_pos)
	for k in count:
		var c := random_cell()
		if c == exit_cell or dolu.has(c):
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
		dolu[c] = true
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
	lbl.font = Yazi.el()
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
	head.font = Yazi.baslik(4)
	head.font_size = 96
	head.pixel_size = 0.0019
	head.modulate = Color(0.75, 0.08, 0.06)
	head.outline_size = 0
	head.position = Vector3(0, 0.34, 0.012)
	poster.add_child(head)
	var body := Label3D.new()
	body.text = "ELİF Y. (17)\nBu okulda kayboldu.\nGörenlerin aramasını\nrica ederiz."
	poster_yazi = body
	body.font = Yazi.govde(500)
	body.font_size = 48
	body.line_spacing = 2.0
	body.pixel_size = 0.00088
	body.modulate = Color(0.1, 0.1, 0.1)
	body.outline_size = 0
	body.position = Vector3(0, -0.235, 0.012)
	poster.add_child(body)
	_poster_note = Label3D.new()
	_poster_note.text = "Kapıyı tutuyorum.\n— E."
	_poster_note.font = Yazi.el()
	_poster_note.font_size = 64
	_poster_note.pixel_size = 0.0014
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
		if c == exit_cell or c == start_cell or c == guvenli or gecersiz.has(c):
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
	elif_node = FX.load_model("res://yok", "elif", 1.66)
	if elif_node == null:
		return
	elif_node.position = Vector3(0.24, 0, 0.42)
	elif_node.rotation.y = PI            # odaya (kapının +Z'sine) bakar
	exit_door.add_child(elif_node)
	_elif_anim = FX.find_anim_player(elif_node)
	if _elif_anim != null:
		for a in ["salla", "idle"]:
			FX.pick_anim(_elif_anim, [a])
		_elif_anim.play("idle")
	var l := OmniLight3D.new()           # yüzü seçilsin diye zayıf dolgu
	l.light_color = Color(1.0, 0.93, 0.8)
	l.light_energy = 0.5
	l.omni_range = 2.6
	l.position = Vector3(0.1, 1.9, 1.7)
	exit_door.add_child(l)


func elif_wave() -> void:
	if _elif_anim == null:
		return
	_elif_anim.play("salla", 0.4)
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		if _elif_anim != null and is_instance_valid(_elif_anim):
			_elif_anim.play("idle", 0.5))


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
	sign_l.font_size = 44
	sign_l.font = Yazi.baslik()
	sign_l.outline_size = 0
	sign_l.shaded = true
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
