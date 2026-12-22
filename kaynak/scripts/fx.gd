extends RefCounted
## Görsel efekt yardımcıları (işeme akıntısı, su birikintisi).


static func make_pee_stream() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 0.65
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3(0, 0.35, -1)
	p.spread = 2.5
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 3.3
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var m := SphereMesh.new()
	m.radius = 0.022
	m.height = 0.05
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.15, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.75, 0.1)
	mat.emission_energy_multiplier = 0.6
	mat.roughness = 0.1
	m.material = mat
	p.mesh = m
	p.position = Vector3(0, 0.95, -0.25)
	return p


## Yumuşak kenarlı duman parçası (buhar, gaz bulutu)
static var _duman_doku: GradientTexture2D

static func duman_mesh(renk: Color) -> QuadMesh:
	if _duman_doku == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		_duman_doku = GradientTexture2D.new()
		_duman_doku.gradient = g
		_duman_doku.fill = GradientTexture2D.FILL_RADIAL
		_duman_doku.fill_from = Vector2(0.5, 0.5)
		_duman_doku.fill_to = Vector2(0.5, 0.0)
		_duman_doku.width = 128
		_duman_doku.height = 128
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.albedo_texture = _duman_doku
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	q.material = m
	return q


static func make_puddle() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.01
	cm.radial_segments = 20
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.85, 0.2, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	mi.material_override = mat
	mi.scale = Vector3(0.05, 1.0, 0.05)
	return mi


# ---------------------------------------------------------------- kullanıcı 3D modelleri (.glb / .gltf)

## modeller/<ad>.glb dosyasını yükler, boyunu target_h metreye ölçekler,
## ayaklarını yere oturtur ve yüzünü -Z'ye (ileri) çevirir. Yoksa null.
static func load_model(dir: String, base: String, target_h: float) -> Node3D:
	var path := ""
	for ext in ["glb", "gltf"]:
		var p := dir.path_join(base + "." + ext)
		if FileAccess.file_exists(p):
			path = p
			break
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := OK
	if path != "":
		err = doc.append_from_file(path, state)
	else:
		# klasörde yoksa oyunun içindeki kopya (telefonda hep bu kullanılır)
		path = "res://modeller/%s.bin" % base
		var veri := FileAccess.get_file_as_bytes(path)
		if veri.is_empty():
			return null
		err = doc.append_from_buffer(veri, "", state)
	if err != OK:
		push_warning("Model yüklenemedi: " + path)
		return null
	var scene := doc.generate_scene(state)
	var model := scene as Node3D
	if model == null:
		return null
	_strip_extras(model)
	var boxes: Array = []
	_collect_aabb(model, Transform3D.IDENTITY, boxes)
	var root := Node3D.new()
	root.add_child(model)
	if boxes.is_empty():
		return root
	var total: AABB = boxes[0]
	for b in boxes:
		total = total.merge(b)
	var h := maxf(total.size.y, 0.01)
	var sc := target_h / h
	model.scale = model.scale * sc
	var c := total.get_center()
	model.position = Vector3(-c.x * sc, -total.position.y * sc, -c.z * sc)
	root.rotation.y = PI   # glTF ileri yönü +Z, oyunda -Z
	var wrap := Node3D.new()
	wrap.add_child(root)
	return wrap


static func _collect_aabb(n: Node, xf: Transform3D, out: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			out.append(t * mi.mesh.get_aabb())
	for ch in n.get_children():
		_collect_aabb(ch, t, out)


static func find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for ch in n.get_children():
		var r := find_anim_player(ch)
		if r != null:
			return r
	return null


## Adında anahtar kelimelerden biri geçen ilk animasyonu döndürür (döngüye alır).
static func pick_anim(ap: AnimationPlayer, keys: Array) -> String:
	var names := ap.get_animation_list()
	for k in keys:
		for nm in names:
			if str(nm).to_lower().contains(str(k)):
				var a := ap.get_animation(nm)
				if a != null:
					a.loop_mode = Animation.LOOP_LINEAR
				return str(nm)
	return ""



## Modelle gelen kamera ve ışıkları sil (Sketchfab dosyalarında olur).
static func _strip_extras(n: Node) -> void:
	for ch in n.get_children():
		if ch is Camera3D or ch is Light3D:
			n.remove_child(ch)
			ch.free()
		else:
			_strip_extras(ch)


static func find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for ch in n.get_children():
		var r := find_skeleton(ch)
		if r != null:
			return r
	return null


## İnsan iskeleti (Mixamo adlandırması) için yürüme animasyonu bilgisi.
static func setup_humanoid(model: Node) -> Dictionary:
	var sk := find_skeleton(model)
	if sk == null:
		return {}
	var info := {"sk": sk}
	var want := {"lul": "LeftUpLeg", "rul": "RightUpLeg", "la": "LeftArm", "ra": "RightArm",
		"lfa": "LeftForeArm", "rfa": "RightForeArm", "ll": "LeftLeg", "rl": "RightLeg", "sp": "Spine1"}
	for key in want:
		var part: String = want[key]
		for b in sk.get_bone_count():
			var bn := sk.get_bone_name(b)
			# "LeftArm_25" gibi; "LeftArmRoll" değil
			if bn == part or bn.begins_with(part + "_"):
				info[key] = b
				info[key + "_rest"] = sk.get_bone_rest(b).basis.get_rotation_quaternion()
				break
	return info


## phase: yürüme fazı, amt: 0..1 hız, crouch: eğilme
static func animate_humanoid(info: Dictionary, phase: float, amt: float, crouch: bool) -> void:
	if info.is_empty():
		return
	var sk: Skeleton3D = info["sk"]
	var sw := sin(phase)
	var leg := 0.55 * amt
	var arm := 0.5 * amt
	var bend := 0.5 if crouch else 0.0
	_rot(sk, info, "lul", Vector3.RIGHT, sw * leg + bend)
	_rot(sk, info, "rul", Vector3.RIGHT, -sw * leg + bend)
	_rot(sk, info, "ll", Vector3.RIGHT, -absf(minf(sw, 0.0)) * leg * 1.2 - bend * 1.6)
	_rot(sk, info, "rl", Vector3.RIGHT, -absf(maxf(sw, 0.0)) * leg * 1.2 - bend * 1.6)
	# kollar T pozundan aşağı + yürürken sallanma
	if info.has("la"):
		var q: Quaternion = info["la_rest"] * Quaternion(Vector3.RIGHT, deg_to_rad(72.0)) * Quaternion(Vector3.UP, -sw * arm)
		sk.set_bone_pose_rotation(info["la"], q)
	if info.has("ra"):
		var q2: Quaternion = info["ra_rest"] * Quaternion(Vector3.RIGHT, deg_to_rad(72.0)) * Quaternion(Vector3.UP, -sw * arm)
		sk.set_bone_pose_rotation(info["ra"], q2)
	_rot(sk, info, "lfa", Vector3.RIGHT, 0.0)
	_rot(sk, info, "sp", Vector3.RIGHT, 0.25 if crouch else 0.04 * amt)


static func _rot(sk: Skeleton3D, info: Dictionary, key: String, axis: Vector3, ang: float) -> void:
	if not info.has(key):
		return
	var rest: Quaternion = info[key + "_rest"]
	sk.set_bone_pose_rotation(info[key], rest * Quaternion(axis, ang))
