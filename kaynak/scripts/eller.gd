extends Node3D
## Birinci şahıs elleri (blender/eller.py). Kameranın altında durur.
## Koşarken sallanır, fener tutar, eşya alırken uzanır, hareketleri (emote) yapar.

const FX := preload("res://scripts/fx.gd")

static var _mesh := {}

var oyuncu
var _sag: MeshInstance3D
var _sol: MeshInstance3D
var _fener: Node3D
var _faz := 0.0
var _kos := 0.0
var _uzan := 0.0
var _em := ""
var _em_t := 0.0
var _y := 0.0


static func _yukle() -> void:
	if not _mesh.is_empty():
		return
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes("res://modeller/eller.bin"), "", st) != OK:
		return
	var s := doc.generate_scene(st)
	for n in s.find_children("*", "MeshInstance3D", true, false):
		_mesh[str(n.name)] = (n as MeshInstance3D).mesh
	s.queue_free()


func _ready() -> void:
	_yukle()
	_sag = _el(false)
	_sol = _el(true)
	_fener = Node3D.new()
	_sag.add_child(_fener)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.06, 0.065)
	m.metallic = 0.7
	m.roughness = 0.35
	for d in [[0.017, 0.15, -0.06], [0.024, 0.05, -0.155]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0]
		c.height = d[1]
		c.radial_segments = 20
		mi.mesh = c
		mi.material_override = m
		mi.rotation.x = PI * 0.5
		mi.position = Vector3(0, 0, d[2])
		_fener.add_child(mi)
	_fener.position = Vector3(0.004, -0.031, -0.02)
	for c in _fener.get_children():
		(c as MeshInstance3D).layers = 2
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _el(ayna: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(-1, 1, 1) if ayna else Vector3.ONE
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func uzan() -> void:
	_uzan = 1.0


func hareket(ad: String) -> void:
	_em = ad
	_em_t = 0.0


func _yer(mi: MeshInstance3D, poz: String, p: Vector3, r: Vector3) -> void:
	if _mesh.has(poz) and mi.mesh != _mesh[poz]:
		mi.mesh = _mesh[poz]
	var ayna := mi == _sol
	mi.position = Vector3(-p.x, p.y, p.z) if ayna else p
	mi.basis = Basis.from_euler(Vector3(r.x, -r.y if ayna else r.y, -r.z if ayna else r.z)) * Basis.from_scale(Vector3(-1, 1, 1) if ayna else Vector3.ONE)


func _process(delta: float) -> void:
	if oyuncu == null:
		return
	visible = not oyuncu.frozen and not oyuncu.ghost and oyuncu.enabled or _em != ""
	var hiz := Vector2(oyuncu.velocity.x, oyuncu.velocity.z).length()
	var kosuyor: bool = oyuncu._sprinting
	_kos = move_toward(_kos, 1.0 if kosuyor else 0.0, delta * 4.5)
	_faz += delta * (hiz * 1.75 if hiz > 0.4 else 0.0)
	_uzan = move_toward(_uzan, 0.0, delta * 2.4)
	_y = lerpf(_y, clampf(-oyuncu.velocity.y * 0.02, -0.06, 0.06), delta * 8.0)
	var s := sin(_faz)
	var yur := clampf(hiz / 3.4, 0.0, 1.0) * (1.0 - _kos)
	var nefes := sin(Time.get_ticks_msec() * 0.0016) * 0.004
	var fener: bool = oyuncu.flash_on and oyuncu.battery > 0.0
	# --- sağ el: feneri tutar; koşarken gövde hizasında pompalar
	var a := Vector3(0.21, -0.25 + nefes + absf(s) * 0.008 * yur + _y, -0.36 + s * 0.012 * yur)
	var ar := Vector3(0.10, 0.08, -0.12)
	var kr := Vector3(0.24, -0.23 + s * 0.055 + _y, -0.36 - s * 0.13)
	var krr := Vector3(0.62 + s * 0.38, 0.28, 0.95)
	_yer(_sag, "tut" if fener else ("kos" if _kos > 0.4 else "rahat"), a.lerp(kr, _kos * (0.55 if fener else 1.0)) - Vector3(0, 0.0 if fener or _kos > 0.02 else 0.16, 0), ar.lerp(krr, _kos * (0.3 if fener else 1.0)))
	_fener.visible = fener
	# --- sol el: yalnızca koşarken / uzanırken / hareket yaparken görünür
	var g := maxf(_kos, 0.0)
	var b := Vector3(0.24, -0.62 + _y, -0.3).lerp(Vector3(0.24, -0.23 - s * 0.055 + _y, -0.36 + s * 0.13), g)
	_yer(_sol, "kos", b, Vector3(0.62 - s * 0.38, 0.28, 0.95))
	if _uzan > 0.0:
		var u := sin(_uzan * PI)
		_yer(_sol, "rahat", Vector3(0.2 - 0.12 * u, -0.42 + 0.24 * u, -0.28 - 0.26 * u), Vector3(0.25, 0.12, 0.2))
	if _em != "":
		_emote(delta)


func _emote(delta: float) -> void:
	_em_t += delta
	var t := _em_t
	var g := minf(t * 5.0, 1.0) * minf(maxf(2.4 - t, 0.0) * 5.0, 1.0)
	var d := Vector3(0, -0.5 * (1.0 - g), 0)
	var w := sin(t * 10.0)
	match _em:
		"salla":
			_yer(_sag, "acik", Vector3(0.2 + 0.03 * w, -0.1, -0.48) + d, Vector3(1.35, 0.0, -0.32 * w))
		"onay":
			_yer(_sag, "basparmak", Vector3(0.14, -0.13 + 0.01 * w, -0.46) + d, Vector3(0.35, 0.55, -1.25))
		"isaret":
			_yer(_sag, "isaret", Vector3(0.12, -0.14, -0.44 - 0.02 * w) + d, Vector3(0.12, 0.1, 0.1))
		"zafer":
			_yer(_sag, "zafer", Vector3(0.16, -0.12, -0.46) + d, Vector3(1.35, 0.0, 0.1 * w))
		"alkis":
			var k := 0.06 + 0.05 * absf(sin(t * 9.0))
			_yer(_sag, "acik", Vector3(k, -0.16, -0.44) + d, Vector3(0.9, 0.25, 1.35))
			_yer(_sol, "acik", Vector3(k, -0.16, -0.44) + d, Vector3(0.9, 0.25, 1.35))
		"sus":
			_yer(_sag, "isaret", Vector3(0.0, -0.21, -0.3) + d, Vector3(1.45, 0.0, 0.0))
		"yuzkapat":
			_yer(_sag, "acik", Vector3(0.075, -0.13, -0.24) + d, Vector3(1.5, 0.1, 0.12))
			_yer(_sol, "acik", Vector3(0.075, -0.13, -0.24) + d, Vector3(1.5, 0.1, 0.12))
		"dans":
			_yer(_sag, "kos", Vector3(0.24, -0.12 + 0.08 * w, -0.45) + d, Vector3(1.1, 0.2, 0.3 * w))
			_yer(_sol, "kos", Vector3(0.24, -0.12 - 0.08 * w, -0.45) + d, Vector3(1.1, 0.2, -0.3 * w))
	_fener.visible = false
	if t > 2.4:
		_em = ""
