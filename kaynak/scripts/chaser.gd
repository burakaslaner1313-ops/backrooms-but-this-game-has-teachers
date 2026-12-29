extends Node3D

const FX := preload("res://scripts/fx.gd")
const Teacher := preload("res://scripts/teacher.gd")
## Kovalayan. "kovalayanlar" klasöründen bir resim verilirse o resim
## (her zaman sana dönük) kovalar; resim yoksa gölge yaratık kovalar.
## Yapay zeka sadece host'ta çalışır, diğer oyunculara konumu gönderilir.

var world
var game
var tex: Texture2D
var active := false
var chasing := false
var net_pos := Vector3.ZERO
var aura := true

var _path: Array = []
var _repath_t := 0.0
var _lose_t := 0.0
var _body: Node3D
var _t := 0.0
var _last_pos := Vector3.ZERO
var _head: Node3D
var _arms: Array = []
var _legs: Array = []
var _walk := 0.0
var _heard := false
var _heard_pos := Vector3.ZERO
var investigating := false
var _avoid_t := 0.0     # saklanan oyuncudan uzaklaşma süresi
var custom_model: Node3D      # modeller/canavar.glb (varsa)
var teacher_kind := -1        # 0..4: öğretmen canavar (Kimya, Biyoloji, PTU, Beden, İngilizce)
var _anim: AnimationPlayer
var _anim_walk := ""
var _anim_idle := ""
var _base_scale := 1.0
var sasir := 0.0             # el sallayınca bir an donakalır
var _ses_t := 3.0
var _adim_t := 0.0
var _yokla := 0.0            # saklanılan yerin yakınını koklar
var _yokladi := 0.0
var _ara := 0                # izini kaybedince kalan arama noktası
var _ara_yer := Vector2i.ZERO
var _son_hiz := Vector3.ZERO
var _son_yer := Vector3.ZERO


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	if teacher_kind >= 0 and tex == null and custom_model == null:
		var d: Dictionary = Teacher.build(teacher_kind)
		var r: Node3D = d["root"]
		_body.add_child(r)
		_head = d["head"]
		_arms = d["arms"]
		_legs = d["legs"]
		_anim = FX.find_anim_player(r)
		if _anim != null:
			_anim_walk = FX.pick_anim(_anim, ["walk"])
			_anim_idle = FX.pick_anim(_anim, ["idle"])
			FX.pick_anim(_anim, ["kos"])
	elif custom_model != null:
		_build_custom()
		if world != null:
			_base_scale = clampf((float(world.wall_h) - 0.2) / 2.7, 0.75, 1.0)
	elif tex != null:
		_build_sprite()
	else:
		_build_shadow()
		if world != null:
			_base_scale = clampf((float(world.wall_h) - 0.15) / 2.9, 0.75, 1.0)
	if aura:
		var dark := OmniLight3D.new()
		dark.light_negative = true
		dark.light_energy = 0.15 if custom_model != null else 2.0   # yaratığın yüzü seçilsin
		dark.omni_range = 4.5
		dark.position.y = 1.6
		add_child(dark)
	visible = false


func _build_sprite() -> void:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.shaded = false
	spr.double_sided = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	spr.pixel_size = 2.6 / maxf(maxf(w, h), 1.0)
	spr.position.y = h * spr.pixel_size * 0.5 + 0.05
	_body.add_child(spr)


## Özgün tasarım: uzun, sıska, koyu derili, uzun kollu yaratık ("Sıska").
func _build_shadow() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.035, 0.03, 0.03)
	skin.roughness = 0.35
	skin.metallic_specular = 0.8
	skin.rim_enabled = true
	skin.rim = 0.6
	skin.rim_tint = 0.3
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.08, 0.07, 0.065)
	bone.roughness = 0.5
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color.WHITE
	glow.emission_enabled = true
	glow.emission = Color(0.85, 0.95, 1.0)
	glow.emission_energy_multiplier = 5.0

	# gövde: dar göğüs, içe çökük karın, kambur
	var chest := _part(_capsule(0.2, 0.9), skin, Vector3(0, 2.05, 0.05))
	chest.scale = Vector3(1.25, 1.0, 0.75)
	chest.rotation.x = 0.25
	_part(_capsule(0.11, 0.7), skin, Vector3(0, 1.55, 0.02))
	var hips := _part(_capsule(0.16, 0.35), skin, Vector3(0, 1.25, 0.0))
	hips.scale = Vector3(1.3, 1, 0.8)
	# kaburgalar
	for k in 4:
		var rib := _part(_box_mesh(Vector3(0.36, 0.025, 0.05)), bone, Vector3(0, 2.25 - k * 0.12, -0.13))
		rib.rotation.x = 0.25
	# boyun ve uzun kafa
	var neck := _part(_capsule(0.05, 0.35), skin, Vector3(0, 2.55, -0.08))
	neck.rotation.x = 0.5
	_head = Node3D.new()
	_head.position = Vector3(0, 2.72, -0.2)
	_body.add_child(_head)
	var skull := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.5
	skull.mesh = sm
	skull.material_override = skin
	skull.rotation.x = 1.1
	_head.add_child(skull)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.022
		es.height = 0.044
		eye.mesh = es
		eye.material_override = glow
		eye.position = Vector3(0.06 * side, 0.02, -0.17)
		_head.add_child(eye)
	var jaw := MeshInstance3D.new()
	jaw.mesh = _box_mesh(Vector3(0.12, 0.015, 0.02))
	jaw.material_override = bone
	jaw.position = Vector3(0, -0.09, -0.15)
	_head.add_child(jaw)

	# yere kadar uzanan uzun kollar (omuzdan dönen eklem)
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(0.3 * side, 2.3, 0.0)
		sh.rotation.z = 0.12 * side
		_body.add_child(sh)
		var upper := MeshInstance3D.new()
		upper.mesh = _capsule(0.045, 0.95)
		upper.material_override = skin
		upper.position.y = -0.45
		sh.add_child(upper)
		var fore := MeshInstance3D.new()
		fore.mesh = _capsule(0.035, 0.95)
		fore.material_override = skin
		fore.position.y = -1.32
		sh.add_child(fore)
		for f in 3:
			var claw := MeshInstance3D.new()
			claw.mesh = _box_mesh(Vector3(0.012, 0.28, 0.012))
			claw.material_override = bone
			claw.position = Vector3((f - 1) * 0.03, -1.9, -0.02 * f)
			claw.rotation.x = -0.25
			sh.add_child(claw)
		_arms.append(sh)

	# ince, uzun bacaklar
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.12 * side, 1.15, 0.0)
		_body.add_child(hip)
		var thigh := MeshInstance3D.new()
		thigh.mesh = _capsule(0.06, 0.65)
		thigh.material_override = skin
		thigh.position.y = -0.3
		hip.add_child(thigh)
		var shin := MeshInstance3D.new()
		shin.mesh = _capsule(0.045, 0.6)
		shin.material_override = skin
		shin.position = Vector3(0, -0.85, 0.06)
		hip.add_child(shin)
		var foot := MeshInstance3D.new()
		foot.mesh = _box_mesh(Vector3(0.09, 0.04, 0.26))
		foot.material_override = bone
		foot.position = Vector3(0, -1.13, -0.06)
		hip.add_child(foot)
		_legs.append(hip)


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0 + 0.01)
	c.radial_segments = 10
	c.rings = 4
	return c


func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_body.add_child(mi)
	return mi


func _build_custom() -> void:
	var m := custom_model.duplicate() as Node3D
	_body.add_child(m)
	m.visible = true
	_anim = FX.find_anim_player(m)
	if _anim != null:
		_anim_walk = FX.pick_anim(_anim, ["run", "walk", "chase", "move"])
		_anim_idle = FX.pick_anim(_anim, ["idle", "stand", "breath"])


func spawn_at(pos: Vector3) -> void:
	global_position = pos
	net_pos = pos
	_last_pos = pos
	active = true
	visible = true


## Sınıftaki hoca: hareketi sinif.gd yönetir, burada yalnızca canlandırma var
func elle_anim(hiz: float) -> void:
	var delta := get_process_delta_time()
	if _anim != null:
		var want := _anim_walk if hiz > 0.1 else _anim_idle
		if hiz > 3.5 and _anim.has_animation("kos"):
			want = "kos"
		if want != "" and _anim.current_animation != want:
			_anim.play(want, 0.25)
		return
	_walk += delta * clampf(hiz, 0.0, 7.0) * 2.2
	var amt := clampf(hiz / 3.0, 0.0, 1.0)
	for k in _legs.size():
		_legs[k].rotation.x = sin(_walk) * 0.55 * amt * (1.0 if k == 0 else -1.0)
	for k in _arms.size():
		_arms[k].rotation.x = sin(_walk) * 0.4 * amt * (-1.0 if k == 0 else 1.0)


func set_active_net(on: bool) -> void:
	if on and not active:
		global_position = net_pos
		_last_pos = net_pos
		visible = true
	active = on
	visible = on


func _process(delta: float) -> void:
	if game == null or game.state != "play" or not active:
		return
	_t += delta
	if game.is_host():
		if sasir > 0.0:
			sasir -= delta
		else:
			_think(delta)
		global_position.y = move_toward(global_position.y, world.zemin_y(global_position), delta * 6.0)
	else:
		if global_position.distance_to(net_pos) > 6.0:
			global_position = net_pos
		else:
			global_position = global_position.lerp(net_pos, minf(1.0, 10.0 * delta))
	# Yüz yönü (gölge yaratık için) + titreme efektleri
	var mv := global_position - _last_pos
	mv.y = 0.0
	if mv.length() > 0.001:
		rotation.y = atan2(-mv.x, -mv.z)
	_last_pos = global_position
	if randf() < 0.08:
		_body.position = Vector3(randf_range(-0.06, 0.06), 0.0, randf_range(-0.06, 0.06))
	elif randf() < 0.2:
		_body.position = Vector3.ZERO
	var pulse := 1.0
	if chasing and tex != null:
		pulse = 1.0 + sin(_t * 9.0) * 0.03
	_body.scale = Vector3.ONE * pulse * _base_scale
	# yürüme animasyonu (gölge yaratık)
	var spd := mv.length() / maxf(delta, 0.0001)
	if _anim != null:
		var want := _anim_walk if spd > 0.3 else _anim_idle
		if teacher_kind >= 0 and spd > 3.0 and _anim.has_animation("kos"):
			want = "kos"
		if want != "" and _anim.current_animation != want:
			_anim.play(want, 0.2)
		if want == _anim_walk and want != "":
			_anim.speed_scale = clampf(spd / 2.5, 0.6, 2.2)
	if game.audio != null and game.player != null:
		var ud: float = world.mesafe(global_position, game.player.global_position)
		_ses_t -= delta
		if _ses_t <= 0.0:
			_ses_t = randf_range(2.6, 5.0) if chasing else randf_range(6.0, 14.0)
			if ud < 30.0:
				var ad := ("hirilti" if randf() < 0.65 else "takirti") if teacher_kind < 0 else ("duduk" if teacher_kind == 3 else "")
				if ad != "":
					game.audio.cal3d(ad, global_position + Vector3(0, 1.8, 0), world, 2.0 if chasing else -4.0)
		_adim_t += mv.length()
		if _adim_t > 1.15:
			_adim_t = 0.0
			if ud < 24.0:
				game.audio.cal3d("adim_%s%d" % [game.audio.zemin if teacher_kind < 0 else "ahsap", randi() % 3], global_position, world, 0.0 if chasing else -7.0, 0.72 if teacher_kind < 0 else 1.0)
	_walk += delta * clampf(spd, 0.0, 6.0) * 2.2
	var amt := clampf(spd / 3.0, 0.0, 1.0)
	if custom_model != null and _anim == null:
		# animasyonsuz model: sarsak yürüyüş, öne eğilme, seğirme
		_body.rotation.z = sin(_walk) * 0.07 * amt
		_body.rotation.x = (-0.18 if chasing else -0.05) * amt
		_body.position.y = absf(sin(_walk)) * 0.08 * amt
		if randf() < 0.04:
			_body.rotation.y = randf_range(-0.25, 0.25)
		else:
			_body.rotation.y = lerpf(_body.rotation.y, 0.0, 0.2)
	for k in _legs.size():
		var sgn := 1.0 if k == 0 else -1.0
		_legs[k].rotation.x = sin(_walk) * 0.55 * amt * sgn
	for k in _arms.size():
		var sgn2 := -1.0 if k == 0 else 1.0
		_arms[k].rotation.x = sin(_walk) * 0.35 * amt * sgn2 + (0.35 if chasing else 0.0) * (1.4 if teacher_kind >= 0 and tex == null else -1.0)
	if _head != null:
		_head.rotation.z = sin(_t * 1.7) * 0.15 + (randf() - 0.5) * (0.25 if randf() < 0.05 else 0.0)
		_head.rotation.x = 0.2 if chasing else sin(_t * 0.8) * 0.1


func _can_see(target, d: float) -> bool:
	var is_hidden: bool = target.hidden
	var is_crouch: bool = target.crouching
	if is_hidden:
		# masanın altındaysan sadece burnunun dibindeyken fark eder
		return false   # masanın altındaki oyuncuyu asla göremez
	if d < (2.0 if is_crouch else 4.0):
		return true
	if d > (13.0 if game.anomali == "sis" else (15.0 if game.anomali == "kulak" else 24.0)):
		return false
	var space := get_world_3d().direct_space_state
	var eye_h := 0.6 if is_crouch else 1.5
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.6, 0), target.global_position + Vector3(0, eye_h, 0))
	if target is CollisionObject3D:
		q.exclude = [target.get_rid()]
	var hit := space.intersect_ray(q)
	return hit.is_empty()


## Yönetmen isteği: oyuncudan uzak bir köşeye git (yolda seni görürse yine kovalar)
func uzaklas(p: Vector3) -> void:
	if chasing:
		return
	_avoid_t = 16.0
	_heard = false
	_ara = 0
	_path = world.bfs_path(world.world_to_cell(global_position), world.far_cell(p, 9))


## Ses duyma: oyuncuların çıkardığı sesler host'ta buraya gelir.
func hear(pos: Vector3, radius: float) -> void:
	if not active or chasing or _avoid_t > 0.0:
		return
	if radius > 900.0 or world.mesafe(pos, global_position) <= radius:
		_heard = true
		_heard_pos = pos
		_path.clear()


func _think(delta: float) -> void:
	var targets: Array = game.alive_targets()
	# Yakında masanın altına saklanan biri varsa oradan uzaklaş
	_avoid_t = maxf(_avoid_t - delta, 0.0)
	_yokla = maxf(_yokla - delta, 0.0)
	_yokladi = maxf(_yokladi - delta, 0.0)
	for t in targets:
		if t.hidden and _avoid_t <= 0.0:
			var hp: Vector3 = t.global_position
			var hd: float = world.mesafe(hp, global_position)
			if teacher_kind < 0 and hd < 14.0 and _yokladi <= 0.0 and world.world_to_cell(hp) != world.guvenli:
				# yaratık saklandığın yerin yakınına gelip dinler, sonra gider
				_yokla = 7.0
				_yokladi = 22.0
				_path = world.bfs_path(world.world_to_cell(global_position), world.world_to_cell(hp))
			if _yokla > 0.0:
				chasing = false
				break
			if hd < 12.0:
				_avoid_t = 10.0
				_heard = false
				chasing = false
				_path = world.bfs_path(world.world_to_cell(global_position), world.far_cell(hp, 7))
				break

	var target = null
	var td := INF
	for t in targets:
		if t.hidden:
			continue   # saklanan oyuncu hedef alınmaz
		var tp: Vector3 = t.global_position
		var d: float = world.mesafe(tp, global_position)
		if d < td:
			td = d
			target = t

	if target != null and _can_see(target, td):
		if not chasing:
			_path.clear()
		chasing = true
		_lose_t = game.lose_time()
		if delta > 0.0:
			_son_hiz = _son_hiz.lerp((target.global_position - _son_yer) / delta, 0.08) if _son_yer != Vector3.ZERO else Vector3.ZERO
		_son_yer = target.global_position
	elif chasing:
		_lose_t -= delta
		if _lose_t <= 0.0 or target == null:
			chasing = false
			_path.clear()
			# izini kaybetti: son gördüğü yerin çevresini arar; derin katmanlarda kaçtığın yöne bakar
			_ara = 2 + mini(game.level / 3, 2)
			var tahmin: Vector3 = _son_yer + (_son_hiz.limit_length(6.0) * 1.6 if game.level >= 5 else Vector3.ZERO)
			tahmin.y = _son_yer.y
			_ara_yer = world.world_to_cell(tahmin)
			if world.gecersiz.has(_ara_yer):
				_ara_yer = world.world_to_cell(_son_yer)
			_son_yer = Vector3.ZERO

	if chasing:
		_heard = false
	investigating = _heard
	var speed := 1.8
	if chasing:
		speed = game.chase_speed()
	elif _heard or _avoid_t > 0.0 or _ara > 0:
		speed = 2.9

	var my_cell: Vector2i = world.world_to_cell(global_position)
	var goal_pos := Vector3.ZERO
	var direct := false

	if chasing and target != null:
		var tpos: Vector3 = target.global_position
		var t_cell: Vector2i = world.world_to_cell(tpos)
		if my_cell == t_cell:
			goal_pos = tpos
			direct = true
		else:
			_repath_t -= delta
			if _repath_t <= 0.0 or _path.is_empty():
				_repath_t = 0.35
				_path = world.bfs_path(my_cell, t_cell)
	elif _avoid_t > 0.0:
		if _path.is_empty():
			_avoid_t = 0.0
	elif _heard:
		var hc: Vector2i = world.world_to_cell(_heard_pos)
		if _path.is_empty():
			if my_cell == hc:
				_heard = false
			else:
				_path = world.bfs_path(my_cell, hc)
	elif _path.is_empty() and _yokla > 0.0:
		return   # olduğu yerde dinliyor
	elif _path.is_empty():
		var goal: Vector2i = world.fx_random_cell()
		if _ara > 0:
			_ara -= 1
			goal = world.fx_random_cell_near(_ara_yer, 2)
		elif randf() < 0.25:
			goal = world.fx_random_edge_cell()
		if _ara <= 0 and target != null and randf() < 0.35 and game.oy._dinlen_t <= 0.0:
			goal = world.fx_random_cell_near(world.world_to_cell(target.global_position), 4)
		_path = world.bfs_path(my_cell, goal)

	if not direct:
		if _path.is_empty():
			return
		goal_pos = world.cell_center(_path[0])
		if Vector2(goal_pos.x - global_position.x, goal_pos.z - global_position.z).length() < 0.25:
			_path.pop_front()

	var mv := Vector3(goal_pos.x - global_position.x, 0.0, goal_pos.z - global_position.z)
	var l := mv.length()
	if l > 0.01:
		var step := mv / l * minf(speed * delta, l)
		var np := global_position + step
		if world.blocked_for_chaser(np):
			# masanın altına/çevresine girmez: eksen boyunca kaymayı dene
			var nx := global_position + Vector3(step.x, 0, 0)
			var nz := global_position + Vector3(0, 0, step.z)
			if absf(step.x) > 0.0001 and not world.blocked_for_chaser(nx):
				global_position = nx
			elif absf(step.z) > 0.0001 and not world.blocked_for_chaser(nz):
				global_position = nz
			else:
				# hücre ortasına geri çekil
				var cc: Vector3 = world.cell_center(my_cell)
				var back := Vector3(cc.x - global_position.x, 0, cc.z - global_position.z)
				if back.length() > 0.05:
					global_position += back.normalized() * speed * delta
				_path.clear()
		else:
			global_position = np
	net_pos = global_position
