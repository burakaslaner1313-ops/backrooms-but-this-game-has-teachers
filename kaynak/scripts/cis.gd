extends Node3D
## Gerçekçi işeme: yerçekimiyle bükülen, uca doğru incelip damlalara ayrılan akıntı,
## çarptığı yerde sıçrama, hafif buhar ve zeminde büyüyen dalgalı kenarlı ıslaklık.

const FX := preload("res://scripts/fx.gd")
const KESIT := 7
const PARCA := 26

var emitting := false
var bakis := 0.0               # yukarı/aşağı bakış açısı (radyan)
var haric: Array = []
var _guc := 0.0
var _t := 0.0
var _im := ImmediateMesh.new()
var _mi := MeshInstance3D.new()
var _damla: CPUParticles3D
var _sicra: CPUParticles3D
var _buhar: CPUParticles3D
var _gol: MeshInstance3D
var _gol_normal := Vector3.UP
static var _gol_sh: Shader


func _ready() -> void:
	_mi.mesh = _im
	_mi.top_level = true
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.76, 0.24, 0.62)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.04
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mi.material_override = m
	add_child(_mi)
	var dm := SphereMesh.new()
	dm.radius = 0.007
	dm.height = 0.02
	dm.radial_segments = 6
	dm.rings = 3
	dm.material = m
	_damla = _parcacik(26, 0.35, dm, 0.5, 0.25)
	_sicra = _parcacik(48, 0.32, dm, 1.5, 0.75)
	_sicra.spread = 62.0
	_sicra.scale_amount_min = 0.35
	_sicra.scale_amount_max = 0.95
	_buhar = _parcacik(10, 1.6, FX.duman_mesh(Color(0.95, 0.95, 0.9, 0.1)), 0.25, 0.1)
	_buhar.gravity = Vector3(0, 0.25, 0)
	_buhar.spread = 35.0
	_buhar.scale_amount_min = 0.3
	_buhar.scale_amount_max = 0.8


func _parcacik(n: int, omur: float, mesh: Mesh, hiz: float, az: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = omur
	p.emitting = false
	p.local_coords = false
	p.mesh = mesh
	p.top_level = true
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = az
	p.initial_velocity_max = hiz
	p.gravity = Vector3(0, -9.8, 0)
	add_child(p)
	return p


func _process(delta: float) -> void:
	_t += delta
	_guc = move_toward(_guc, 1.0 if emitting else 0.0, delta * (2.6 if emitting else 1.7))
	_im.clear_surfaces()
	var akiyor := _guc > 0.03
	_damla.emitting = akiyor
	_sicra.emitting = akiyor
	_buhar.emitting = akiyor
	if not akiyor:
		_gol = null
		return
	# basınç nabzı: gerçek akıntı hiçbir zaman sabit değildir
	var nabiz := 0.93 + 0.05 * sin(_t * 9.0) + 0.04 * sin(_t * 23.0 + 1.3)
	var g := global_transform
	var bas := g * Vector3(0.0, 0.92, -0.2)
	var ac := clampf(0.42 + bakis * 0.55, -0.7, 0.95)
	var ileri := -g.basis.z.normalized()
	ileri = ileri.rotated(Vector3.UP, sin(_t * 1.7) * 0.025)
	var v := (ileri * cos(ac) + Vector3.UP * sin(ac)) * 3.3 * _guc * nabiz
	var uzay := get_world_3d().direct_space_state
	var yol := PackedVector3Array([bas])
	var p := bas
	var adim := 0.032
	var vur := {}
	for i in PARCA:
		v.y -= 9.8 * adim
		var y := p + v * adim
		var q := PhysicsRayQueryParameters3D.create(p, y)
		q.exclude = Array(haric, TYPE_RID, "", null)
		vur = uzay.intersect_ray(q)
		if not vur.is_empty():
			yol.append(vur["position"])
			break
		yol.append(y)
		p = y
	_boru(yol)
	_damla.global_position = yol[mini(yol.size() - 1, int(yol.size() * 0.6))]
	_damla.direction = v.normalized()
	_damla.initial_velocity_min = v.length() * 0.9
	_damla.initial_velocity_max = v.length() * 1.05
	_sicra.emitting = not vur.is_empty()
	if vur.is_empty():
		return
	var n: Vector3 = vur["normal"]
	var yer: Vector3 = vur["position"]
	_sicra.global_position = yer + n * 0.012
	_sicra.direction = (n + v.bounce(n).normalized() * 0.5).normalized()
	_buhar.global_position = yer + n * 0.05
	_islat(yer, n, delta)


## Yol boyunca incelen, boğumlanan boru
func _boru(yol: PackedVector3Array) -> void:
	if yol.size() < 2:
		return
	_mi.global_transform = Transform3D.IDENTITY
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var once: Array = []
	for i in yol.size():
		var k := float(i) / (PARCA * 0.8)
		var ek: Vector3 = (yol[mini(i + 1, yol.size() - 1)] - yol[maxi(i - 1, 0)]).normalized()
		var yan := ek.cross(Vector3.UP).normalized()
		if yan.length() < 0.5:
			yan = Vector3.RIGHT
		var ust := yan.cross(ek)
		var bogum := 1.0 + sin(i * 2.1 - _t * 34.0) * 0.5 * clampf(k * 1.4 - 0.25, 0.0, 1.0)
		var r := lerpf(0.0085, 0.0045, clampf(k, 0.0, 1.0)) * bogum * (0.4 + 0.6 * _guc)
		var titrek := (yan * sin(_t * 41.0 + i * 1.7) + ust * cos(_t * 37.0 + i * 2.3)) * 0.006 * k * k
		var hal: Array = []
		for s in KESIT:
			var a := TAU * s / KESIT
			var yon := yan * cos(a) + ust * sin(a)
			hal.append([yol[i] + titrek + yon * r, yon])
		if i > 0:
			var al := clampf(1.15 - k * 0.5, 0.35, 1.0)
			for s in KESIT:
				var s2 := (s + 1) % KESIT
				for d in [once[s], hal[s], hal[s2], once[s], hal[s2], once[s2]]:
					_im.surface_set_normal(d[1])
					_im.surface_set_color(Color(1, 1, 1, al))
					_im.surface_add_vertex(d[0])
		once = hal
	_im.surface_end()


func _islat(yer: Vector3, n: Vector3, delta: float) -> void:
	if _gol == null or not is_instance_valid(_gol) or _gol.global_position.distance_to(yer) > 0.55 or n.dot(_gol_normal) < 0.8:
		if _gol_sh == null:
			_gol_sh = Shader.new()
			_gol_sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform float tohum = 0.0;
uniform float duvar = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1)) + tohum) * 43758.5); }
float g(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (duvar > 0.5) { p.y = p.y < 0.0 ? p.y * 1.6 : p.y * 0.75; p.x *= 1.5 + 0.6 * g(vec2(p.x * 9.0, 3.0)); }
	float a = atan(p.y, p.x);
	float kenar = 0.72 + 0.16 * g(vec2(cos(a), sin(a)) * 2.2 + 7.0) + 0.09 * g(vec2(cos(a), sin(a)) * 6.0);
	float d = kenar - length(p);
	float m = smoothstep(0.0, 0.05, d);
	float sir = smoothstep(0.0, 0.03, d) * (1.0 - smoothstep(0.03, 0.12, d));
	ALBEDO = mix(vec3(0.42, 0.30, 0.05), vec3(0.62, 0.46, 0.09), sir);
	ROUGHNESS = 0.03; SPECULAR = 0.75;
	float dl = g(p * 9.0 + TIME * 1.4) - g(p * 9.0 + vec2(0.35, 0.0) + TIME * 1.4);
	NORMAL = normalize(NORMAL + (vec3(p, 0.0) * sir * 0.6 + vec3(dl, dl, 0.0) * 0.05));
	ALPHA = m * (0.42 + sir * 0.2);
}"""
		_gol = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		_gol.mesh = q
		var m := ShaderMaterial.new()
		m.shader = _gol_sh
		m.set_shader_parameter("tohum", randf() * 10.0)
		m.set_shader_parameter("duvar", 1.0 if absf(n.y) < 0.5 else 0.0)
		_gol.material_override = m
		_gol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().get_parent().add_child(_gol)
		var ust := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		_gol.look_at_from_position(yer + n * 0.006, yer - n, ust)
		_gol.scale = Vector3.ONE * 0.05
		_gol_normal = n
		var eski := _gol
		get_tree().create_timer(75.0).timeout.connect(func() -> void:
			if is_instance_valid(eski):
				eski.queue_free())
	# alan zamanla doğru orantılı: yarıçap kareköküyle büyür
	var r := sqrt(_gol.scale.x * _gol.scale.x + delta * 0.055 * _guc)
	_gol.scale = Vector3.ONE * minf(r, 0.62)
