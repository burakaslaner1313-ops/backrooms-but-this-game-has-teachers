extends CanvasLayer
## Elif'in kapısındaki seçim ve beş ayrı sonun sahneleri.

const Dil := preload("res://scripts/dil.gd")
const Story := preload("res://scripts/story.gd")
const Yazi := preload("res://scripts/yazi.gd")
const Ikon := preload("res://scripts/ikon.gd")
const FX := preload("res://scripts/fx.gd")
const ALTIN := Color(1.0, 0.84, 0.42)
const KREM := Color(0.96, 0.94, 0.88)

var main
var acik := false
var _kok: Control
var _kutu: VBoxContainer
var _ek: Array = []            # sahneye geçici eklenenler


func _ready() -> void:
	layer = 28
	_kok = Control.new()
	_kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_kok.visible = false
	add_child(_kok)
	var g := ColorRect.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.color = Color(0, 0, 0, 0.45)
	_kok.add_child(g)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_kok.add_child(cc)
	_kutu = VBoxContainer.new()
	_kutu.custom_minimum_size = Vector2(620, 0)
	_kutu.add_theme_constant_override("separation", 10)
	cc.add_child(_kutu)


func gizli_acik() -> bool:
	return main._pages_found() >= Story.PAGE_COUNT and main._files_found() >= 5


func sor() -> void:
	acik = true
	for c in _kutu.get_children():
		c.queue_free()
	var b := Label.new()
	b.text = "KAPI YALNIZCA BİR KİŞİYİ GEÇİRİYOR"
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_override("font", Yazi.baslik(3))
	b.add_theme_font_size_override("font_size", 34)
	b.add_theme_color_override("font_color", KREM)
	_kutu.add_child(b)
	_secenek("Kapıdan geç", "Elif: Git, Tahir. Ben alıştım.", "kapi", "uyanis")
	_secenek("Kapıyı sen tut", "Üç yıldır eve gidemedi.", "el", "nobet")
	_secenek("Arkana bak", "Koridorda biri nefes alıyor.", "goz", "dongu")
	if gizli_acik():
		_secenek("Öğretmenleri adlarıyla çağır", "Beşinin de hikayesini biliyorsun.", "zil", "birlikte")
	else:
		var n := Label.new()
		n.text = "Eksik bir şey var:  günlük %d / %d   ·   öğretmen dosyası %d / 5" % [main._pages_found(), Story.PAGE_COUNT, main._files_found()]
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_theme_font_override("font", Yazi.govde(450))
		n.add_theme_font_size_override("font_size", 15)
		n.add_theme_color_override("font_color", Color(KREM, 0.5))
		_kutu.add_child(n)
	_kok.visible = true
	_kok.modulate.a = 0.0
	create_tween().tween_property(_kok, "modulate:a", 1.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _secenek(ad: String, alt: String, simge: String, kimlik: String) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(620, 74)
	for d in [["normal", Color(0.07, 0.065, 0.05, 0.93), Color(1, 1, 1, 0.1)], ["hover", Color(0.2, 0.17, 0.09, 0.96), ALTIN], ["pressed", Color(0.3, 0.25, 0.12, 0.96), ALTIN]]:
		var s := StyleBoxFlat.new()
		s.bg_color = d[1]
		s.border_color = d[2]
		s.set_border_width_all(1)
		s.border_width_left = 4
		s.set_corner_radius_all(10)
		b.add_theme_stylebox_override(d[0], s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.draw.connect(func() -> void:
		Ikon.ciz(b, simge, Vector2(42, 37), 16.0, ALTIN)
		b.draw_string(Yazi.govde(650), Vector2(80, 33), Dil.t(ad), HORIZONTAL_ALIGNMENT_LEFT, 520, 21, KREM)
		b.draw_string(Yazi.govde(450), Vector2(80, 55), Dil.t(alt), HORIZONTAL_ALIGNMENT_LEFT, 520, 15, Color(KREM, 0.6))
	)
	b.pressed.connect(func() -> void: _sec(kimlik))
	_kutu.add_child(b)


func kapat() -> void:
	acik = false
	_kok.visible = false


func _sec(kimlik: String) -> void:
	if not acik:
		return
	kapat()
	main.audio.sting()
	if kimlik == "uyanis":
		main.elif_gec()
	else:
		main.son_oyna(kimlik)


# ================================================================ sahneler

func _siyah(t: String, sure: float = 0.0) -> Dictionary:
	var s := maxf(3.2, 1.6 + t.length() / 15.0) if sure <= 0.0 else sure
	return {"dur": s, "black": true, "card": [0.25, s, t]}


func _model(n: Node3D, yer: Vector3, donus: float, hareket: Array = ["idle"]) -> Node3D:
	n.visible = true
	main.world.add_child(n)
	n.global_position = yer
	n.rotation.y = donus
	_ek.append(n)
	var ap: AnimationPlayer = FX.find_anim_player(n)
	if ap != null:
		var a: String = FX.pick_anim(ap, hareket)
		if a != "":
			ap.play(a)
			ap.seek(randf())
	return n


func _isik(yer: Vector3, renk: Color, guc: float, menzil: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	main.world.add_child(l)
	l.global_position = yer
	_ek.append(l)


func temizle() -> void:
	for n in _ek:
		if is_instance_valid(n):
			n.queue_free()
	_ek.clear()


func sahneler(k: String) -> Array:
	temizle()
	var y: Array = Story.SON_KARTLARI[k]
	var co: Vector3 = main.world.class_origin
	match k:
		"nobet":
			var d: Vector3 = main.world.exit_door.global_position
			var i: Vector3 = main.world.exit_inward
			var goz := d + i * 0.6 + Vector3(0, 1.6, 0)
			return [
				{"dur": 7.0, "from": d + i * 3.2 + Vector3(0, 1.6, 0), "to": d + i * 1.5 + Vector3(0, 1.55, 0), "look_from": d + Vector3(0, 1.4, 0), "look_to": d + Vector3(0, 1.4, 0),
					"subs": [[0.4, 3.2, y[0]], [3.2, 7.0, y[1]]]},
				{"dur": 7.5, "from": goz, "to": goz, "look_from": d + i * 9.0 + Vector3(0, 1.2, 0), "look_to": d + i * 12.0 + Vector3(0, 1.0, 0), "fov_from": 74.0, "fov_to": 50.0, "fade_out": 1.4,
					"subs": [[0.4, 2.4, y[2]], [2.8, 6.0, y[3]]]},
				_siyah(y[4]), _siyah(y[5]),
				{"dur": 8.0, "from": co + Vector3(-3.6, 1.6, 4.2), "to": co + Vector3(0.5, 1.6, 2.2), "look_from": co + Vector3(3.5, 1.3, -5.0), "look_to": co + Vector3(4.6, 1.4, -5.0), "fade_in": 1.8,
					"events": [[0.0, func() -> void:
						_gunduz()
						main.world.poster_yazi.text = "TAHİR (17)\nEn son arka koridorda\ngörüldü.\nGörenlerin aramasını\nrica ederiz."]], "subs": [[1.0, 4.6, y[6]], [4.6, 8.0, y[7]]]},
				{"dur": 6.0, "from": co + Vector3(1.6, 1.55, 1.6), "to": co + Vector3(3.9, 1.45, 1.05), "look_from": co + Vector3(5.0, 1.45, 1.0), "look_to": co + Vector3(5.0, 1.4, 1.0), "fade_out": 1.2,
					"subs": [[0.5, 5.0, y[8]]]},
				_siyah(y[9], 5.5), _siyah(y[10], 7.0),
			]
		"birlikte":
			var kz := 24.0
			for n in 5:
				var x: float = [6.0, 8.4, 7.2, 6.55, 7.85][n]
				var z: float = kz + [0.0, 0.0, 1.5, -1.1, -1.1][n]
				_model(main.Teacher.model([0, 1, 2, 3, 4][n]), co + Vector3(x, 0, z), 0.0)
			_isik(co + Vector3(7.2, 2.6, kz - 2.5), Color(1.0, 0.93, 0.8), 2.2, 9.0)
			_isik(co + Vector3(7.2, 2.4, kz + 4.0), Color(0.8, 0.9, 1.0), 3.0, 9.0)
			return [
				_siyah(y[0], 3.4), _siyah(y[1], 5.0), _siyah(y[2], 6.0), _siyah(y[3], 3.0),
				{"dur": 8.0, "from": co + Vector3(7.2, 1.6, kz - 13.0), "to": co + Vector3(7.2, 1.6, kz - 6.5), "look_from": co + Vector3(7.2, 1.4, kz), "look_to": co + Vector3(7.2, 1.45, kz), "fade_in": 1.5,
					"events": [[0.0, func() -> void: main.world.set_kapi_isik(true)]], "subs": [[1.0, 6.0, y[4]]]},
				{"dur": 5.0, "from": co + Vector3(6.4, 1.6, kz - 2.3), "to": co + Vector3(6.2, 1.65, kz - 1.5), "look_from": co + Vector3(6.0, 1.66, kz), "look_to": co + Vector3(6.0, 1.68, kz), "fov_from": 55.0, "fov_to": 45.0, "subs": [[0.4, 5.0, y[5]]]},
				{"dur": 5.0, "from": co + Vector3(6.8, 1.65, kz - 3.2), "to": co + Vector3(6.7, 1.7, kz - 2.4), "look_from": co + Vector3(6.55, 1.7, kz - 1.1), "look_to": co + Vector3(6.55, 1.72, kz - 1.1), "fov_from": 55.0, "fov_to": 45.0, "subs": [[0.4, 5.0, y[6]]]},
				{"dur": 7.0, "from": co + Vector3(7.2, 2.2, kz - 5.0), "to": co + Vector3(7.2, 1.5, kz - 9.0), "look_from": co + Vector3(7.2, 1.5, kz), "look_to": co + Vector3(7.2, 1.5, kz), "fade_out": 2.2, "fade_color": Color(1, 1, 1), "subs": [[0.5, 5.0, y[7]]]},
				_siyah(y[8], 9.0), _siyah(y[9], 3.6),
				{"dur": 6.0, "from": co + Vector3(-3.8, 1.7, 5.0), "to": co + Vector3(-1.0, 1.7, 3.0), "look_from": co + Vector3(0, 1.4, -5.0), "look_to": co + Vector3(1.0, 1.4, -5.0), "fade_in": 1.4, "fade_out": 1.2,
					"events": [[0.0, _gunduz], [0.6, func() -> void: main.audio.cal("zil", -6.0)]], "subs": [[1.0, 6.0, y[10]]]},
				_siyah(y[11], 6.0), _siyah(y[12], 6.0),
			]
		"dongu":
			var p: Vector3 = main.player.global_position
			var ic: Vector3 = main.world.exit_inward
			var h := p + ic * 9.0
			h.y = main.world.exit_door.global_position.y
			var ben := _model(main._model_player.duplicate(), h, atan2(ic.x, ic.z))
			_isik(h + Vector3(0, 2.4, 0) - ic * 1.2, Color(1.0, 0.8, 0.5), 1.6, 5.0)
			var kafa := h + Vector3(0, 1.6, 0)
			var g := p + Vector3(0, 1.6, 0)
			return [
				{"dur": 3.6, "from": g, "to": g, "look_from": g - ic * 4.0 + ic.cross(Vector3.UP) * 0.5, "look_to": kafa, "subs": [[0.3, 3.4, y[0]]]},
				{"dur": 6.0, "from": g, "to": g + ic * 2.0, "look_from": kafa, "look_to": kafa, "fov_from": 74.0, "fov_to": 40.0, "subs": [[0.4, 5.8, y[1]]]},
				{"dur": 5.0, "from": kafa - ic * 2.0, "to": kafa - ic * 0.75, "look_from": kafa, "look_to": kafa, "shake": 0.0, "shake_to": 1.2,
					"events": [[3.9, func() -> void:
						ben.visible = false
						main.audio.sting()]], "subs": [[0.3, 4.6, y[2]]]},
				_siyah(y[3], 3.6), _siyah(y[4], 2.6), _siyah(y[5], 3.4),
				{"dur": 7.0, "from": co + Vector3(-3.6, 1.6, 5.2), "to": co + Vector3(-2.4, 1.6, 3.4), "look_from": co + Vector3(0, 1.4, -5.0), "look_to": co + Vector3(0.5, 1.5, -5.5), "fade_in": 2.0,
					"events": [[0.0, _gece]], "subs": [[1.0, 4.4, y[6]], [4.4, 7.0, y[7]]]},
				{"dur": 7.0, "from": co + Vector3(2.0, 1.6, 2.5), "to": co + Vector3(1.0, 1.5, 5.2), "look_from": co + Vector3(5.0, 1.5, 1.0), "look_to": co + Vector3(1.0, 1.3, 6.2), "fade_out": 1.0,
					"subs": [[0.5, 4.2, y[8]], [4.2, 7.0, y[9]]]},
			]
	var s: Array = []
	for t in y:
		s.append(_siyah(t))
	return s


func _gunduz() -> void:
	main.world.set_class_night(false)
	main.world.show_crack(false)
	if main.world.board_label != null:
		main.world.board_label.text = "GÜNAYDIN"
	if main.world.clock_label != null:
		main.world.clock_label.text = "08:30"


func _gece() -> void:
	main.world.set_class_night(true)
	main.world.show_crack(false)
	if main.world.board_label != null:
		main.world.board_label.text = "PROJE TESLİMİ:\nPAZARTESİ"
	if main.world.clock_label != null:
		main.world.clock_label.text = "23:41"


## Jenerikten önce gelen iki satır
static func jenerik(k: String) -> Array:
	return {
		"uyanis": ["Bir kız bir kapıyı tuttu.", "Tahir geçti."],
		"nobet": ["Tahir bir kapıyı tuttu.", "Elif eve döndü."],
		"birlikte": ["Beş öğretmen bir kapıyı tuttu.", "Herkes geçti."],
		"dongu": ["Kimse kapıyı tutmadı.", "Baştan."],
		"kalan": ["Kapı hâlâ orada.", "Tahir de."],
	}.get(k, ["", ""])
