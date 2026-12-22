extends Node
## Sinematik oynatıcı: kamera hareketleri, siyah sinema bantları, daktilo
## altyazılar, ortada yazı kartları, kararma/beyazlama, sarsıntı, zamanlı olaylar
## ve kayan jenerik. Boşluk / Enter / Esc ile atlanabilir.
##
## Bir "çekim" (shot) sözlüğü:
##   dur        : süre (sn)
##   from, to   : kamera konumu (başlangıç / bitiş)
##   look_from, look_to : bakılan nokta
##   roll_from, roll_to : kamera yatması (radyan)
##   fov_from, fov_to   : görüş açısı
##   fade_in, fade_out  : baştan/sondan kararma süresi; fade_color (siyah/beyaz)
##   black      : true ise tüm çekim boyunca ekran kapalı (sadece yazı kartı)
##   shake      : sarsıntı miktarı (0..1), shake_to ile değişebilir
##   subs       : [[başla, bitir, "metin"], ...] alt yazılar
##   card       : [başla, bitir, "metin"] ortada büyük yazı (daktilo)
##   events     : [[zaman, Callable], ...]

const Yazi := preload("res://scripts/yazi.gd")

signal finished

var playing := false
var credits_playing := false
var cam: Camera3D

var _ui: CanvasLayer
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _fade: ColorRect
var _sub: Label
var _card: Label
var _skip: Label
var _credits_root: Control
var _credits_box: VBoxContainer
var _credits_tw: Tween

var _shots: Array = []
var _i := 0
var _t := 0.0
var _fired := {}
var _on_done: Callable
var _credits_done: Callable
var _font_sub: Font
var _font_card: Font
var _font_title: Font


var _fade_tw: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font_sub = Yazi.govde(500)
	_font_card = Yazi.daktilo()
	_font_title = Yazi.baslik(3)

	_ui = CanvasLayer.new()
	_ui.layer = 30
	_ui.visible = false
	add_child(_ui)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)

	_bar_top = ColorRect.new()
	_bar_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar_top.offset_bottom = 0
	_bar_top.color = Color.BLACK
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_bar_top)

	_bar_bot = ColorRect.new()
	_bar_bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar_bot.offset_top = 0
	_bar_bot.color = Color.BLACK
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_bar_bot)

	_sub = Label.new()
	_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub.offset_top = -190
	_sub.offset_bottom = -110
	_sub.offset_left = 160
	_sub.offset_right = -160
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_font_override("font", _font_sub)
	_sub.add_theme_font_size_override("font_size", 27)
	_sub.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_sub.add_theme_constant_override("outline_size", 6)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_sub)

	_card = Label.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_theme_font_override("font", _font_card)
	_card.add_theme_font_size_override("font_size", 38)
	_card.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_card)

	_skip = Label.new()
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.offset_left = -330
	_skip.offset_right = -28
	_skip.offset_top = -48
	_skip.offset_bottom = -20
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.text = "Atla: ekrana dokun" if OS.has_feature("mobile") else "Atla: Boşluk / Enter"
	_skip.add_theme_font_override("font", _font_sub)
	_skip.add_theme_font_size_override("font_size", 15)
	_skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_skip)

	_credits_root = Control.new()
	_credits_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.clip_contents = true
	_credits_root.visible = false
	_ui.add_child(_credits_root)
	_credits_box = VBoxContainer.new()
	_credits_box.add_theme_constant_override("separation", 6)
	_credits_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_credits_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.add_child(_credits_box)


# ---------------------------------------------------------------- oynatma

func play(shots: Array, parent: Node3D, on_done: Callable) -> void:
	_kill_fade()
	_shots = shots
	adimli = false
	_on_done = on_done
	_i = 0
	_t = 0.0
	_fired.clear()
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	parent.add_child(cam)
	cam.make_current()
	playing = true
	_ui.visible = true
	_card.text = ""
	_sub.text = ""
	_skip.visible = true
	_set_bars(true)
	_apply(0.0)


var adimli := false        # sonlarda atlama tek sahne ilerletir


func skip() -> void:
	if credits_playing:
		_finish_credits()
	elif playing and adimli and _i < _shots.size() - 1:
		_i += 1
		_t = 0.0
		_fired.clear()
	elif playing:
		_finish()


## Sessizce durdur (geri çağırma yapmadan), örneğin ana menüye dönerken.
func abort() -> void:
	playing = false
	credits_playing = false
	_on_done = Callable()
	_credits_done = Callable()
	_kill_fade()
	if _credits_tw != null and _credits_tw.is_valid():
		_credits_tw.kill()
	_credits_root.visible = false
	_sub.text = ""
	_card.text = ""
	_skip.visible = false
	_bar_top.offset_bottom = 0
	_bar_bot.offset_top = 0
	_fade.color = Color(0, 0, 0, 0)
	_ui.visible = false
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	cam = null


func _process(delta: float) -> void:
	if not playing:
		return
	_t += delta
	var sh: Dictionary = _shots[_i]
	var dur: float = float(sh.get("dur", 3.0))
	_apply(delta)
	if _t >= dur:
		_i += 1
		_t = 0.0
		_fired.clear()
		if _i >= _shots.size():
			_finish()


func _apply(_delta: float) -> void:
	var sh: Dictionary = _shots[_i]
	var dur: float = maxf(float(sh.get("dur", 3.0)), 0.01)
	var k := clampf(_t / dur, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)

	# kamera
	if sh.has("from"):
		var a: Vector3 = sh["from"]
		var b: Vector3 = sh.get("to", a)
		var la: Vector3 = sh.get("look_from", a + Vector3(0, 0, -1))
		var lb: Vector3 = sh.get("look_to", la)
		var pos := a.lerp(b, e)
		var look := la.lerp(lb, e)
		var sh_amt := lerpf(float(sh.get("shake", 0.0)), float(sh.get("shake_to", sh.get("shake", 0.0))), k)
		if sh_amt > 0.0:
			pos += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * sh_amt * 0.12
		var roll := lerpf(float(sh.get("roll_from", 0.0)), float(sh.get("roll_to", sh.get("roll_from", 0.0))), e)
		_look(pos, look, roll)
		if sh.has("fov_from"):
			cam.fov = lerpf(float(sh["fov_from"]), float(sh.get("fov_to", sh["fov_from"])), e)

	# kararma / beyazlama
	var fc: Color = sh.get("fade_color", Color.BLACK)
	var alpha := 0.0
	if bool(sh.get("black", false)):
		alpha = 1.0
	var fi: float = float(sh.get("fade_in", 0.0))
	if fi > 0.0 and _t < fi:
		alpha = maxf(alpha, 1.0 - _t / fi)
	var fo: float = float(sh.get("fade_out", 0.0))
	if fo > 0.0 and _t > dur - fo:
		alpha = maxf(alpha, (_t - (dur - fo)) / fo)
	_fade.color = Color(fc.r, fc.g, fc.b, clampf(alpha, 0.0, 1.0))

	# alt yazılar (daktilo)
	var shown := ""
	var vis := -1
	var subs: Array = sh.get("subs", [])
	for item in subs:
		var s0: float = float(item[0])
		var e0: float = float(item[1])
		if _t >= s0 and _t < e0:
			shown = str(item[2])
			vis = int((_t - s0) * 38.0)
	if _sub.text != shown:
		_sub.text = shown
	_sub.visible_characters = vis
	_sub.modulate.a = 1.0

	# orta kart
	var ctext := ""
	var cvis := -1
	if sh.has("card"):
		var cd: Array = sh["card"]
		if _t >= float(cd[0]) and _t < float(cd[1]):
			ctext = str(cd[2])
			cvis = int((_t - float(cd[0])) * 16.0)
	if _card.text != ctext:
		_card.text = ctext
	_card.visible_characters = cvis

	# olaylar
	var evs: Array = sh.get("events", [])
	for n in evs.size():
		if not _fired.has(n) and _t >= float(evs[n][0]):
			_fired[n] = true
			var cb: Callable = evs[n][1]
			if cb.is_valid():
				cb.call()


func _look(pos: Vector3, target: Vector3, roll: float) -> void:
	if cam == null or not cam.is_inside_tree():
		return
	var dir := target - pos
	if dir.length() < 0.001:
		cam.global_position = pos
		return
	var up := Vector3.UP
	if absf(dir.normalized().dot(up)) > 0.985:
		up = Vector3.BACK
	cam.look_at_from_position(pos, target, up)
	if absf(roll) > 0.0001:
		cam.rotate_object_local(Vector3(0, 0, 1), roll)


func _finish() -> void:
	playing = false
	_set_bars(false)
	_sub.text = ""
	_card.text = ""
	_skip.visible = false
	_kill_fade()
	_fade_tw = create_tween()
	_fade_tw.tween_property(_fade, "color:a", 0.0, 0.5)
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call()
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	cam = null
	finished.emit()


func _set_bars(on: bool) -> void:
	var h := 0.0
	if on:
		h = get_viewport().get_visible_rect().size.y * 0.11
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bar_top, "offset_bottom", h, 0.8)
	tw.tween_property(_bar_bot, "offset_top", -h, 0.8)


## Anında tam ekran kararma ya da beyazlama (Color alfa ile)
func set_fade(c: Color) -> void:
	_kill_fade()
	_ui.visible = true
	_fade.color = c


# ---------------------------------------------------------------- jenerik

## lines: [[metin, boyut, renk?], ...]
func play_credits(lines: Array, on_done: Callable) -> void:
	_kill_fade()
	_credits_done = on_done
	credits_playing = true
	_ui.visible = true
	_fade.color = Color(0, 0, 0, 1)
	_set_bars(false)
	_sub.text = ""
	_card.text = ""
	_skip.visible = true
	for ch in _credits_box.get_children():
		ch.queue_free()
	for ln in lines:
		var l := Label.new()
		l.text = str(ln[0])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var size: int = int(ln[1]) if ln.size() > 1 else 22
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_font_override("font", _font_title if size >= 40 else _font_sub)
		var col: Color = ln[2] if ln.size() > 2 else Color(0.95, 0.92, 0.85)
		l.add_theme_color_override("font_color", col)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_credits_box.add_child(l)
	_credits_root.visible = true
	var vp := get_viewport().get_visible_rect().size
	_credits_box.size = Vector2(vp.x, 0)
	_credits_box.position = Vector2(0, vp.y)
	var h := _credits_box.get_combined_minimum_size().y
	var target := vp.y * 0.5 - h + 40.0
	var dur := clampf((vp.y - target) / 45.0, 20.0, 60.0)
	if _credits_tw != null and _credits_tw.is_valid():
		_credits_tw.kill()
	_credits_tw = create_tween()
	_credits_tw.tween_property(_credits_box, "position:y", target, dur)
	_credits_tw.tween_interval(4.0)
	_credits_tw.tween_callback(_finish_credits)


func _finish_credits() -> void:
	if not credits_playing:
		return
	credits_playing = false
	if _credits_tw != null and _credits_tw.is_valid():
		_credits_tw.kill()
	_credits_root.visible = false
	_skip.visible = false
	_kill_fade()
	_fade_tw = create_tween()
	_fade_tw.tween_property(_fade, "color:a", 0.0, 0.8)
	_fade_tw.tween_callback(func() -> void: _ui.visible = false)
	var cb := _credits_done
	_credits_done = Callable()
	if cb.is_valid():
		cb.call()



func _kill_fade() -> void:
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = null


func altyazi_boy(k: float) -> void:
	_sub.add_theme_font_size_override("font_size", int(27.0 * k))
