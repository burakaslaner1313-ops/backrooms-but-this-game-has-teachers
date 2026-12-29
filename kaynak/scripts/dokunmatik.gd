extends CanvasLayer
## Telefon / tablet kontrolleri: sol yarı yürüme çubuğu, sağ yarı bakış, sağda düğmeler.
## Tuşların yaptığı işi Input aksiyonlarına çevirir; oyun kodu aynı kalır.

const Dil := preload("res://scripts/dil.gd")
const STICK_R := 95.0
const RUN_AT := 1.25            # çubuğu halkanın dışına itince koşar
const MOVES := ["move_left", "move_right", "move_forward", "move_back"]
const PE_TUS := [[KEY_W, "W"], [KEY_S, "S"], [KEY_A, "A"], [KEY_D, "D"], [KEY_SPACE, "ZIPLA"], [KEY_C, "ÇÖMEL"], [KEY_Q, "DÖN"]]

const Yazi := preload("res://scripts/yazi.gd")
const Ikon := preload("res://scripts/ikon.gd")
const BASILI := ["konus", "jump", "fart", "move_left", "move_right", "interact", "sec"]

var main
var _pad: Control
var _mod := ""                  # "", "oyun", "ders", "beden", "ptu"
var _btns: Array = []           # {id, txt, pos, r}
var _dok := {}
var _son := {}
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
	if main.state != "play" or main.menu.current != "" or main.chat_open or main.diary_open or main.cine_active or main.player == null or main.oy.tus_acik() or main.sonlar.acik:
		return ""
	if main.in_class:
		if main.pe_active:
			return "beden"
		match main.sinif.durum:
			"giris", "sinav": return "ders"
			"ptu": return "ptu"
			"kacis", "bahce": return "kacis"
		return "bos"
	return "dolap" if main.oy.dolap != null else "oyun"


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


func _ekle(id: String, txt: String, pos: Vector2, r: float, simge: String = "") -> void:
	_btns.append({"id": id, "txt": txt, "pos": pos, "r": r, "simge": simge})


func _yerlestir() -> void:
	_btns.clear()
	var w := _boyut.x
	var h := _boyut.y
	if _mod == "" or _mod == "bos":
		return
	_ekle("menu", "II", Vector2(w - 56, 52), 28)
	if main.online:
		_ekle("chat", "SOHBET", Vector2(w - 130, 52), 32)
		if int(main.cfg["sesli"]) == 1:
			_ekle("konus", "KONUŞ", Vector2(w - 90, h - 320), 40)
	match _mod:
		"oyun":
			_ekle("interact", "KULLAN", Vector2(w - 235, h - 205), 54, "el")
			_ekle("jump", "ZIPLA", Vector2(w - 88, h - 90), 52)
			_ekle("crouch", "EĞİL", Vector2(w - 205, h - 72), 44)
			_ekle("fart", "", Vector2(w - 90, h - 215), 42, "bulut")
			_ekle("flashlight", "FENER", Vector2(w - 185, h - 320), 38)
			_ekle("emote", "", Vector2(w - 320, h - 90), 36, "yildiz")
			var x := w - 215.0
			if main.online:
				x -= 80.0
			for e in [["sise", "sise"], ["pil", "pil"], ["hap", "hap"], ["su", "sise"]]:
				_ekle("canta_" + e[0], "AT" if e[0] == "sise" else "", Vector2(x, 52), 30, e[1])
				x -= 72.0
		"dolap":
			_ekle("jump", "NEFES", Vector2(w - 100, h - 100), 60)
			_ekle("interact", "ÇIK", Vector2(w - 250, h - 90), 48)
		"ders":
			_ekle("sec", "SEÇ", Vector2(w - 110, h - 110), 66)
			_ekle("jump", "TESLİM", Vector2(w - 265, h - 90), 52)
		"kacis":
			pass
		"beden":
			for k in PE_TUS.size():
				_ekle("pe%d" % k, PE_TUS[k][1], Vector2(w * 0.5 + (k - 3) * 135.0, h - 90), 58)
		"ptu":
			_ekle("move_left", "SOL", Vector2(120, h - 130), 72)
			_ekle("move_right", "SAĞ", Vector2(295, h - 130), 72)
			_ekle("interact", "KAÇ", Vector2(w - 110, h - 110), 62)


func _input(event) -> void:
	if main.oy != null and main.oy.emote.acik and event is InputEventScreenTouch and event.pressed:
		main.oy.emote.dokun(event.position)
		main._emote_bitir()
		get_viewport().set_input_as_handled()
		return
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
			if _dok.has(event.index):
				_son[event.index] = event.position
				if event.position.distance_to(_dok[event.index][0]) >= 22.0:
					_dok[event.index][1] = -9999      # sürükleme: geri dönse de dokunuş sayılmaz
			main.player.bak(event.relative, 2.0)


func _bas(i: int, p: Vector2) -> void:
	for b in _btns:
		if p.distance_to(b["pos"]) <= float(b["r"]) + 10.0:
			_touch[i] = b["id"]
			_dugme(str(b["id"]))
			return
	if not _mod in ["oyun", "kacis", "ders", "ptu"]:
		return
	if _mod in ["oyun", "kacis"] and p.x < _boyut.x * 0.45 and not _touch.values().has("stick"):
		_touch[i] = "stick"
		_stick0 = p
		_stick = Vector2.ZERO
	else:
		_touch[i] = "look"
		if _mod == "ders":
			_dok[i] = [p, Time.get_ticks_msec()]


func _dugme(id: String) -> void:
	match id:
		"menu":
			main.open_pause()
		"chat":
			main._open_chat()
		"flashlight":
			main.player.flash_on = not main.player.flash_on
		"emote":
			main.oy.emote.ac()
			main.player.bakis_kapali = true
		"canta_sise":
			main.oy.sise_at()
		"canta_su", "canta_hap", "canta_pil":
			main.oy.esya_kullan(id.substr(6))
		"crouch":
			_egil = not _egil
			if _egil:
				Input.action_press("crouch")
			else:
				Input.action_release("crouch")
		_:
			if id.begins_with("pe"):
				main.pe_dokun(int(PE_TUS[int(id.substr(2))][0]))
			else:
				Input.action_press(id)


func _birak(i: int) -> void:
	if not _touch.has(i):
		return
	var id := str(_touch[i])
	_touch.erase(i)
	if _dok.has(i):
		# kısa dokunuş: kağıttaki şıkkı işaretle; kaydırma: etrafa bak
		if _dok[i][0].distance_to(_son.get(i, _dok[i][0])) < 22.0 and Time.get_ticks_msec() - int(_dok[i][1]) < 450:
			main.sinif.dokun(_dok[i][0])
		_dok.erase(i)
		_son.erase(i)
	if id == "stick":
		_stick = Vector2.ZERO
		_yuru()
	elif id in BASILI:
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
	_dok.clear()
	_son.clear()
	_stick = Vector2.ZERO
	_egil = false
	for a in MOVES + BASILI + ["sprint", "crouch"]:
		Input.action_release(a)


func _ciz() -> void:
	var f := Yazi.govde(650)
	var basili := _touch.values()
	if _mod in ["oyun", "kacis"]:
		var aktif: bool = basili.has("stick")
		var c := _stick0 if aktif else Vector2(190, _boyut.y - 250)
		_pad.draw_circle(c, STICK_R, Color(0, 0, 0, 0.22), true, -1.0, true)
		_pad.draw_arc(c, STICK_R, 0.0, TAU, 48, Color(1, 1, 1, 0.3 if aktif else 0.15), 2.0, true)
		var u := _stick.limit_length(STICK_R * 1.35)
		var kos := _stick.length() > STICK_R * RUN_AT
		_pad.draw_circle(c + u, 38.0, Color(1.0, 0.5, 0.35, 0.5) if kos else Color(1, 1, 1, 0.3 if aktif else 0.14), true, -1.0, true)
	for b in _btns:
		var id: String = b["id"]
		var on: bool = basili.has(id) or (id == "crouch" and _egil)
		var r: float = b["r"]
		var p: Vector2 = b["pos"]
		var a := 0.85
		if id == "interact" and _mod == "oyun":
			a = 1.0 if main.oy.odaktaki != null else 0.25
		var adet := -1
		if id.begins_with("canta_"):
			adet = int(main.oy.canta.get(id.substr(6), 0))
			a = 0.9 if adet > 0 else 0.25
		var parla := on or (id == "interact" and a == 1.0)
		_pad.draw_circle(p, r, Color(1.0, 0.84, 0.32, 0.45) if parla else Color(0, 0, 0, 0.38), true, -1.0, true)
		_pad.draw_arc(p, r, 0.0, TAU, 40, Color(1, 1, 1, 0.3 * a), 1.6, true)
		var txt: String = Dil.t(b["txt"])
		if b["simge"] != "":
			Ikon.ciz(_pad, b["simge"], p - Vector2(0, 7 if txt != "" else 0), r * 0.42, Color(1, 1, 1, a))
			if txt != "":
				_pad.draw_string(f, p + Vector2(-r, r * 0.66), txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 11, Color(1, 1, 1, a))
		else:
			_pad.draw_string(f, p + Vector2(-r, 6), txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 15, Color(1, 1, 1, a))
		if adet >= 0:
			_pad.draw_string(f, p + Vector2(r - 14, r - 2), str(adet), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.84, 0.42, a))
