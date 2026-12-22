extends Node3D
## Ağdaki diğer oyuncular: sarı koruyucu tulumlu, gaz maskeli kaşif.
## Konum ağdan gelir; yürüme animasyonu hızdan hesaplanır.

const FX := preload("res://scripts/fx.gd")

var player_name := "Oyuncu"
var net_pos := Vector3.ZERO
var net_rot := 0.0
var peeing := false
var flash_on := true
var crouching := false
var hidden := false
var custom_model: Node3D     # modeller/karakter.glb (varsa)
var _anim: AnimationPlayer
var _anim_walk := ""
var _anim_idle := ""
var _hum: Dictionary = {}

const Cis := preload("res://scripts/cis.gd")
var _stream
var _legs: Array = []
var _arms: Array = []
var _torso: Node3D
var _walk := 0.0
var _last := Vector3.ZERO
var _flash: SpotLight3D


func _mat(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0 + 0.01)
	c.radial_segments = 12
	c.rings = 4
	return c


func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _ready() -> void:
	if custom_model != null:
		_torso = Node3D.new()
		add_child(_torso)
		var m := custom_model.duplicate() as Node3D
		m.visible = true
		_torso.add_child(m)
		_hum = FX.setup_humanoid(m)
		_anim = FX.find_anim_player(m)
		if _anim != null:
			_anim_walk = FX.pick_anim(_anim, ["walk", "run", "move"])
			_anim_idle = FX.pick_anim(_anim, ["idle", "stand"])
	else:
		_build_default()
	_finish_ready()


func _build_default() -> void:
	var suit := _mat(Color(0.93, 0.76, 0.12), 0.55)
	var rubber := _mat(Color(0.06, 0.06, 0.065), 0.8)
	var strap := _mat(Color(0.12, 0.12, 0.13), 0.7)
	var tank := _mat(Color(0.55, 0.57, 0.6), 0.35, 0.8)
	var visor := _mat(Color(0.05, 0.08, 0.1), 0.05, 0.6)
	var tape := _mat(Color(0.75, 0.75, 0.72), 0.6)

	_torso = Node3D.new()
	add_child(_torso)
	# gövde
	var chest := _add(_torso, _cap(0.24, 0.78), suit, Vector3(0, 1.2, 0))
	chest.scale = Vector3(1.15, 1.0, 0.8)
	_add(_torso, _boxm(Vector3(0.5, 0.07, 0.36)), strap, Vector3(0, 0.98, 0))      # kemer
	_add(_torso, _boxm(Vector3(0.06, 0.55, 0.38)), strap, Vector3(0.12, 1.25, 0))  # askılar
	_add(_torso, _boxm(Vector3(0.06, 0.55, 0.38)), strap, Vector3(-0.12, 1.25, 0))
	# sırt çantası + oksijen tüpü (arka = +Z)
	_add(_torso, _boxm(Vector3(0.36, 0.48, 0.2)), strap, Vector3(0, 1.22, 0.24))
	var tk := _add(_torso, _cap(0.07, 0.45), tank, Vector3(0.12, 1.3, 0.36))
	tk.rotation.z = 0.05
	# kafa: kapüşon + gaz maskesi
	_add(_torso, _cap(0.07, 0.15), suit, Vector3(0, 1.58, 0))
	var hood := _add(_torso, SphereMesh.new(), suit, Vector3(0, 1.75, 0.01))
	hood.scale = Vector3(0.21, 0.24, 0.22) * 2.0
	var mask := _add(_torso, _boxm(Vector3(0.24, 0.13, 0.06)), visor, Vector3(0, 1.79, -0.2))
	mask.rotation.x = -0.15
	_add(_torso, _boxm(Vector3(0.28, 0.02, 0.07)), rubber, Vector3(0, 1.86, -0.19))
	for side in [-1.0, 1.0]:
		var filt := _add(_torso, CylinderMesh.new(), rubber, Vector3(0.08 * side, 1.66, -0.21))
		filt.scale = Vector3(0.09, 0.05, 0.09)
		filt.rotation.x = PI * 0.5
	# kollar (omuzdan döner)
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(0.3 * side, 1.45, 0)
		_torso.add_child(sh)
		_add(sh, _cap(0.075, 0.42), suit, Vector3(0, -0.2, 0))
		_add(sh, _cap(0.068, 0.4), suit, Vector3(0, -0.55, -0.02))
		_add(sh, _boxm(Vector3(0.1, 0.06, 0.1)), tape, Vector3(0, -0.36, 0))
		_add(sh, _cap(0.065, 0.16), rubber, Vector3(0, -0.8, -0.03))  # eldiven
		_arms.append(sh)
	# bacaklar (kalçadan döner)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.12 * side, 0.92, 0)
		add_child(hip)
		_add(hip, _cap(0.095, 0.5), suit, Vector3(0, -0.24, 0))
		_add(hip, _cap(0.085, 0.46), suit, Vector3(0, -0.62, 0))
		_add(hip, _boxm(Vector3(0.12, 0.06, 0.12)), tape, Vector3(0, -0.45, 0))
		_add(hip, _boxm(Vector3(0.13, 0.12, 0.26)), rubber, Vector3(0, -0.86, -0.04))  # bot
		_legs.append(hip)


var _har := ""
var _har_t := 0.0

func hareket(ad: String) -> void:
	_har = ad
	_har_t = 2.6


func _finish_ready() -> void:
	# fener (başta)
	_flash = SpotLight3D.new()
	_flash.position = Vector3(0.1, 1.85, -0.2)
	_flash.light_color = Color(1.0, 0.95, 0.85)
	_flash.light_energy = 2.0
	_flash.spot_range = 14.0
	_flash.spot_angle = 26.0
	add_child(_flash)

	var lbl := Label3D.new()
	lbl.text = player_name
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 44
	lbl.pixel_size = 0.005
	lbl.outline_size = 8
	lbl.modulate = Color(1, 0.97, 0.85)
	lbl.position.y = 2.2
	add_child(lbl)

	_stream = Cis.new()
	add_child(_stream)


func _process(delta: float) -> void:
	if global_position.distance_to(net_pos) > 8.0:
		global_position = net_pos
	else:
		global_position = global_position.lerp(net_pos, minf(1.0, 14.0 * delta))
	rotation.y = lerp_angle(rotation.y, net_rot, minf(1.0, 14.0 * delta))
	_stream.emitting = peeing and visible
	_flash.visible = flash_on and visible

	var mv := global_position - _last
	mv.y = 0.0
	_last = global_position
	var spd := mv.length() / maxf(delta, 0.0001)
	var amt := clampf(spd / 3.5, 0.0, 1.0)
	_walk += delta * clampf(spd, 0.0, 7.0) * 2.4
	for k in _legs.size():
		var sgn := 1.0 if k == 0 else -1.0
		_legs[k].rotation.x = sin(_walk) * 0.6 * amt * sgn
	for k in _arms.size():
		var sgn2 := -1.0 if k == 0 else 1.0
		_arms[k].rotation.x = sin(_walk) * 0.45 * amt * sgn2
	_torso.position.y = absf(sin(_walk)) * 0.04 * amt
	_torso.rotation.x = -0.08 * amt
	if not _hum.is_empty():
		FX.animate_humanoid(_hum, _walk, amt, crouching)
	# eğilme: gövde alçalır
	var sy := 0.55 if crouching else 1.0
	if not _hum.is_empty():
		sy = 0.8 if crouching else 1.0
	scale.y = lerpf(scale.y, sy, minf(1.0, 10.0 * delta))
	if _anim != null:
		_har_t = maxf(_har_t - delta, 0.0)
		var want := (("kos" if spd > 4.6 and _anim.has_animation("kos") else _anim_walk) if spd > 0.3 else _anim_idle)
		if _har_t > 0.0 and spd < 0.5 and _anim.has_animation(_har if _har != "zafer" else "onay"):
			want = _har if _har != "zafer" else "onay"
		if want != "" and _anim.current_animation != want:
			_anim.play(want)
