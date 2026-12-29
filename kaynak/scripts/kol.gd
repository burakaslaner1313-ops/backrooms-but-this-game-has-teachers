extends Node
## Oyun kolu: sağ çubukla bakış, menülerde odak, ekranda kol tuşu adları.

const AD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_BACK: "SELECT", JOY_BUTTON_START: "START"}
const TUS := {"jump": JOY_BUTTON_A, "crouch": JOY_BUTTON_B, "interact": JOY_BUTTON_X, "flashlight": JOY_BUTTON_Y, "fart": JOY_BUTTON_LEFT_SHOULDER, "throw": JOY_BUTTON_RIGHT_SHOULDER,
	"sprint": JOY_BUTTON_LEFT_STICK, "emote": JOY_BUTTON_RIGHT_STICK, "item1": JOY_BUTTON_DPAD_UP, "item2": JOY_BUTTON_DPAD_LEFT, "item3": JOY_BUTTON_DPAD_RIGHT, "konus": JOY_BUTTON_DPAD_DOWN}
const CUBUK := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0], "sec": [JOY_AXIS_TRIGGER_RIGHT, 1.0]}

var main
var etkin := false              # son girdi koldan mı geldi


## Eylemlere kol olaylarını ekler; klavye değişse de bunlar kalır
static func olaylar(a: String) -> Array:
	var o: Array = []
	if TUS.has(a):
		var e := InputEventJoypadButton.new()
		e.button_index = TUS[a]
		o.append(e)
	if CUBUK.has(a):
		var m := InputEventJoypadMotion.new()
		m.axis = CUBUK[a][0]
		m.axis_value = CUBUK[a][1]
		o.append(m)
	return o


static func ad(a: String) -> String:
	if TUS.has(a):
		return AD[TUS[a]]
	return "RT" if a == "sec" else "L"


func _input(ev: InputEvent) -> void:
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.35):
		etkin = true
	elif ev is InputEventKey or ev is InputEventMouseButton or (ev is InputEventMouseMotion and ev.relative.length() > 3.0):
		etkin = false
	if not etkin or not (ev is InputEventJoypadButton) or not ev.pressed:
		return
	if ev.button_index == JOY_BUTTON_START and main.state == "play" and not main.diary_open and not main.cine_active:
		if main.menu.current == "":
			main.open_pause()
		elif main.menu.current == "pause":
			main.close_pause()
		get_viewport().set_input_as_handled()
	elif get_viewport().gui_get_focus_owner() == null or not get_viewport().gui_get_focus_owner().is_visible_in_tree():
		# menü ya da tuş takımı açıksa ilk düğmeye odaklan
		var kok: Node = main.oy._tus_panel if main.oy.tus_acik() else (main.menu if main.menu.current != "" else (main.sonlar if main.sonlar.acik else null))
		if kok != null:
			for b in kok.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and not b.disabled:
					b.focus_mode = Control.FOCUS_ALL
					b.grab_focus()
					break


func _process(delta: float) -> void:
	if not etkin or main.player == null or not is_instance_valid(main.player) or main.state != "play":
		return
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var u := v.length()
	if u < 0.15:
		return
	v = v / u * pow((minf(u, 1.0) - 0.15) / 0.85, 1.7)
	if main.oy.emote.acik:
		main.oy.emote.oynat(v * delta * 900.0)
	elif main.menu.current == "":
		# kağıda yakınken yavaşlar: şık seçmek kolaylaşsın
		var yavas := 0.45 if main.in_class and main.sinif.durum == "sinav" else 1.0
		main.player.bak(v * Vector2(1150.0, 800.0) * delta * yavas)
