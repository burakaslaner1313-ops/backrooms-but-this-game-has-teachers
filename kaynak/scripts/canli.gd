extends Node3D
## Tepki veren dekor: servis farı ve kornası, karlı televizyon, ekranda beliren ad, saat, kıpırdayan örtü, izleyen gözler.

const Dekor := preload("res://scripts/dekor.gd")
const Yazi := preload("res://scripts/yazi.gd")

var tur := ""
var dunya
var mi: MeshInstance3D
var _oyun
var _t := 0.0
var _ara := 0.0
var _oldu := false
var _isik: Light3D
var _goz: MeshInstance3D
var _kapali := 0.0
var _u := 99.0
var _ses: AudioStreamPlayer3D
var _ekran: ShaderMaterial


func _isik_ekle(l: Light3D, renk: Color, guc: float, yer: Vector3) -> void:
	l.light_color = renk
	l.light_energy = guc
	l.position = yer
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 16.0
	l.distance_fade_length = 5.0
	add_child(l)
	_isik = l
	if dunya.kalite == 0 and tur in ["aplik", "kazan", "calisma_masasi"]:
		l.visible = false      # telefon: küçük ışıklar yerine parlayan yüzey yeter


func _yuzey_no(ad: String) -> int:
	for i in mi.mesh.get_surface_count():
		if str(mi.mesh.surface_get_material(i).resource_name) == ad:
			return i
	return -1


func _ready() -> void:
	_oyun = get_tree().root.get_node_or_null("Main")
	_t = randf() * 10.0
	match tur:
		"servis":
			var s := SpotLight3D.new()
			s.spot_range = 16.0
			s.spot_angle = 34.0
			_isik_ekle(s, Color(1.0, 0.86, 0.62), 0.0, Vector3(0.82, 0.95, 2.0))
			s.rotation = Vector3(-0.06, PI, 0)
			_far(false)
		"televizyon":
			var o := OmniLight3D.new()
			o.omni_range = 4.5
			_isik_ekle(o, Color(0.65, 0.85, 1.0), 0.0, Vector3(-0.05, 0.95, 0.9))
			var sh := Shader.new()
			sh.code = """shader_type spatial;
render_mode unshaded;
uniform float acik = 0.0;
varying vec3 p;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = floor(p.xy * 260.0);
	float n = h(q + floor(TIME * 24.0) * 1.7);
	float bant = smoothstep(0.0, 0.05, abs(fract(p.y * 1.4 - TIME * 0.35) - 0.5) - 0.02);
	vec2 y = (p.xy - vec2(-0.05, 0.93)) * vec2(1.0, 0.8);
	float yuz = smoothstep(0.12, 0.09, length(y)) * step(0.97, sin(TIME * 0.7) + 0.02);
	yuz *= 1.0 - smoothstep(0.022, 0.014, length(vec2(abs(y.x) - 0.045, y.y - 0.025))) - smoothstep(0.03, 0.02, length(y * vec2(0.6, 1.0) + vec2(0.0, 0.05)));
	ALBEDO = mix(vec3(0.008), vec3(0.6, 0.72, 0.8) * (n * 0.8 + 0.12) * mix(0.55, 1.0, bant) + yuz * 0.5, acik) * 1.2;
}"""
			_ekran = ShaderMaterial.new()
			_ekran.shader = sh
			var e := _yuzey_no("i_ekran")
			if e >= 0:
				mi.set_surface_override_material(e, _ekran)
		"calisma_masasi":
			var l := Label3D.new()
			l.text = "TAHİR"
			l.font = Yazi.daktilo()
			l.font_size = 40
			l.pixel_size = 0.0016
			l.modulate = Color(0.02, 0.1, 0.05)
			l.outline_size = 0
			l.position = Vector3(-0.18, 0.97, 0.4955)
			l.rotation.y = 0.12
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			add_child(l)
			if randf() < 0.5:
				var o := OmniLight3D.new()
				o.omni_range = 2.6
				_isik_ekle(o, Color(0.5, 0.95, 0.7), 0.8, Vector3(-0.2, 1.0, 0.85))
			set_process(false)
		"aplik":
			var o := OmniLight3D.new()
			o.omni_range = 4.0
			_isik_ekle(o, Color(1.0, 0.55, 0.25), 1.1, Vector3(0, 1.95, 0.32))
		"kazan":
			var o := OmniLight3D.new()
			o.omni_range = 3.2
			_isik_ekle(o, Color(1.0, 0.5, 0.2), 1.0, Vector3(0.2, 0.85, 1.35))
		"goz":
			var c := MeshInstance3D.new()
			c.mesh = Dekor.ag(dunya, "goz_cukuru")
			add_child(c)
			_goz = MeshInstance3D.new()
			_goz.mesh = Dekor.ag(dunya, "goz")
			_goz.position = Vector3(0, 0, 0.045)
			add_child(_goz)
			for x in [c, _goz]:
				x.visibility_range_end = 26.0
				x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _far(on: bool) -> void:
	_isik.light_energy = 7.0 if on else 0.0
	for ad in ["i_far", "i_kirmizi"]:
		var i := _yuzey_no(ad)
		if i >= 0:
			var m := (mi.mesh.surface_get_material(i) as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.emission_enabled = on
			mi.set_surface_override_material(i, m)


func _process(delta: float) -> void:
	if _oyun == null or _oyun.player == null or not is_instance_valid(_oyun.player):
		return
	_t += delta
	_ara -= delta
	var p = _oyun.player
	if _ara <= 0.0:
		_ara = 0.25
		_u = dunya.mesafe(global_position, p.global_position)
	if _u > 26.0 or _oyun.in_class:
		if _ses != null and _ses.playing:
			_ses.stop()
		return
	var hiz: float = _oyun.player.titreme as int
	match tur:
		"servis":
			if not _oldu and _u < 8.5 and _oyun._has_los(p.cam.global_position, global_position + global_transform.basis.z * 2.6 + Vector3(0, 1.4, 0)):
				_oldu = true
				_far(true)
				_oyun.audio.cal3d("korna", global_position + Vector3(0, 1, 0), dunya, 4.0)
				p.shake = maxf(p.shake, 2.0)
			elif _oldu and _isik.light_energy > 0.0 and hiz > 0.0:
				_isik.light_energy = 7.0 if fmod(_t * 7.3, 5.0) > 0.35 else 1.0
		"televizyon":
			var on := _u < 6.0
			_ekran.set_shader_parameter("acik", 1.0 if on else 0.0)
			_isik.light_energy = (0.9 + randf() * 0.5 * hiz) if on else 0.0
			_dongu("statik", on, -14.0)
		"ayakli_saat":
			if _u < 10.0 and _t >= 1.0:
				_t = 0.0
				_oyun.audio.cal3d("saat", global_position + Vector3(0, 1.9, 0), dunya, -12.0)
			if not _oldu and _u < 5.0:
				_oldu = true
				_oyun.audio.cal3d("gong", global_position + Vector3(0, 1.9, 0), dunya, -4.0)
		"ortulu_yatak":
			if not _oldu and _u < 2.6 and p.enabled:
				_oldu = true
				_oyun.audio.cal3d("islak", global_position + Vector3(0, 0.8, 0), dunya, -2.0)
				var tw := create_tween()
				var y0 := mi.position
				for i in 5:
					tw.tween_property(mi, "position", y0 + Vector3(randf_range(-0.035, 0.035), 0, randf_range(-0.03, 0.03)), 0.05)
				tw.tween_property(mi, "position", y0, 0.08)
		"kazan":
			_isik.light_energy = 1.0 + sin(_t * 8.0) * 0.12 * hiz + sin(_t * 13.0) * 0.1 * hiz
		"aplik":
			_isik.light_energy = 1.1 + (sin(_t * 9.0) * 0.08 + sin(_t * 23.0) * 0.06) * hiz
		"goz":
			var k: Vector3 = p.cam.global_position
			var bana: Vector3 = (global_position - k)
			# fener üstüne gelince kapanır
			var yakti: bool = p.flash_on and _u < 11.0 and bana.normalized().dot(-p.cam.global_transform.basis.z) > 0.95
			if yakti and _kapali <= 0.0:
				_oyun.audio.cal3d("islak", global_position, dunya, -10.0, 1.3)
			_kapali = 1.6 if yakti else maxf(_kapali - delta, 0.0)
			if fmod(_t, 6.0) < 0.14:
				_kapali = maxf(_kapali, 0.12)
			_goz.scale.y = move_toward(_goz.scale.y, 0.06 if _kapali > 0.0 else 1.0, delta * 9.0)
			var y: Vector3 = global_transform.affine_inverse() * k
			if y.z > 0.05:
				var h := Vector3(-clampf(atan2(y.y, y.z), -0.6, 0.6), clampf(atan2(y.x, y.z), -0.75, 0.75), 0)
				_goz.rotation = _goz.rotation.lerp(h, minf(1.0, delta * 7.0))


func _dongu(ad: String, on: bool, db: float) -> void:
	if _ses == null:
		if not on:
			return
		_ses = AudioStreamPlayer3D.new()
		_ses.stream = _oyun.audio.dongu_al(ad)
		_ses.max_distance = 12.0
		_ses.unit_size = 2.5
		_ses.position = Vector3(0, 1, 0.5)
		add_child(_ses)
	_ses.volume_db = db + linear_to_db(maxf(_oyun.audio.efekt, 0.001))
	if on and not _ses.playing:
		_ses.play()
	elif not on and _ses.playing:
		_ses.stop()
