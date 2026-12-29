extends Control
## Oyun içi gösterge paneli: tek Control üstüne çizilir.

const Dil := preload("res://scripts/dil.gd")
const Ikon := preload("res://scripts/ikon.gd")
const Yazi := preload("res://scripts/yazi.gd")
const ALTIN := Color(1.0, 0.84, 0.42)
const KREM := Color(0.96, 0.94, 0.88)
const KOYU := Color(0.03, 0.028, 0.022, 0.62)

var main
var oy                      # oynanis.gd
var _v := {}                # yumuşatılmış değerler
var _t := 0.0
var _panel := StyleBoxFlat.new()
var _parla := {}            # simge -> kalan parlama süresi


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.bg_color = KOYU
	_panel.set_corner_radius_all(14)
	_panel.border_color = Color(1, 1, 1, 0.07)
	_panel.set_border_width_all(1)


var _ciz_t := 0.0


func parlat(ad: String) -> void:
	_parla[ad] = 1.0


func _process(delta: float) -> void:
	_t += delta
	if main != null and main.player != null:
		_ogret(delta)
	for k in _parla.keys():
		_parla[k] = maxf(_parla[k] - delta, 0.0)
	_ciz_t -= delta
	if _ciz_t <= 0.0 and is_visible_in_tree():
		_ciz_t = 0.03       # saniyede ~30 çizim göstergeye yeter
		queue_redraw()


func _yum(k: String, hedef: float) -> float:
	_v[k] = lerpf(float(_v.get(k, hedef)), hedef, minf(1.0, maxf(get_process_delta_time(), 0.03) * 8.0))
	return _v[k]


func _yaz(f: Font, p: Vector2, t: String, boy: int, c: Color, hiza: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	t = Dil.t(t)
	draw_string(f, p + Vector2(0, 1.5), t, hiza, w, boy, Color(0, 0, 0, 0.6 * c.a))
	draw_string(f, p, t, hiza, w, boy, c)


## Halka gösterge: simge + çevresinde dolan yay
func _halka(m: Vector2, r: float, ad: String, simge: String, v: float, renk: Color, uyari: bool) -> void:
	var k := _yum(ad, clampf(v, 0.0, 1.0))
	var nabiz := (0.5 + 0.5 * sin(_t * 7.0)) if uyari else 0.0
	draw_circle(m, r, KOYU, true, -1.0, true)
	draw_arc(m, r - 3.0, 0, TAU, 48, Color(1, 1, 1, 0.09), 4.0, true)
	var c := renk.lerp(Color(1.0, 0.28, 0.2), nabiz)
	if k > 0.004:
		draw_arc(m, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * k, 64, c, 4.0, true)
	Ikon.ciz(self, simge, m, r * 0.42, c.lerp(KREM, 0.35) if not uyari else c)


func _draw() -> void:
	if main == null or main.player == null or not is_instance_valid(main.player) or oy == null:
		return
	var p = main.player
	var sz := size
	var f := Yazi.govde(600)
	var ince := Yazi.govde(450)
	var b := Yazi.baslik(2)
	# ---------------- sol üst: katman + görev
	var satir: String = oy.gorev_yazi()
	var alt: String = oy.gorev_alt()
	var w := maxf(f.get_string_size(Dil.t(satir), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, ince.get_string_size(Dil.t(alt), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	draw_rect(Rect2(28, 30, 3, 74), ALTIN)
	_yaz(b, Vector2(42, 54), "KATMAN " + main.level_name(), 30, KREM)
	_yaz(ince, Vector2(43, 72), Dil.t(str(main.world.theme_name)).to_upper().replace("I", "I"), 12, Color(ALTIN, 0.85))
	var x := 43.0
	if main.max_lives > 0:
		var can := clampi(int(main.lives.get(main.my_id, main.max_lives)), 0, 5)
		for i in main.max_lives:
			Ikon.ciz(self, "kalp", Vector2(x + 7 + i * 20, 91), 8.0, Color(0.92, 0.22, 0.2) if i < can else Color(1, 1, 1, 0.16))
	if satir != "":
		var y := 122.0
		draw_style_box(_panel, Rect2(28, y, w + 62, 54))
		Ikon.ciz(self, oy.gorev_simge(), Vector2(51, y + 27), 12.0, ALTIN)
		_yaz(f, Vector2(74, y + 24), satir, 17, KREM)
		_yaz(ince, Vector2(74, y + 42), alt, 13, Color(KREM, 0.62))
	# ---------------- sol alt: halkalar
	var r := 27.0
	var y0 := sz.y - 62.0
	var gs := [
		["enerji", "enerji", p.stamina / 100.0, Color(0.98, 0.86, 0.45), p.exhausted],
		["akil", "beyin", oy.akil / 100.0, Color(0.72, 0.62, 0.95), oy.akil < 25.0],
		["pil", "pil", p.battery / 100.0, Color(0.5, 0.85, 1.0), p.battery < 15.0],
		["gaz", "bulut", 1.0 - p.fart_cd / 10.0, Color(0.62, 0.78, 0.35), false],
	]
	for i in gs.size():
		var g: Array = gs[i]
		_halka(Vector2(56 + i * 66, y0), r, g[0], g[1], g[2], g[3], g[4])
		_yaz(ince, Vector2(56 + i * 66 - 33, y0 + 43), ["ENERJİ", "AKIL", "FENER", "GAZ"][i], 10, Color(KREM, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 66)
	# ---------------- sağ alt: çanta
	if not main.mobil:
		_canta(sz, f, ince)
	# ---------------- orta: nişangâh + etkileşim
	var c := sz * 0.5
	var e = oy.odaktaki
	if e == null:
		draw_circle(c, 2.0, Color(1, 1, 1, 0.45), true, -1.0, true)
	else:
		draw_arc(c, 9.0, 0, TAU, 32, Color(1, 1, 1, 0.55), 1.6, true)
		draw_circle(c, 2.2, ALTIN, true, -1.0, true)
		if e.tut > 0.0 and e.ilerleme > 0.0:
			draw_arc(c, 17.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(e.ilerleme / e.tut, 0, 1), 48, ALTIN, 4.0, true)
		var t: String = Dil.t(e.metin()) + (Dil.t("  (basılı tut)") if e.tut > 0.0 else "")
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var tx := c.x - (tw + 38.0) * 0.5
		_tus(Vector2(tx, c.y + 34), "" if main.mobil else main.tus("interact"), f)
		_yaz(f, Vector2(tx + 36, c.y + 53), t, 17, KREM)
	_ders_ciz(sz, f)
	_ses_ciz(sz, f)
	# ---------------- dolapta: nefes
	if oy.dolap != null:
		var bw := 260.0
		draw_style_box(_panel, Rect2(c.x - bw * 0.5 - 14, sz.y - 150, bw + 28, 58))
		_yaz(f, Vector2(c.x - bw * 0.5, sz.y - 126), "Nefesini tut: %s    ·    Çık: %s" % (["NEFES", "KULLAN"] if main.mobil else [main.tus("jump"), main.tus("interact")]), 14, KREM, HORIZONTAL_ALIGNMENT_CENTER, bw)
		draw_rect(Rect2(c.x - bw * 0.5, sz.y - 112, bw, 6), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(c.x - bw * 0.5, sz.y - 112, bw * oy.nefes, 6), Color(0.6, 0.85, 1.0) if oy.nefes > 0.25 else Color(1, 0.35, 0.25))
		if oy.supheli > 0.02:
			Ikon.ciz(self, "goz", Vector2(c.x, sz.y - 176), 18.0, Color(1.0, 0.3, 0.2, clampf(oy.supheli * 1.4, 0.2, 1.0)))


## Sesli sohbet: kendi mikrofonum ve o an konuşan arkadaşlar
func _ses_ciz(sz: Vector2, f: Font) -> void:
	if main.ses == null or not main.ses.acik():
		return
	var y := 190.0
	if main.ses.konusuyor:
		draw_circle(Vector2(44, y), 9.0 + minf(main.ses.seviye * 60.0, 9.0), Color(0.4, 0.9, 0.45, 0.35), true, -1.0, true)
		draw_circle(Vector2(44, y), 7.0, Color(0.4, 0.9, 0.45), true, -1.0, true)
		_yaz(f, Vector2(66, y + 5), "Konuşuyorsun", 14, KREM)
		y += 28.0
	for id in main.puppets:
		var k: bool = main.ses.konusan(id)
		var e: Label3D = main.puppets[id].etiket
		if e != null:
			e.modulate = Color(0.5, 1.0, 0.55) if k else Color(1, 0.97, 0.85)
		if k:
			draw_circle(Vector2(44, y), 6.0, Color(0.4, 0.9, 0.45), true, -1.0, true)
			_yaz(f, Vector2(66, y + 5), str(main.puppets[id].player_name), 14, KREM)
			y += 24.0


func _tus(p: Vector2, t: String, f: Font) -> void:
	draw_style_box(_kapak(), Rect2(p, Vector2(28, 28)))
	draw_string(f, p + Vector2(0, 20), t, HORIZONTAL_ALIGNMENT_CENTER, 28, 16 if t.length() < 3 else 9, Color(0.1, 0.09, 0.07))


var _k: StyleBoxFlat
func _kapak() -> StyleBoxFlat:
	if _k == null:
		_k = StyleBoxFlat.new()
		_k.bg_color = Color(0.95, 0.92, 0.84)
		_k.set_corner_radius_all(6)
		_k.border_color = Color(0.55, 0.5, 0.4)
		_k.border_width_bottom = 3
	return _k


func _canta(sz: Vector2, f: Font, ince: Font) -> void:
	var d := [["su", "sise", main.tus("item1")], ["hap", "hap", main.tus("item2")], ["pil", "pil", main.tus("item3")], ["sise", "sise", main.tus("throw")]]
	for i in d.size():
		var n := int(oy.canta.get(d[i][0], 0))
		var rc := Rect2(sz.x - 34 - (d.size() - i) * 66, sz.y - 92, 58, 58)
		draw_style_box(_panel, rc)
		var pr: float = _parla.get(d[i][0], 0.0)
		if pr > 0.0:
			draw_rect(rc.grow(-1), Color(ALTIN, pr * 0.5), false, 3.0)
		var renk: Color = [Color(0.95, 0.9, 0.75), Color(0.8, 0.7, 1.0), Color(0.5, 0.85, 1.0), Color(0.55, 0.75, 0.5)][i]
		Ikon.ciz(self, d[i][1], rc.get_center() + Vector2(0, -2), 15.0, renk if n > 0 else Color(1, 1, 1, 0.13))
		draw_string(f, rc.position + Vector2(0, 53), str(n), HORIZONTAL_ALIGNMENT_RIGHT, 51, 14, KREM if n > 0 else Color(1, 1, 1, 0.25))
		draw_string(ince, rc.position + Vector2(8, 16), d[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(KREM, 0.55))
		_yaz(ince, Vector2(rc.position.x, sz.y - 18), ["SU", "HAP", "PİL", "AT"][i], 10, Color(KREM, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 58)


## İlk oyunda tuşları sırayla öğretir; her adım yapılınca ya da süresi dolunca sonrakine geçer
const DERS := [["move_forward", "Yürü"], ["sprint", "Basılı tut: koş (ses çıkarır)"], ["flashlight", "El fenerini aç / kapat"], ["crouch", "Eğil: seni duyamazlar"], ["interact", "Çekmecelere bak ve karıştır"], ["emote", "Basılı tut: el hareketleri"]]
var _ders := 0
var _ders_t := 0.0
var _ders_a := 0.0


func _ogret(delta: float) -> void:
	if bool(main.cfg["ogrendi"]) or main.online or main.level != 1 or main.state != "play" or main.cine_active or main.in_class or main.elapsed < 6.0:
		_ders_a = 0.0
		return
	if _ders >= DERS.size():
		main.cfg["ogrendi"] = true
		main.save_settings()
		return
	_ders_t += delta
	_ders_a = minf(_ders_a + delta * 3.0, 1.0)
	if (_ders_t > 1.2 and Input.is_action_pressed(DERS[_ders][0])) or _ders_t > 16.0:
		_ders += 1
		_ders_t = 0.0
		_ders_a = 0.0


func _ders_ciz(sz: Vector2, f: Font) -> void:
	if _ders_a <= 0.0 or _ders >= DERS.size():
		return
	var t := Dil.t(DERS[_ders][1])
	var tus: String = "" if main.mobil else main.tus(DERS[_ders][0])
	var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var kw := maxf(f.get_string_size(tus, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0, 34.0) if tus != "" else 0.0
	var w := tw + kw + 46.0
	var x := (sz.x - w) * 0.5
	var y := sz.y * 0.63
	draw_style_box(_panel, Rect2(x, y, w, 50))
	if tus != "":
		draw_rect(Rect2(x + 14, y + 10, kw, 30), Color(KREM, _ders_a))
		draw_string(f, Vector2(x + 14, y + 31), tus, HORIZONTAL_ALIGNMENT_CENTER, kw, 16, Color(0.1, 0.09, 0.07))
	_yaz(f, Vector2(x + kw + 26, y + 32), t, 18, Color(KREM, _ders_a))
