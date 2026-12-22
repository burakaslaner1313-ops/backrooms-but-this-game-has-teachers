extends RefCounted
## Başarım, belge ve son kartları: hepsi tek Control içinde çizilir.

const Dil := preload("res://scripts/dil.gd")
const Yazi := preload("res://scripts/yazi.gd")
const Ikon := preload("res://scripts/ikon.gd")
const ALTIN := Color(1.0, 0.84, 0.42)
const KREM := Color(0.96, 0.94, 0.88)


static func kutu(c: Color, kenar: Color, r: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = kenar
	s.set_border_width_all(1)
	s.set_corner_radius_all(r)
	return s


## oran < 0: ilerleme çubuğu yok
static func kart(boy: Vector2, simge: String, ad: String, alt: String, acik: bool, cb: Callable = Callable(), oran: float = -1.0, oran_yazi: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = boy
	for n in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	b.disabled = not cb.is_valid()
	if cb.is_valid():
		b.pressed.connect(cb)
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
	b.draw.connect(func() -> void:
		var uz := b.is_hovered() and not b.disabled
		var sz := b.size
		b.draw_style_box(kutu(Color(ALTIN, 0.16 if uz else 0.09) if acik else Color(1, 1, 1, 0.03), Color(ALTIN, 0.9 if uz else 0.35) if acik else Color(1, 1, 1, 0.07)), Rect2(Vector2.ZERO, sz))
		var m := Vector2(36, sz.y * 0.5)
		b.draw_circle(m, 22.0, Color(ALTIN, 0.95) if acik else Color(1, 1, 1, 0.06), true, -1.0, true)
		Ikon.ciz(b, simge if acik else "kilit", m, 12.5, Color(0.1, 0.08, 0.03) if acik else Color(1, 1, 1, 0.3))
		var f := Yazi.govde(650)
		var adx := Dil.t(ad)
		var altx := Dil.t(alt)
		var i := Yazi.govde(450)
		var w := sz.x - 82.0
		var uzun := i.get_string_size(altx, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > w
		var y := sz.y * 0.5 - (12.0 if uzun else 4.0) - (7.0 if oran >= 0.0 else 0.0)
		b.draw_string(f, Vector2(70, y), adx, HORIZONTAL_ALIGNMENT_LEFT, w, 16, KREM if acik else Color(KREM, 0.6))
		b.draw_multiline_string(i, Vector2(70, y + 18), altx, HORIZONTAL_ALIGNMENT_LEFT, w, 12, 2, Color(KREM, 0.65 if acik else 0.42))
		if oran >= 0.0:
			var yy := sz.y - 13.0
			b.draw_rect(Rect2(70, yy, w - 50, 4), Color(1, 1, 1, 0.12))
			b.draw_rect(Rect2(70, yy, (w - 50) * clampf(oran, 0.0, 1.0), 4), ALTIN)
			b.draw_string(i, Vector2(sz.x - 62, yy + 6), oran_yazi, HORIZONTAL_ALIGNMENT_RIGHT, 52, 11, Color(KREM, 0.6))
	)
	return b


static func izgara(p: Control, sutun: int, boy: Vector2) -> GridContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = boy
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var g := GridContainer.new()
	g.columns = sutun
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	sc.add_child(g)
	return g
