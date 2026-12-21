extends CanvasLayer
## Telefon / tablet kontrolleri: sol yarı yürüme çubuğu, sağ yarı bakış, sağda düğmeler.
## Tuşların yaptığı işi Input aksiyonlarına çevirir; oyun kodu aynı kalır.

const STICK_R := 95.0
const RUN_AT := 1.25            # çubuğu halkanın dışına itince koşar
const MOVES := ["move_left", "move_right", "move_forward", "move_back"]
const PE_TUS := [[KEY_W, "W"], [KEY_S, "S"], [KEY_A, "A"], [KEY_D, "D"], [KEY_SPACE, "ZIPLA"], [KEY_C, "ÇÖMEL"], [KEY_Q, "DÖN"]]

var main
var _pad: Control
var _mod := ""                  # "", "oyun", "ders", "beden", "ptu"
var _btns: Array = []           # {id, txt, pos, r}
var _touch := {}                # parmak -> düğme id / "stick" / "look"
var _stick0 := Vector2.ZERO
var _stick := Vector2.ZERO
var _egil := false
var _boyut := Vector2.ZERO


func _ready() -> void:
	layer = 3
	_pad = Control.new()
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_ciz)
	add_child(_pad)


func _hangi_mod() -> String:
	if main.state != "play" or main.menu.current != "" or main.chat_open or main.diary_open or main.cine_active or main.player == null:
		return ""
	if main.in_class:
		if main.pe_active:
			return "beden"
		return "ptu" if main.lesson == "ptu" else "ders"
	return "oyun"


func _process(_delta: float) -> void:
	var m := _hangi_mod()
	var sz := _pad.size
	if m != _mod or sz != _boyut:
		_birak_hepsi()
		_mod = m
		_boyut = sz
		_yerlestir()
	_pad.visible = _mod != ""
	if _mod != "":
		_pad.queue_redraw()


func _ekle(id: String, txt: String, pos: Vector2, r: float) -> void:
	_btns.append({"id": id, "txt": txt, "pos": pos, "r": r})


func _yerlestir() -> void:
	_btns.clear()
	var w := _boyut.x
	var h := _boyut.y
	if _mod == "":
		return
	_ekle("menu", "II", Vector2(w - 64, 64), 32)
	if main.online:
		_ekle("chat", "SOHBET", Vector2(w - 150, 64), 34)
	match _mod:
		"oyun":
			_ekle("jump", "ZIPLA", Vector2(w - 100, h - 95), 56)
			_ekle("crouch", "EĞİL", Vector2(w - 225, h - 75), 46)
			_ekle("pee", "İŞE", Vector2(w - 85, h - 225), 44)
			_ekle("fart", "OSUR", Vector2(w - 205, h - 190), 46)
			_ekle("flashlight", "FENER", Vector2(w - 85, h - 335), 42)
		"beden":
			for k in PE_TUS.size():
				_ekle("pe%d" % k, PE_TUS[k][1], Vector2(w * 0.5 + (k - 3) * 135.0, h - 90), 58)
		"ptu":
			_ekle("move_left", "SOL", Vector2(120, h - 130), 72)
			_ekle("move_right", "SAĞ", Vector2(295, h - 130), 72)


func _input(event) -> void:
	if _mod == "" or _mod != _hangi_mod():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_bas(event.index, event.position)
		else:
			_birak(event.index)
	elif event is InputEventScreenDrag and _touch.has(event.index):
		if _touch[event.index] == "stick":
			_stick = event.position - _stick0
			_yuru()
		elif _touch[event.index] == "look":
			main.player.bak(event.relative, 2.0)


func _bas(i: int, p: Vector2) -> void:
	for b in _btns:
		if p.distance_to(b["pos"]) <= float(b["r"]) + 10.0:
			_touch[i] = b["id"]
			_dugme(str(b["id"]))
			return
	if _mod != "oyun":
		return
	if p.x < _boyut.x * 0.45 and not _touch.values().has("stick"):
		_touch[i] = "stick"
		_stick0 = p
		_stick = Vector2.ZERO
	else:
		_touch[i] = "look"


func _dugme(id: String) -> void:
	match id:
		"menu":
			main.open_pause()
		"chat":
			main._open_chat()
		"flashlight":
			main.player.flash_on = not main.player.flash_on
		"crouch":
			_egil = not _egil
			if _egil:
				Input.action_press("crouch")
			else:
				Input.action_release("crouch")
		_:
			if id.begins_with("pe") and id != "pee":
				main.pe_dokun(int(PE_TUS[int(id.substr(2))][0]))
			else:
				Input.action_press(id)


func _birak(i: int) -> void:
	if not _touch.has(i):
		return
	var id := str(_touch[i])
	_touch.erase(i)
	if id == "stick":
		_stick = Vector2.ZERO
		_yuru()
	elif id in ["jump", "pee", "fart", "move_left", "move_right"]:
		Input.action_release(id)


func _yuru() -> void:
	var v := _stick / STICK_R
	var kos := v.length() > RUN_AT
	v = v.limit_length(1.0)
	_eksen("move_left", -v.x)
	_eksen("move_right", v.x)
	_eksen("move_forward", -v.y)
	_eksen("move_back", v.y)
	if kos:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")


func _eksen(a: String, g: float) -> void:
	if g > 0.12:
		Input.action_press(a, g)
	else:
		Input.action_release(a)


func _birak_hepsi() -> void:
	_touch.clear()
	_stick = Vector2.ZERO
	_egil = false
	for a in MOVES + ["sprint", "jump", "pee", "fart", "crouch"]:
		Input.action_release(a)


func _ciz() -> void:
	var f := ThemeDB.fallback_font
	var basili := _touch.values()
	if _mod == "oyun":
		var aktif: bool = basili.has("stick")
		var c := _stick0 if aktif else Vector2(190, _boyut.y - 280)
		_pad.draw_circle(c, STICK_R, Color(0, 0, 0, 0.22))
		_pad.draw_arc(c, STICK_R, 0.0, TAU, 48, Color(1, 1, 1, 0.3 if aktif else 0.15), 2.0, true)
		var u := _stick.limit_length(STICK_R * 1.35)
		var kos := _stick.length() > STICK_R * RUN_AT
		_pad.draw_circle(c + u, 38.0, Color(1.0, 0.5, 0.35, 0.5) if kos else Color(1, 1, 1, 0.3 if aktif else 0.14))
	for b in _btns:
		var on: bool = basili.has(b["id"]) or (b["id"] == "crouch" and _egil)
		var r: float = b["r"]
		var p: Vector2 = b["pos"]
		_pad.draw_circle(p, r, Color(1.0, 0.84, 0.32, 0.45) if on else Color(0, 0, 0, 0.35))
		_pad.draw_arc(p, r, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 2.0, true)
		_pad.draw_string(f, p + Vector2(-r, 6), str(b["txt"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 16, Color(1, 1, 1, 0.8))
