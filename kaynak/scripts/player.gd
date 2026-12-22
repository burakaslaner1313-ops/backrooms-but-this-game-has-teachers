extends CharacterBody3D
## Birinci sahis oyuncu: WASD, fare ile bakis, Shift ile kosma (stamina).

signal stepped(power: float)
signal farted
signal noise(radius: float)   # canavarların duyabileceği ses

const FX := preload("res://scripts/fx.gd")
const EllerScript := preload("res://scripts/eller.gd")

const WALK := 3.4
const SPRINT := 6.2
const SENS := 0.0025

var head: Node3D
var cam: Camera3D
var enabled := false
var frozen := false   # sınıf/bahçe: fizik ve kafa sallanması kapalı
var ghost := false
var sens_mult := 1.0
var base_fov := 78.0
var fart_cd := 0.0

const DASH_DIST := 5.0
const DASH_TIME := 0.2
const FART_COOLDOWN := 10.0
var _dash_t := 0.0
var _dash_dir := Vector3.ZERO
var stamina := 100.0
var exhausted := false
var shake := 0.0

# Eğilme (Ctrl) ve zıplama (Space)
const STAND_H := 1.7
const CROUCH_H := 0.8
const JUMP_VEL := 4.6
const JUMP_COST := 100.0 / 7.0
var crouching := false
var hidden := false          # main ayarlar: eğilmiş ve saklanma yerinde
var _col_shape: CapsuleShape3D
var _col_node: CollisionShape3D
var _head_h := 1.6
var _was_floor := true

# İşeme
const PEE_RATE := 20.0      # dolu bar 5 saniyede boşalır
var pee := 0.0              # 0..100
var peeing := false
var _stream: CPUParticles3D

# El feneri (L tuşu)
var flash: SpotLight3D
var flash_on := true
var kilitli := false          # dolapta: yürüyemez ama bakabilir
var bakis_kapali := false     # hareket çarkı açıkken
var eller
var flash_kat := 1.0
var flash_kis := 1.0         # yüz yakındayken fener kısılır
var flash_flicker := 0.0   # 0..1, yaratık yakınken titrer
var flash_shadows := false
var _flash_base := 7.0
var battery := 100.0          # el feneri pili (0..100), yanarken tükenir
const BATTERY_DRAIN := 0.4    # dolu pil ~4 dakika
var quake := 0.0              # PTU öğretmeni yaklaşınca yer sarsılır
var _puddle: MeshInstance3D

var _bob_t := 0.0
var _step_acc := 0.0
var _sprinting := false


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = STAND_H
	col.shape = cap
	col.position.y = STAND_H * 0.5
	add_child(col)
	_col_shape = cap
	_col_node = col

	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50.0)
	head = Node3D.new()
	head.position.y = 1.6
	add_child(head)

	cam = Camera3D.new()
	cam.fov = 78.0
	cam.near = 0.05
	cam.current = true
	head.add_child(cam)

	_stream = FX.make_pee_stream()
	add_child(_stream)

	flash = SpotLight3D.new()
	flash.position = Vector3(0.18, -0.15, 0.0)
	flash.light_color = Color(1.0, 0.95, 0.82)
	flash.light_energy = 7.0
	flash.spot_range = 22.0
	flash.spot_angle = 31.0
	flash.spot_attenuation = 1.2
	flash.shadow_enabled = flash_shadows
	cam.add_child(flash)
	flash.light_cull_mask = 0xFFFFF & ~2      # eller fenerle patlamasın
	flash.light_volumetric_fog_energy = 0.9
	flash.spot_angle_attenuation = 0.55
	flash.light_size = 0.03
	eller = EllerScript.new()
	eller.oyuncu = self
	cam.add_child(eller)
	var dolgu := OmniLight3D.new()
	dolgu.light_cull_mask = 2
	dolgu.light_energy = 0.5
	dolgu.omni_range = 1.4
	dolgu.light_color = Color(1.0, 0.92, 0.8)
	dolgu.position = Vector3(-0.1, 0.35, 0.1)
	cam.add_child(dolgu)


## Hız çarpanı: işeme barı doldukça yavaşlarsın.
func pee_speed_mult() -> float:
	return 1.0 - 0.55 * clampf(pee / 100.0, 0.0, 1.0)


func _update_pee(delta: float) -> void:
	var want := enabled and Input.is_action_pressed("pee") and pee > 0.0
	if want:
		pee = maxf(pee - PEE_RATE * delta, 0.0)
		if not peeing:
			_puddle = null
		peeing = true
		# Birikinti: akıntının düştüğü yer
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var land := global_position + fwd * 1.6
		land.y = global_position.y + 0.006
		if _puddle == null or not is_instance_valid(_puddle) or Vector2(_puddle.global_position.x - land.x, _puddle.global_position.z - land.z).length() > 0.6:
			_puddle = FX.make_puddle()
			get_parent().add_child(_puddle)
			_puddle.global_position = land
		var r := minf(_puddle.scale.x + delta * 0.18, 0.7)
		_puddle.scale = Vector3(r, 1.0, r)
	else:
		peeing = false
	_stream.emitting = peeing


func _unhandled_input(event) -> void:
	if not enabled:
		return
	if event.is_action_pressed("flashlight"):
		flash_on = not flash_on
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		bak(event.relative)


## Bakışı döndür (fare ya da dokunmatik)
func bak(rel: Vector2, kat: float = 1.0) -> void:
	if not enabled or bakis_kapali:
		return
	rotate_y(-rel.x * SENS * sens_mult * kat)
	head.rotation.x = clampf(head.rotation.x - rel.y * SENS * sens_mult * kat, -1.4, 1.4)


func _physics_process(delta: float) -> void:
	if frozen or kilitli:
		velocity = Vector3.ZERO
		_stream.emitting = false
		peeing = false
		return
	if not is_on_floor():
		velocity.y -= 9.8 * delta

	fart_cd = maxf(fart_cd - delta, 0.0)
	_update_pee(delta)
	if enabled and fart_cd <= 0.0 and Input.is_action_just_pressed("fart"):
		var fwd := -transform.basis.z
		fwd.y = 0.0
		_dash_dir = fwd.normalized()
		_dash_t = DASH_TIME
		fart_cd = FART_COOLDOWN
		farted.emit()
	if _dash_t > 0.0:
		var step := minf(_dash_t, delta)
		_dash_t -= delta
		var spd_d := DASH_DIST / DASH_TIME
		velocity.x = _dash_dir.x * spd_d * (step / delta)
		velocity.z = _dash_dir.z * spd_d * (step / delta)
		move_and_slide()
		if _dash_t <= 0.0:
			velocity.x = _dash_dir.x * WALK
			velocity.z = _dash_dir.z * WALK
		return

	# Eğilme: Ctrl basılıyken; kalkarken tepede yer var mı bak
	var want_crouch := enabled and Input.is_action_pressed("crouch")
	if want_crouch and not crouching:
		_set_crouch(true)
	elif not want_crouch and crouching and _can_stand():
		_set_crouch(false)

	# Zıplama: enerjinin 1/7'si gider, ses çıkar
	if enabled and not crouching and is_on_floor() and Input.is_action_just_pressed("jump") and stamina >= JUMP_COST:
		velocity.y = JUMP_VEL
		stamina -= JUMP_COST
		noise.emit(10.0)
	var on_floor := is_on_floor()
	if on_floor and not _was_floor:
		stepped.emit(0.95)
		noise.emit(13.0)
	_was_floor = on_floor

	var input := Vector2.ZERO
	if enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()

	_sprinting = enabled and Input.is_action_pressed("sprint") and input.length() > 0.1 and not exhausted and not peeing and not crouching
	if _sprinting:
		stamina = maxf(stamina - 8.0 * delta, 0.0)
		if stamina <= 0.0:
			exhausted = true
	else:
		stamina = minf(stamina + 15.0 * delta, 100.0)
		if exhausted and stamina > 30.0:
			exhausted = false

	var spd := SPRINT if _sprinting else WALK
	if exhausted:
		spd = WALK * 0.7
	spd *= pee_speed_mult()
	if peeing:
		spd *= 0.3
	if crouching:
		spd *= 0.5

	velocity.x = lerpf(velocity.x, dir.x * spd, 10.0 * delta)
	velocity.z = lerpf(velocity.z, dir.z * spd, 10.0 * delta)
	move_and_slide()

	var hv := Vector2(velocity.x, velocity.z).length()
	if hv > 0.5 and is_on_floor():
		_step_acc += hv * delta
		if _step_acc > (1.75 if _sprinting else 1.55):
			_step_acc = 0.0
			if not crouching:
				# eğilerek yürürken sessizsin
				stepped.emit(1.0 if _sprinting else 0.55)
				noise.emit(18.0 if _sprinting else 9.0)


func _process(delta: float) -> void:
	if flash != null:
		if flash_on and not frozen:
			battery = maxf(battery - BATTERY_DRAIN * flash_kat * delta, 0.0)
		var on := flash_on and battery > 0.0
		if on and flash_flicker > 0.05 and randf() < flash_flicker * 0.25:
			on = false
		if on and battery < 15.0 and randf() < 0.06 + (15.0 - battery) * 0.01:
			on = false
		if on and battery < 30.0:
			flash.light_energy = lerpf(0.35, 1.0, battery / 30.0) * _flash_base
		elif on:
			flash.light_energy = _flash_base
		flash.light_energy *= flash_kis
		flash.visible = on and not frozen
	if frozen or kilitli:
		return
	var hv := Vector2(velocity.x, velocity.z).length()
	if hv > 0.3:
		_bob_t += delta * hv * 2.4
	var amp := 0.045 * clampf(hv / 3.4, 0.0, 1.6)
	var target_y := _head_h + sin(_bob_t) * amp * (0.4 if crouching else 1.0)
	head.position.y = lerpf(head.position.y, target_y, 12.0 * delta)
	head.rotation.z = sin(_bob_t * 0.5) * amp * 0.15 + (randf() - 0.5) * 0.025 * shake
	if quake > 0.01:
		cam.h_offset = (randf() - 0.5) * 0.07 * quake
		cam.v_offset = (randf() - 0.5) * 0.07 * quake
	elif cam.h_offset != 0.0:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	cam.fov = lerpf(cam.fov, base_fov + (8.0 if _sprinting else 0.0), 6.0 * delta)



func _set_crouch(on: bool) -> void:
	crouching = on
	var h := CROUCH_H if on else STAND_H
	_col_shape.height = h
	_col_node.position.y = h * 0.5
	_head_h = 0.65 if on else 1.6


func _can_stand() -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.5, 0), global_position + Vector3(0, STAND_H + 0.1, 0))
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()
