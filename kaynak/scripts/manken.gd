extends Node3D
## Vitrin mankeni: bakıldığı sürece kıpırdamaz. Bakmadığında yaklaşır. Dokunursa akıl sağlığını sarsar.

var world
var game
var _path: Array = []
var _t := 0.0
var _kol: Array = []
var _bas: Node3D
var bekle := 0.0


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.7, 0.64)
	m.roughness = 0.28
	m.albedo_texture = load("res://dokular/detay.webp")
	m.uv1_triplanar = true
	var ek := StandardMaterial3D.new()
	ek.albedo_color = Color(0.12, 0.1, 0.09)
	for q in [[0.13, 0.5, Vector3(0, 1.28, 0), Vector3(1.25, 1, 0.75)], [0.12, 0.3, Vector3(0, 0.98, 0), Vector3(1.2, 1, 0.85)], [0.045, 0.16, Vector3(0, 1.56, 0), Vector3.ONE]]:
		_k(self, q[0], q[1], q[2], m).scale = q[3]
	for s in [-1.0, 1.0]:
		_k(self, 0.068, 0.5, Vector3(0.1 * s, 0.7, 0), m)
		_k(self, 0.05, 0.48, Vector3(0.1 * s, 0.26, 0), m)
		_s(self, 0.055, Vector3(0.1 * s, 0.47, 0), ek)
		var o := Node3D.new()
		o.position = Vector3(0.2 * s, 1.45, 0)
		add_child(o)
		_s(o, 0.06, Vector3.ZERO, ek)
		_k(o, 0.042, 0.32, Vector3(0, -0.17, 0), m)
		_s(o, 0.042, Vector3(0, -0.33, 0), ek)
		_k(o, 0.034, 0.3, Vector3(0, -0.47, 0), m)
		_s(o, 0.045, Vector3(0, -0.65, 0), m)
		_kol.append(o)
	_bas = Node3D.new()
	_bas.position = Vector3(0, 1.7, 0)
	add_child(_bas)
	_s(_bas, 0.1, Vector3(0, 0.03, 0), m).scale = Vector3(0.92, 1.28, 1.02)
	_poz()


func _k(p: Node3D, r: float, h: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.02)
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	p.add_child(mi)
	return mi


func _s(p: Node3D, r: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := SphereMesh.new()
	c.radius = r
	c.height = r * 2.0
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	p.add_child(mi)
	return mi


func _poz() -> void:
	for o in _kol:
		o.rotation = Vector3(randf_range(0.0, 1.7), 0, randf_range(-0.4, 0.4))
	_bas.rotation = Vector3(randf_range(-0.2, 0.3), randf_range(-0.6, 0.6), randf_range(-0.35, 0.35))


func _process(delta: float) -> void:
	if game == null or game.state != "play" or game.player == null or game.in_class or game.cine_active:
		return
	bekle = maxf(bekle - delta, 0.0)
	var p = game.player
	var d: float = world.mesafe(global_position, p.global_position)
	if d > 26.0 or bekle > 0.0 or p.hidden or p.ghost:
		return
	var cam: Camera3D = p.cam
	var goruyor: bool = cam.is_position_in_frustum(global_position + Vector3(0, 1.1, 0)) and (d < 3.0 or game._has_los(cam.global_position, global_position + Vector3(0, 1.4, 0)))
	if goruyor:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_path = world.bfs_path(world.world_to_cell(global_position), world.world_to_cell(p.global_position))
		_poz()
	var h: Vector3 = p.global_position if _path.is_empty() else world.cell_center(_path[0])
	var mv := Vector3(h.x - global_position.x, 0, h.z - global_position.z)
	if mv.length() > 0.9 or not _path.is_empty():
		if mv.length() < 0.3 and not _path.is_empty():
			_path.pop_front()
		global_position += mv.normalized() * minf(2.6 * delta, mv.length())
		global_position.y = world.zemin_y(global_position)
	var yon: Vector3 = p.global_position - global_position
	rotation.y = atan2(-yon.x, -yon.z) + PI
	if d < 1.35:
		bekle = 14.0
		game.oy.manken_dokundu(self)
