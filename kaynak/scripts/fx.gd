extends RefCounted
## Görsel efekt yardımcıları (işeme akıntısı, su birikintisi).


## Yumuşak kenarlı duman parçası (buhar, gaz bulutu)
static var _duman_doku: ImageTexture

static func duman_mesh(renk: Color) -> QuadMesh:
	if _duman_doku == null:
		# lif lif, kenarları düzensiz duman topağı
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.035
		n.fractal_octaves = 4
		n.domain_warp_enabled = true
		n.domain_warp_amplitude = 22.0
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var u := Vector2(x - 63.5, y - 63.5) / 63.5
				var g := n.get_noise_2d(x, y) * 0.5 + 0.5
				var a := smoothstep(1.0, 0.1, u.length() + (0.5 - g) * 1.1)
				im.set_pixel(x, y, Color(0.8 + g * 0.2, 0.8 + g * 0.2, 0.8 + g * 0.2, a * smoothstep(0.25, 0.75, g) * smoothstep(1.0, 0.75, u.length())))
		im.generate_mipmaps()
		_duman_doku = ImageTexture.create_from_image(im)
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


## Gaz: hızlı ilk püskürme, ardından yerde sürünüp dağılan bulut ve havayı büken sıcaklık dalgası
static func gaz(world: Node3D, pos: Vector3, yon: Vector3, hafif: bool) -> void:
	var kok := Node3D.new()
	world.add_child(kok)
	kok.global_position = pos
	for d in [[14, 0.7, 2.6, 24.0, 0.25, 0.75, Color(0.6, 0.58, 0.36, 0.42), 1.0], [22, 4.2, 0.75, 70.0, 0.9, 2.3, Color(0.5, 0.51, 0.3, 0.3), 0.8]]:
		var p := CPUParticles3D.new()
		p.amount = d[0] / 2 if hafif else d[0]
		p.lifetime = d[1]
		p.one_shot = true
		p.explosiveness = d[7]
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.16
		p.direction = (yon + Vector3(0, 0.12, 0)).normalized()
		p.spread = d[3]
		p.initial_velocity_min = d[2] * 0.35
		p.initial_velocity_max = d[2]
		p.damping_min = 0.9
		p.damping_max = 1.8
		p.gravity = Vector3(0, 0.05, 0)
		p.angle_max = 360.0
		p.angular_velocity_min = -28.0
		p.angular_velocity_max = 28.0
		p.scale_amount_min = d[4]
		p.scale_amount_max = d[5]
		var c := Curve.new()
		c.add_point(Vector2(0, 0.25))
		c.add_point(Vector2(0.3, 0.8))
		c.add_point(Vector2(1, 1.0))
		p.scale_amount_curve = c
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 0.9, 0.5), Color(1, 1, 0.85, 0)])
		p.color_ramp = g
		p.mesh = duman_mesh(d[6])
		kok.add_child(p)
		p.emitting = true
	if not hafif:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.6, 1.6)
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _isi_sh == null:
			_isi_sh = Shader.new()
			_isi_sh.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap;
uniform float guc = 1.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float m = smoothstep(1.0, 0.2, length(p)) * guc;
	vec2 k = vec2(sin(UV.y * 26.0 + TIME * 7.0), cos(UV.x * 21.0 - TIME * 6.0)) * 0.006 * m;
	ALBEDO = textureLod(ekran, SCREEN_UV + k, 0.0).rgb;
	ALPHA = smoothstep(0.0, 0.25, m);
}"""
		var m := ShaderMaterial.new()
		m.shader = _isi_sh
		mi.material_override = m
		kok.add_child(mi)
		mi.position = yon * 0.5
		var tw := mi.create_tween()
		tw.tween_method(func(x: float) -> void: m.set_shader_parameter("guc", x), 1.0, 0.0, 2.6)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * 1.7, 2.6)
		tw.tween_callback(mi.queue_free)
	world.get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if is_instance_valid(kok):
			kok.queue_free())


static var _isi_sh: Shader


# ---------------------------------------------------------------- kullanıcı 3D modelleri (.glb / .gltf)

## modeller/ozel_<ad>.glb dosyasını yükler, boyunu target_h metreye ölçekler,
## ayaklarını yere oturtur ve yüzünü -Z'ye (ileri) çevirir. Yoksa null.
static func load_model(dir: String, base: String, target_h: float) -> Node3D:
	var path := ""
	for ext in ["glb", "gltf"]:
		var p := dir.path_join("ozel_" + base + "." + ext)   # eski sürümden kalan modeller yenisini ezmesin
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
