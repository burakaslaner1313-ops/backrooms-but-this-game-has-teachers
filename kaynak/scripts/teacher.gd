extends RefCounted
## Öğretmen canavarlar: insan formunda 3D gövde + her birine özgü, özgün (uydurma) yüz.
## 0 Kimya, 1 Biyoloji, 2 PTU, 3 Beden, 4 İngilizce
## Model yüzü -Z yönüne bakar (Godot'nun "ileri" yönü).

const LESSON_OF := ["kimya", "biyoloji", "ptu", "beden", "ingilizce"]
const NAMES := ["Kimya Öğretmeni", "Biyoloji Öğretmeni", "PTU Öğretmeni", "Beden Öğretmeni", "İngilizce Öğretmeni"]
const COUNT := 5


static func kind_of_lesson(lesson: String) -> int:
	return maxi(LESSON_OF.find(lesson), 0)


static func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0 + 0.01)
	c.radial_segments = 12
	c.rings = 4
	return c


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s


static func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 14
	return c


## Gövdeyi kurar. Dönen sözlük: root, head, arms (2 eklem), legs (2 eklem)
static func build(kind: int) -> Dictionary:
	kind = posmod(kind, COUNT)
	var skin := _mat(Color(0.78, 0.6, 0.5), 0.7)
	var cloth := _mat(Color(0.2, 0.2, 0.22))
	var pants := _mat(Color(0.12, 0.12, 0.14))
	var shoe := _mat(Color(0.05, 0.05, 0.05), 0.4)
	var hair := _mat(Color(0.08, 0.06, 0.05), 0.9)
	var scale_all := 1.0
	var arm_len := 0.68
	match kind:
		0:
			cloth = _mat(Color(0.88, 0.88, 0.84), 0.9)     # laboratuvar önlüğü
			skin = _mat(Color(0.62, 0.42, 0.36), 0.8)
		1:
			cloth = _mat(Color(0.22, 0.32, 0.22), 0.9)     # yeşil hırka
			skin = _mat(Color(0.62, 0.66, 0.55), 0.8)      # solgun, yeşilimsi
		2:
			cloth = _mat(Color(0.06, 0.06, 0.07), 0.6)     # siyah takım
			skin = _mat(Color(0.55, 0.55, 0.56), 0.5)      # gri, pürüzsüz
			scale_all = 1.25
			arm_len = 1.0
		3:
			cloth = _mat(Color(0.65, 0.1, 0.1), 0.7)       # kırmızı eşofman
			pants = _mat(Color(0.6, 0.09, 0.09), 0.7)
			skin = _mat(Color(0.8, 0.55, 0.45), 0.7)
		4:
			cloth = _mat(Color(0.1, 0.13, 0.3), 0.7)       # lacivert ceket
			skin = _mat(Color(0.8, 0.68, 0.6), 0.6)

	var root := Node3D.new()
	var body := Node3D.new()
	body.scale = Vector3.ONE * scale_all
	root.add_child(body)

	# bacaklar
	var legs: Array = []
	for sx in [-0.11, 0.11]:
		var hip := Node3D.new()
		hip.position = Vector3(sx, 0.95, 0)
		body.add_child(hip)
		_mesh(hip, _cap(0.075, 0.95), pants, Vector3(0, -0.46, 0))
		_mesh(hip, _boxm(Vector3(0.12, 0.08, 0.27)), shoe, Vector3(0, -0.91, -0.05))
		legs.append(hip)
	# gövde
	_mesh(body, _cap(0.2, 0.68), cloth, Vector3(0, 1.28, 0), Vector3(1.15, 1.0, 0.72))
	_mesh(body, _cyl(0.17, 0.2, 0.22), pants, Vector3(0, 0.98, 0), Vector3(1.1, 1.0, 0.75))
	if kind == 0:
		# önlüğün etekleri
		_mesh(body, _boxm(Vector3(0.46, 0.5, 0.3)), cloth, Vector3(0, 0.78, 0.0))
		_mesh(body, _boxm(Vector3(0.03, 0.1, 0.025)), _glow(Color(0.2, 0.9, 0.3), 1.5), Vector3(0.13, 1.38, -0.15))
	if kind == 3:
		for sx2 in [-0.235, 0.235]:
			_mesh(body, _boxm(Vector3(0.03, 0.62, 0.2)), _mat(Color(0.95, 0.95, 0.95)), Vector3(sx2, 1.3, 0))
	if kind == 4:
		_mesh(body, _boxm(Vector3(0.06, 0.4, 0.02)), _mat(Color(0.55, 0.05, 0.08)), Vector3(0, 1.36, -0.15))
		_mesh(body, _boxm(Vector3(0.16, 0.3, 0.02)), _mat(Color(0.9, 0.9, 0.9)), Vector3(0, 1.45, -0.143))
	# kollar
	var arms: Array = []
	for sx3 in [-0.29, 0.29]:
		var sh := Node3D.new()
		sh.position = Vector3(sx3, 1.55, 0)
		body.add_child(sh)
		_mesh(sh, _cap(0.058, arm_len), cloth, Vector3(0, -arm_len * 0.48, 0))
		_mesh(sh, _sph(0.065), skin, Vector3(0, -arm_len - 0.02, 0), Vector3(0.9, 1.3, 0.7))
		if kind == 2:
			# uzun parmaklar
			for f in 4:
				_mesh(sh, _cap(0.012, 0.2), skin, Vector3(-0.03 + f * 0.02, -arm_len - 0.14, 0))
		arms.append(sh)
	# boyun + kafa
	_mesh(body, _cyl(0.055, 0.065, 0.16), skin, Vector3(0, 1.7, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 1.76, 0)
	body.add_child(head)
	_build_face(kind, head, skin, hair)
	return {"root": root, "head": head, "arms": arms, "legs": legs}


## Her öğretmenin kendine özgü yüzü (tamamen uydurma tasarımlar)
static func _build_face(kind: int, head: Node3D, skin: Material, hair: Material) -> void:
	var dark := _mat(Color(0.02, 0.02, 0.02), 1.0)
	var white := _mat(Color(0.92, 0.9, 0.85), 0.4)
	match kind:
		0:
			# KİMYA: gaz maskesi, yanık izleri, yeşil parlayan camlar
			_mesh(head, _sph(0.13), skin, Vector3(0, 0.15, 0), Vector3(1.0, 1.12, 1.05))
			_mesh(head, _sph(0.135), _mat(Color(0.12, 0.13, 0.12), 0.5), Vector3(0, 0.12, -0.02), Vector3(1.0, 0.95, 1.0))
			_mesh(head, _cyl(0.05, 0.065, 0.12), _mat(Color(0.18, 0.18, 0.17), 0.4), Vector3(0, 0.05, -0.15), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			_mesh(head, _cyl(0.068, 0.068, 0.03), _mat(Color(0.3, 0.3, 0.28), 0.3), Vector3(0, 0.05, -0.215), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			for ex in [-0.052, 0.052]:
				_mesh(head, _cyl(0.04, 0.04, 0.02), _glow(Color(0.35, 1.0, 0.35), 3.0), Vector3(ex, 0.17, -0.128), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			_mesh(head, _boxm(Vector3(0.3, 0.025, 0.02)), dark, Vector3(0, 0.2, 0.12))
			_mesh(head, _sph(0.05), _mat(Color(0.35, 0.08, 0.05), 1.0), Vector3(0.08, 0.27, -0.06), Vector3(1.0, 0.6, 0.6))
		1:
			# BİYOLOJİ: dikişli yüz, uyumsuz gözler, dikilmiş ağız
			_mesh(head, _sph(0.13), skin, Vector3(0, 0.15, 0), Vector3(1.0, 1.15, 1.05))
			_mesh(head, _sph(0.045), white, Vector3(-0.05, 0.18, -0.115))
			_mesh(head, _sph(0.016), _glow(Color(0.9, 0.05, 0.05), 2.0), Vector3(-0.05, 0.18, -0.158))
			_mesh(head, _sph(0.018), dark, Vector3(0.055, 0.17, -0.125))
			_mesh(head, _boxm(Vector3(0.006, 0.26, 0.01)), dark, Vector3(0.02, 0.16, -0.134), Vector3.ONE, Vector3(0, 0, 0.2))
			for k in 6:
				_mesh(head, _boxm(Vector3(0.035, 0.005, 0.01)), dark, Vector3(0.02 + (k - 2.5) * 0.008, 0.05 + k * 0.042, -0.135))
			_mesh(head, _boxm(Vector3(0.11, 0.006, 0.01)), dark, Vector3(0, 0.06, -0.13))
			for k2 in 5:
				_mesh(head, _boxm(Vector3(0.005, 0.03, 0.01)), dark, Vector3(-0.044 + k2 * 0.022, 0.06, -0.131))
			_mesh(head, _sph(0.14), hair, Vector3(0, 0.22, 0.03), Vector3(1.0, 0.6, 1.0))
		2:
			# PTU: yüzsüz, sadece kocaman bir sırıtış
			_mesh(head, _sph(0.14), skin, Vector3(0, 0.17, 0), Vector3(0.95, 1.3, 1.0))
			_mesh(head, _boxm(Vector3(0.2, 0.05, 0.02)), dark, Vector3(0, 0.08, -0.125))
			for k in 11:
				var x := -0.09 + k * 0.018
				var y := 0.08 + absf(x) * 0.5
				_mesh(head, _boxm(Vector3(0.013, 0.022, 0.012)), _glow(Color(0.95, 0.93, 0.85), 0.6), Vector3(x, y, -0.132))
				_mesh(head, _boxm(Vector3(0.013, 0.02, 0.012)), _glow(Color(0.95, 0.93, 0.85), 0.6), Vector3(x, y - 0.035, -0.13))
		3:
			# BEDEN: gerilmiş uzun yüz, pörtlek gözler, ağızda düdük
			_mesh(head, _sph(0.12), skin, Vector3(0, 0.2, 0), Vector3(0.9, 1.6, 1.0))
			for ex in [-0.045, 0.045]:
				_mesh(head, _sph(0.035), _glow(Color(0.95, 0.95, 0.9), 0.5), Vector3(ex, 0.28, -0.1))
				_mesh(head, _sph(0.012), dark, Vector3(ex, 0.28, -0.133))
			_mesh(head, _sph(0.04), dark, Vector3(0, 0.08, -0.1), Vector3(0.8, 1.6, 0.5))
			_mesh(head, _cyl(0.012, 0.016, 0.09), _mat(Color(0.8, 0.8, 0.82), 0.2), Vector3(0, 0.08, -0.15), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			_mesh(head, _boxm(Vector3(0.006, 0.3, 0.006)), _mat(Color(0.1, 0.3, 0.8)), Vector3(0.03, -0.05, -0.12), Vector3.ONE, Vector3(0, 0, 0.3))
			_mesh(head, _sph(0.12), hair, Vector3(0, 0.36, 0.02), Vector3(0.9, 0.4, 1.0))
		_:
			# İNGİLİZCE: gözler yanlış yerlerde, dikey ağız, topuz saç
			_mesh(head, _sph(0.13), skin, Vector3(0, 0.15, 0), Vector3(1.0, 1.12, 1.05))
			var eye_spots := [Vector3(0.0, 0.27, -0.1), Vector3(-0.07, 0.07, -0.105), Vector3(0.09, 0.15, -0.09)]
			for p in eye_spots:
				var ep: Vector3 = p
				_mesh(head, _sph(0.03), white, ep)
				_mesh(head, _sph(0.012), dark, ep + Vector3(0, 0, -0.026))
			_mesh(head, _boxm(Vector3(0.018, 0.09, 0.012)), _mat(Color(0.3, 0.02, 0.04)), Vector3(0.035, 0.1, -0.13))
			_mesh(head, _cyl(0.042, 0.042, 0.006), _mat(Color(0.7, 0.6, 0.2), 0.2), Vector3(-0.045, 0.19, -0.135), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			_mesh(head, _sph(0.135), hair, Vector3(0, 0.2, 0.025), Vector3(1.02, 0.75, 1.0))
			_mesh(head, _sph(0.06), hair, Vector3(0, 0.3, 0.12))


## Sadece kafa (jumpscare için kameraya yapıştırılır)
static func build_head(kind: int) -> Node3D:
	var d := build(kind)
	var h: Node3D = d["head"]
	h.get_parent().remove_child(h)
	var r: Node3D = d["root"]
	r.free()
	h.position = Vector3.ZERO
	return h
