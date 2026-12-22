extends Control
## Hareket çarkı: B basılıyken açılır, fareyle (ya da 1-8) seçilir.

const Dil := preload("res://scripts/dil.gd")
const Yazi := preload("res://scripts/yazi.gd")
const Ikon := preload("res://scripts/ikon.gd")
const LISTE := [["salla", "El salla", "el"], ["onay", "Tamam", "kalkan"], ["isaret", "Şuraya bak", "goz"], ["zafer", "Zafer", "yildiz"],
	["alkis", "Alkışla", "zil"], ["sus", "Sessiz ol", "kilit"], ["yuzkapat", "Yüzünü kapat", "kafatasi"], ["dans", "Dans et", "kos"]]

var secili := -1
var _g := 0.0
var _v := Vector2.ZERO
var acik := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func ac() -> void:
	acik = true
	visible = true
	secili = -1
	_v = Vector2.ZERO


func kapat() -> String:
	acik = false
	return "" if secili < 0 else str(LISTE[secili][0])


func oynat(rel: Vector2) -> void:
	_v = (_v + rel).limit_length(120.0)
	if _v.length() > 28.0:
		secili = posmod(roundi((_v.angle() + PI * 0.5) / (TAU / LISTE.size())), LISTE.size())


func dokun(p: Vector2) -> void:
	var d := p - size * 0.5
	if d.length() > 50.0:
		secili = posmod(roundi((d.angle() + PI * 0.5) / (TAU / LISTE.size())), LISTE.size())


func _process(delta: float) -> void:
	_g = move_toward(_g, 1.0 if acik else 0.0, delta * 7.0)
	if _g <= 0.0 and not acik:
		visible = false
	if visible:
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var e := ease(_g, 0.3)
	draw_circle(c, 232.0 * e, Color(0.02, 0.018, 0.012, 0.55 * _g), true, -1.0, true)
	var n := LISTE.size()
	for i in n:
		var a := i * TAU / n - PI * 0.5
		var s := i == secili
		var ic := 92.0 * e
		var dis := (218.0 if s else 206.0) * e
		var pts := PackedVector2Array()
		var bos := 0.025
		for k in 13:
			pts.append(c + Vector2.from_angle(a - TAU / n * 0.5 + bos + (TAU / n - bos * 2.0) * k / 12.0) * dis)
		for k in 13:
			pts.append(c + Vector2.from_angle(a + TAU / n * 0.5 - bos * 2.0 - (TAU / n - bos * 4.0) * k / 12.0) * ic)
		draw_colored_polygon(pts, Color(1.0, 0.84, 0.42, 0.9 * _g) if s else Color(0.13, 0.12, 0.09, 0.85 * _g))
		var m := c + Vector2.from_angle(a) * 152.0 * e
		var r := Color(0.1, 0.08, 0.04) if s else Color(0.96, 0.94, 0.88)
		Ikon.ciz(self, LISTE[i][2], m + Vector2(0, -12), 17.0, Color(r, _g))
		draw_string(Yazi.govde(600), m + Vector2(-52, 24), Dil.t(LISTE[i][1]), HORIZONTAL_ALIGNMENT_CENTER, 104, 13, Color(r, _g))
	draw_string(Yazi.baslik(2), c + Vector2(-80, 9), Dil.t("HAREKET"), HORIZONTAL_ALIGNMENT_CENTER, 160, 26, Color(0.96, 0.94, 0.88, _g))
