extends CanvasLayer
## Tüm menüler: modern ana menü, ayarlar, çok oyunculu, lobi (sohbetli),
## duraklatma, sonuç ve bilgi kutusu.

const ACCENT := Color(1.0, 0.84, 0.32)
const TEXT := Color(0.96, 0.94, 0.88)
const MUTED := Color(0.75, 0.72, 0.64)
const VERSION := "v5.0"
const Story := preload("res://scripts/story.gd")
const Teacher := preload("res://scripts/teacher.gd")
const RED := Color(0.85, 0.12, 0.1)

var main
var current := ""
var panels := {}
var backdrop: ColorRect
var theme_res: Theme
var font_ui: SystemFont
var font_bold: SystemFont

var title_label: Label
var info_label: Label
var name_label: Label
var found_list: ItemList
var ip_edit: LineEdit
var lobby_list: ItemList
var lobby_info: Label
var lobby_start: Button
var lobby_wait: Label
var lobby_chat: RichTextLabel
var lobby_chat_edit: LineEdit
var lobby_fw: Button
var results_label: Label
var results_restart: Button
var results_wait: Label
var status_label: Label
var status_btn: Button
var pause_title: Label
var pause_info: Label
var continue_btn: Button
var journal_btn: Button
var tip_label: Label
var rec_dot: Panel
var rec_time: Label
var title_bar: ColorRect
var journal_count: Label
var journal_btns: Array = []
var file_btns: Array = []
var ach_btn: Button
var slot_btns: Array = []
var slot_title: Label
var slot_hint: Label
var slots_new := true
var ach_list: VBoxContainer
var ach_count: Label
var page_title: Label
var page_sub: Label
var page_body: Label
var _page_tw: Tween
var s_cine: CheckButton
var _tip_t := 0.0
var _tip_i := 0
var _rec_t := 0.0
var font_hand: SystemFont

var s_name: LineEdit
var s_sens: HSlider
var s_fov: HSlider
var s_vol: HSlider
var s_bright: HSlider
var s_quality: OptionButton
var s_full: CheckButton
var s_vsync: CheckButton
var s_chasers: SpinBox
var s_diff: OptionButton
var s_map: OptionButton
var s_lives: OptionButton
var s_mode: OptionButton
var s_fps: CheckButton
var s_look: OptionButton
var lobby_mode: OptionButton

var _settings_back := "main"
var _status_back := "main"
var _found_ips: Array = []


func _ready() -> void:
	layer = 10
	font_ui = SystemFont.new()
	font_ui.font_names = PackedStringArray(["Segoe UI", "Helvetica Neue", "Arial", "Sans-Serif"])
	font_bold = SystemFont.new()
	font_bold.font_names = PackedStringArray(["Segoe UI Black", "Segoe UI", "Arial Black", "Arial", "Sans-Serif"])
	font_bold.font_weight = 800
	font_hand = SystemFont.new()
	font_hand.font_names = PackedStringArray(["Segoe Print", "Ink Free", "Comic Sans MS", "Segoe UI"])
	theme_res = _make_theme()
	backdrop = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0, 0, 0, 0.4)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_build_main()
	_build_settings()
	_build_multi()
	_build_lobby()
	_build_mode()
	_build_journal()
	_build_slots()
	_build_ach()
	_build_page()
	_build_pause()
	_build_results()
	_build_status()
	show_panel("main")


# ---------------------------------------------------------------- stil

func _flat(bg: Color, radius: int = 8, margin: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.content_margin_left = margin + 6.0
	sb.content_margin_right = margin + 6.0
	return sb


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font_ui
	t.default_font_size = 19
	var n := _btn3d(Color(0.17, 0.15, 0.08), Color(0.07, 0.06, 0.03), 5, 0)
	var h := _btn3d(Color(0.34, 0.28, 0.1), Color(0.55, 0.4, 0.06), 5, 0)
	var p := _btn3d(Color(0.5, 0.42, 0.14), Color(0.55, 0.4, 0.06), 1, 4)
	for sbx in [n, h, p]:
		sbx.content_margin_left = 14
		sbx.content_margin_right = 14
	var d := _flat(Color(1, 1, 1, 0.03))
	for type_name in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", type_name, n)
		t.set_stylebox("hover", type_name, h)
		t.set_stylebox("pressed", type_name, p)
		t.set_stylebox("disabled", type_name, d)
		t.set_stylebox("focus", type_name, StyleBoxEmpty.new())
		t.set_color("font_color", type_name, TEXT)
		t.set_color("font_hover_color", type_name, Color(1, 1, 1))
		t.set_color("font_pressed_color", type_name, Color(1, 1, 1))
	t.set_color("font_color", "Label", TEXT)
	var le := _flat(Color(0, 0, 0, 0.45), 6, 7)
	le.border_color = Color(1, 1, 1, 0.15)
	le.set_border_width_all(1)
	var lef: StyleBoxFlat = le.duplicate()
	lef.border_color = ACCENT
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", lef)
	t.set_stylebox("panel", "ItemList", le)
	t.set_stylebox("normal", "RichTextLabel", le)
	t.set_color("font_selected_color", "ItemList", Color(0, 0, 0))
	t.set_stylebox("selected", "ItemList", _flat(ACCENT, 4, 4))
	t.set_stylebox("selected_focus", "ItemList", _flat(ACCENT, 4, 4))
	var grab := _flat(ACCENT, 8, 0)
	t.set_stylebox("slider", "HSlider", _flat(Color(1, 1, 1, 0.15), 4, 2))
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	return t


func _make_panel(panel_name: String, min_w: float) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.theme = theme_res
	add_child(cc)
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.045, 0.94)
	sb.border_color = Color(1.0, 0.84, 0.32, 0.35)
	sb.border_width_top = 3
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(min_w, 0)
	cc.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	cc.visible = false
	panels[panel_name] = cc
	return vb


func _lbl(parent: Control, text: String, size: int = 19, center: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _title(parent: Control, text: String) -> Label:
	var l := _lbl(parent, text, 30)
	l.add_theme_font_override("font", font_bold)
	l.add_theme_color_override("font_color", ACCENT)
	return l


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _row(grid: GridContainer, text: String, ctrl: Control) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", MUTED)
	grid.add_child(l)
	ctrl.custom_minimum_size.x = maxf(ctrl.custom_minimum_size.x, 230.0)
	grid.add_child(ctrl)


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 10)
	return g


func _slider(minv: float, maxv: float, step: float, key: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = minv
	s.max_value = maxv
	s.step = step
	s.custom_minimum_size = Vector2(230, 28)
	s.value_changed.connect(func(v: float) -> void:
		main.cfg[key] = v
		main.apply_settings()
	)
	return s


func _option(items: Array, key: String) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.item_selected.connect(func(i: int) -> void:
		main.cfg[key] = i
		main.apply_settings()
	)
	return o


func _check(key: String) -> CheckButton:
	var c := CheckButton.new()
	c.toggled.connect(func(on: bool) -> void:
		main.cfg[key] = on
		main.apply_settings()
	)
	return c


# ---------------------------------------------------------------- ana menü (modern)

func _menu_btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 60)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", _btn3d(Color(0.17, 0.15, 0.08), Color(0.07, 0.06, 0.03), 7, 0))
	b.add_theme_stylebox_override("hover", _btn3d(Color(0.36, 0.3, 0.1), Color(0.55, 0.4, 0.06), 7, 0))
	b.add_theme_stylebox_override("pressed", _btn3d(Color(0.5, 0.42, 0.14), Color(0.55, 0.4, 0.06), 2, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.pressed.connect(cb)
	parent.add_child(b)
	_hover_anim(b)
	return b


## 3 boyutlu tuş görünümü: alt kenar kalın (tuşun yüksekliği), gölge, basınca içeri çöker.
func _btn3d(bg: Color, edge: Color, depth: int, press_shift: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.border_width_bottom = depth
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 24
	sb.content_margin_right = 18
	sb.content_margin_top = 8 + press_shift
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 6 - press_shift)
	sb.anti_aliasing = true
	return sb


func _hover_anim(b: Button) -> void:
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
	)
	b.mouse_exited.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1)
	)


func _build_main() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_res
	add_child(root)
	root.visible = false
	panels["main"] = root

	# Soldan sağa kararan geçiş: arkada dolaşan kamera görünür kalır
	var grad := Gradient.new()
	grad.set_color(0, Color(0.015, 0.013, 0.01, 0.97))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	grad.add_point(0.42, Color(0.02, 0.018, 0.012, 0.86))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 4
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 920
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	# altta hafif karartma
	var vgrad := Gradient.new()
	vgrad.set_color(0, Color(0, 0, 0, 0.0))
	vgrad.set_color(1, Color(0, 0, 0, 0.75))
	var vgt := GradientTexture2D.new()
	vgt.gradient = vgrad
	vgt.width = 4
	vgt.height = 128
	vgt.fill_from = Vector2(0, 0)
	vgt.fill_to = Vector2(0, 1)
	var vshade := TextureRect.new()
	vshade.texture = vgt
	vshade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	vshade.offset_top = -220
	vshade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vshade.stretch_mode = TextureRect.STRETCH_SCALE
	vshade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vshade)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_right = 480
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 58)
	margin.add_theme_constant_override("margin_bottom", 34)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	margin.add_child(vb)

	var tag := _lbl(vb, "KATMAN 1  →  ???", 14)
	tag.add_theme_color_override("font_color", ACCENT)
	var spaced := FontVariation.new()
	spaced.base_font = font_bold
	spaced.spacing_glyph = 10
	var the := _lbl(vb, "THE", 20)
	the.add_theme_font_override("font", spaced)
	the.add_theme_color_override("font_color", Color(1, 0.97, 0.88, 0.75))
	title_label = Label.new()
	title_label.text = "BACKROOMS"
	var spaced2 := FontVariation.new()
	spaced2.base_font = font_bold
	spaced2.spacing_glyph = 3
	title_label.add_theme_font_override("font", spaced2)
	title_label.add_theme_font_size_override("font_size", 60)
	title_label.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	title_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.8, 0.3, 0.25))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 0)
	title_label.add_theme_constant_override("shadow_outline_size", 14)
	vb.add_child(title_label)
	title_bar = ColorRect.new()
	title_bar.color = ACCENT
	title_bar.custom_minimum_size = Vector2(0, 4)
	title_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(title_bar)
	var sub := _lbl(vb, "Sonsuz sarı odalar. Kayıp bir kız. Bir kapı.", 16)
	sub.add_theme_color_override("font_color", MUTED)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	vb.add_child(sp)

	continue_btn = _menu_btn(vb, "Devam Et", func() -> void: open_slots(false))
	_menu_btn(vb, "Yeni Oyun", func() -> void: open_slots(true))
	_menu_btn(vb, "Çok Oyunculu", func() -> void:
		show_panel("multi")
		main.start_discovery()
	)
	journal_btn = _menu_btn(vb, "Elif'in Günlüğü", func() -> void: open_journal())
	ach_btn = _menu_btn(vb, "Başarımlar", func() -> void: open_ach())
	_menu_btn(vb, "Ayarlar", func() -> void: open_settings("main"))
	_menu_btn(vb, "Çıkış", func() -> void: get_tree().quit())
	for ch in vb.get_children():
		if ch is Button:
			var mb: Button = ch
			mb.custom_minimum_size.y = 42
			mb.add_theme_font_size_override("font_size", 21)

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(fill)

	tip_label = _lbl(vb, "", 14)
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_label.custom_minimum_size = Vector2(380, 0)
	tip_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6, 0.85))

	# Sağ alt: oyuncu adı, ağ bilgisi, sürüm
	var info_box := VBoxContainer.new()
	info_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	info_box.offset_left = -440
	info_box.offset_right = -36
	info_box.offset_top = -24
	info_box.offset_bottom = -24
	info_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_box.alignment = BoxContainer.ALIGNMENT_END
	info_box.add_theme_constant_override("separation", 2)
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(info_box)
	name_label = _lbl(info_box, "", 15)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_label.add_theme_color_override("font_color", ACCENT)
	info_label = _lbl(info_box, "", 13)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(404, 0)
	info_label.add_theme_color_override("font_color", MUTED)
	var ver := _lbl(info_box, VERSION, 12)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.3))

	# Sağda: KAYIP afişi
	_build_missing_poster(root)

	# Sağ üstte: kamera kaydı göstergesi
	var rec := HBoxContainer.new()
	rec.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rec.offset_left = -230
	rec.offset_right = -36
	rec.offset_top = 30
	rec.offset_bottom = 56
	rec.alignment = BoxContainer.ALIGNMENT_END
	rec.add_theme_constant_override("separation", 8)
	rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rec)
	rec_dot = Panel.new()
	rec_dot.custom_minimum_size = Vector2(14, 14)
	rec_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = RED
	dsb.set_corner_radius_all(7)
	rec_dot.add_theme_stylebox_override("panel", dsb)
	rec.add_child(rec_dot)
	var rl := _lbl(rec, "KAYIT", 18)
	rl.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	rec_time = Label.new()
	rec_time.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rec_time.offset_left = -300
	rec_time.offset_right = -36
	rec_time.offset_top = 58
	rec_time.offset_bottom = 82
	rec_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "Monospace"])
	rec_time.add_theme_font_override("font", mono)
	rec_time.add_theme_font_size_override("font_size", 16)
	rec_time.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	rec_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rec_time)


## Duvara iğnelenmiş kayıp ilanı (hikayenin ilk ipucu)
func _build_missing_poster(root: Control) -> void:
	var poster := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.92, 0.9, 0.82)
	psb.set_content_margin_all(18)
	psb.shadow_color = Color(0, 0, 0, 0.6)
	psb.shadow_size = 16
	psb.shadow_offset = Vector2(5, 7)
	poster.add_theme_stylebox_override("panel", psb)
	poster.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	poster.offset_left = -380
	poster.offset_right = -100
	poster.offset_top = -230
	poster.offset_bottom = 230
	poster.rotation = deg_to_rad(2.5)
	poster.pivot_offset = Vector2(140, 230)
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(poster)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	poster.add_child(pv)
	var head := _lbl(pv, "KAYIP", 50, true)
	head.add_theme_font_override("font", font_bold)
	head.add_theme_color_override("font_color", RED)
	var photo := PanelContainer.new()
	var phs := StyleBoxFlat.new()
	phs.bg_color = Color(0.2, 0.19, 0.18)
	phs.border_color = Color(0.1, 0.1, 0.1)
	phs.set_border_width_all(2)
	photo.add_theme_stylebox_override("panel", phs)
	photo.custom_minimum_size = Vector2(150, 160)
	photo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(photo)
	var q := Label.new()
	q.text = "?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q.add_theme_font_override("font", font_bold)
	q.add_theme_font_size_override("font_size", 64)
	q.add_theme_color_override("font_color", Color(0.45, 0.43, 0.4))
	photo.add_child(q)
	var nm := _lbl(pv, "ELİF Y.  (17)", 24, true)
	nm.add_theme_font_override("font", font_bold)
	nm.add_theme_color_override("font_color", Color(0.12, 0.11, 0.1))
	var det := _lbl(pv, "3 yıl önce bu okulda kayboldu.\nEn son arka koridorda görüldü.", 15, true)
	det.add_theme_color_override("font_color", Color(0.2, 0.19, 0.17))
	var foot := _lbl(pv, "Görenlerin aramasını rica ederiz.", 13, true)
	foot.add_theme_color_override("font_color", Color(0.35, 0.33, 0.3))
	var strips := HBoxContainer.new()
	strips.add_theme_constant_override("separation", 3)
	strips.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(strips)
	for k in 7:
		var st := Panel.new()
		st.custom_minimum_size = Vector2(28, 40)
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0.9, 0.88, 0.8)
		ssb.border_color = Color(0.6, 0.58, 0.52)
		ssb.border_width_left = 1
		ssb.border_width_right = 1
		ssb.border_width_top = 1
		st.add_theme_stylebox_override("panel", ssb)
		if k == 2:
			st.modulate.a = 0.0   # biri koparılmış
		strips.add_child(st)
	var pin := Panel.new()
	var pin_sb := StyleBoxFlat.new()
	pin_sb.bg_color = RED
	pin_sb.set_corner_radius_all(9)
	pin.add_theme_stylebox_override("panel", pin_sb)
	pin.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	pin.offset_left = -249
	pin.offset_right = -231
	pin.offset_top = -244
	pin.offset_bottom = -226
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pin)


# ---------------------------------------------------------------- ayarlar

func _build_settings() -> void:
	var vb := _make_panel("settings", 980)
	_title(vb, "AYARLAR")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 40)
	vb.add_child(hb)

	var left := VBoxContainer.new()
	hb.add_child(left)
	var lt := _lbl(left, "GÖRÜNTÜ VE KONTROL", 14)
	lt.add_theme_color_override("font_color", ACCENT)
	var g := _grid()
	left.add_child(g)
	s_name = LineEdit.new()
	s_name.max_length = 16
	s_name.text_changed.connect(func(t: String) -> void:
		main.cfg["name"] = t
		refresh_name()
	)
	_row(g, "Oyuncu adı", s_name)
	s_sens = _slider(0.2, 3.0, 0.05, "sens")
	_row(g, "Fare hassasiyeti", s_sens)
	s_fov = _slider(60, 110, 1, "fov")
	_row(g, "Görüş açısı (FOV)", s_fov)
	s_vol = _slider(0.0, 1.0, 0.01, "volume")
	_row(g, "Ses seviyesi", s_vol)
	s_bright = _slider(0.6, 2.0, 0.05, "bright")
	_row(g, "Parlaklık", s_bright)
	s_quality = _option(["Düşük", "Orta", "Yüksek"], "quality")
	_row(g, "Grafik kalitesi", s_quality)
	s_full = _check("fullscreen")
	_row(g, "Tam ekran", s_full)
	s_vsync = _check("vsync")
	_row(g, "VSync", s_vsync)
	s_fps = _check("show_fps")
	_row(g, "FPS göstergesi", s_fps)
	s_cine = _check("cinematics")
	_row(g, "Sinematik sahneler", s_cine)

	var right := VBoxContainer.new()
	hb.add_child(right)
	var rt := _lbl(right, "OYUN (tek oyuncu ve host için)", 14)
	rt.add_theme_color_override("font_color", ACCENT)
	var g2 := _grid()
	right.add_child(g2)
	s_mode = _option(["Klasik", "Görev Modu"], "mode")
	_row(g2, "Oyun modu", s_mode)
	s_look = _option(["Öğretmen canavarlar", "PNG resimler (kovalayanlar)", "3D yaratık (canavar.glb)", "Yaratık + öğretmenler"], "chaser_look")
	_row(g2, "Kovalayan görünümü", s_look)
	s_lives = _option(["Kapalı (sınırsız)", "1 can", "3 can", "5 can"], "lives_mode")
	_row(g2, "Can sistemi", s_lives)
	s_diff = _option(["Kolay", "Normal", "Zor"], "difficulty")
	_row(g2, "Zorluk", s_diff)
	s_chasers = SpinBox.new()
	s_chasers.min_value = 1
	s_chasers.max_value = 8
	s_chasers.step = 1
	s_chasers.value_changed.connect(func(v: float) -> void: main.cfg["chasers"] = int(v))
	_row(g2, "Başlangıç kovalayan", s_chasers)
	s_map = _option(["Küçük", "Orta", "Büyük"], "map_size")
	_row(g2, "Harita boyutu", s_map)
	var note := _lbl(right, "Zorluk her katmanda biraz artar.", 14)
	note.add_theme_color_override("font_color", MUTED)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	right.add_child(sp)
	var kt := _lbl(right, "KOVALAYAN RESİMLERİ", 14)
	kt.add_theme_color_override("font_color", ACCENT)
	var kn := _lbl(right, "PNG'ler: kovalayanlar klasörü (görünüm = PNG seçiliyse).\n3D model: modeller klasörüne canavar.glb / karakter.glb koy.", 14)
	kn.add_theme_color_override("font_color", MUTED)
	if not main.mobil:
		_btn(right, "Kovalayanlar Klasörünü Aç", func() -> void: main.open_chaser_folder())
		_btn(right, "Masaüstüne Kısayol Oluştur", func() -> void: main.create_desktop_shortcut(true))

	var back := _btn(vb, "Kaydet ve Geri Dön", func() -> void:
		main.save_settings()
		main._update_info()
		show_panel(_settings_back)
	)
	back.custom_minimum_size = Vector2(0, 48)


func open_settings(back: String) -> void:
	_settings_back = back
	var c: Dictionary = main.cfg
	s_name.text = str(c["name"])
	s_sens.set_value_no_signal(float(c["sens"]))
	s_fov.set_value_no_signal(float(c["fov"]))
	s_vol.set_value_no_signal(float(c["volume"]))
	s_bright.set_value_no_signal(float(c["bright"]))
	s_quality.select(int(c["quality"]))
	s_full.set_pressed_no_signal(bool(c["fullscreen"]))
	s_vsync.set_pressed_no_signal(bool(c["vsync"]))
	s_chasers.set_value_no_signal(float(c["chasers"]))
	s_diff.select(int(c["difficulty"]))
	s_map.select(int(c["map_size"]))
	s_lives.select(int(c["lives_mode"]))
	s_mode.select(int(c["mode"]))
	s_look.select(int(c["chaser_look"]))
	s_fps.set_pressed_no_signal(bool(c["show_fps"]))
	s_cine.set_pressed_no_signal(bool(c["cinematics"]))
	show_panel("settings")


# ---------------------------------------------------------------- çok oyunculu

func _build_multi() -> void:
	var vb := _make_panel("multi", 620)
	_title(vb, "ÇOK OYUNCULU")
	var hb0 := HBoxContainer.new()
	hb0.add_theme_constant_override("separation", 10)
	vb.add_child(hb0)
	var b1 := _btn(hb0, "Yerel Ağda Kur", func() -> void: main.host_game(false))
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b2 := _btn(hb0, "İnternette Kur", func() -> void: main.host_game(true))
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hint := _lbl(vb, "İnternette Kur: senin bağlantın sunucu olur, başka şehirdeki arkadaşın IP'nle katılır.", 14)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(560, 0)
	hint.add_theme_color_override("font_color", MUTED)

	var sep := HSeparator.new()
	vb.add_child(sep)
	var jl := _lbl(vb, "KATIL", 14)
	jl.add_theme_color_override("font_color", ACCENT)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "IP adresi (örn. 192.168.1.20 veya 85.100.20.30)"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_edit.text = str(main.cfg["last_ip"])
	hb.add_child(ip_edit)
	var jb := _btn(hb, "IP ile Katıl", func() -> void: main.join_game(ip_edit.text.strip_edges()))
	jb.custom_minimum_size = Vector2(150, 44)
	_lbl(vb, "Yerel ağda bulunan oyunlar:", 16)
	found_list = ItemList.new()
	found_list.custom_minimum_size = Vector2(0, 140)
	found_list.item_activated.connect(func(i: int) -> void:
		if i < _found_ips.size():
			main.join_game(_found_ips[i])
	)
	vb.add_child(found_list)
	_btn(vb, "Seçili Oyuna Katıl", func() -> void:
		var sel := found_list.get_selected_items()
		if sel.size() > 0 and sel[0] < _found_ips.size():
			main.join_game(_found_ips[sel[0]])
	)
	_btn(vb, "Geri", func() -> void:
		main.stop_discovery()
		show_panel("main")
	)
	update_found({})


func update_found(found: Dictionary) -> void:
	var sel := found_list.get_selected_items()
	var sel_ip := ""
	if sel.size() > 0 and sel[0] < _found_ips.size():
		sel_ip = _found_ips[sel[0]]
	found_list.clear()
	_found_ips.clear()
	for ip in found:
		var f: Dictionary = found[ip]
		found_list.add_item("%s  -  %s  (%d oyuncu)" % [f["name"], ip, int(f["count"])])
		_found_ips.append(ip)
		if ip == sel_ip:
			found_list.select(found_list.item_count - 1)
	if found.is_empty():
		found_list.add_item("(oyun aranıyor...)")
		found_list.set_item_disabled(0, true)


# ---------------------------------------------------------------- lobi + sohbet

func _build_lobby() -> void:
	var vb := _make_panel("lobby", 900)
	_title(vb, "LOBİ")
	lobby_info = _lbl(vb, "", 15)
	lobby_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_info.custom_minimum_size = Vector2(840, 0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	hb.add_child(left)
	var pl := _lbl(left, "OYUNCULAR", 14)
	pl.add_theme_color_override("font_color", ACCENT)
	lobby_list = ItemList.new()
	lobby_list.custom_minimum_size = Vector2(300, 230)
	left.add_child(lobby_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(right)
	var cl := _lbl(right, "SOHBET", 14)
	cl.add_theme_color_override("font_color", ACCENT)
	lobby_chat = RichTextLabel.new()
	lobby_chat.custom_minimum_size = Vector2(500, 190)
	lobby_chat.scroll_following = true
	lobby_chat.bbcode_enabled = false
	right.add_child(lobby_chat)
	var ch := HBoxContainer.new()
	right.add_child(ch)
	lobby_chat_edit = LineEdit.new()
	lobby_chat_edit.max_length = 200
	lobby_chat_edit.placeholder_text = "Mesaj yaz..."
	lobby_chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_chat_edit.text_submitted.connect(func(_t: String) -> void: _send_lobby_chat())
	ch.add_child(lobby_chat_edit)
	var sb := _btn(ch, "Gönder", func() -> void: _send_lobby_chat())
	sb.custom_minimum_size = Vector2(110, 40)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	vb.add_child(bh)
	lobby_start = _btn(bh, "Oyunu Başlat", func() -> void: main.host_start())
	lobby_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_wait = _lbl(bh, "Host'un oyunu başlatması bekleniyor...", 16, true)
	lobby_wait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_mode = OptionButton.new()
	lobby_mode.add_item("Klasik")
	lobby_mode.add_item("Görev Modu")
	lobby_mode.custom_minimum_size = Vector2(150, 44)
	lobby_mode.item_selected.connect(func(i: int) -> void:
		main.cfg["mode"] = i
		main.save_settings()
	)
	bh.add_child(lobby_mode)
	lobby_fw = _btn(bh, "Güvenlik Duvarı İzni", func() -> void: main.allow_firewall())
	lobby_fw.custom_minimum_size = Vector2(200, 44)
	var sbt := _btn(bh, "Ayarlar", func() -> void: open_settings("lobby"))
	sbt.custom_minimum_size = Vector2(140, 44)
	var lb := _btn(bh, "Ayrıl", func() -> void: main.leave_to_menu(""))
	lb.custom_minimum_size = Vector2(120, 44)


func _send_lobby_chat() -> void:
	main.send_chat(lobby_chat_edit.text)
	lobby_chat_edit.text = ""
	lobby_chat_edit.grab_focus()


func set_chat(lines: Array) -> void:
	if lobby_chat == null:
		return
	lobby_chat.clear()
	for l in lines:
		lobby_chat.add_text(str(l) + "\n")


func set_lobby(is_host: bool, names: Array, info: String) -> void:
	lobby_list.clear()
	for n in names:
		lobby_list.add_item(str(n))
	lobby_info.text = info
	lobby_start.visible = is_host
	lobby_wait.visible = not is_host
	lobby_fw.visible = is_host
	lobby_mode.visible = is_host
	lobby_mode.select(int(main.cfg["mode"]))


# ---------------------------------------------------------------- diğer paneller

func _build_mode() -> void:
	var vb := _make_panel("mode", 560)
	_title(vb, "OYUN MODU SEÇ")
	_btn(vb, "Klasik Mod", func() -> void: main.start_single(0))
	var d1 := _lbl(vb, "10 katmanda yeşil EXIT kapısını bul ve kaç.", 15)
	d1.add_theme_color_override("font_color", MUTED)
	_btn(vb, "Görev Modu", func() -> void: main.start_single(1))
	var d2 := _lbl(vb, "Her katmanda sigortaları topla, sigorta kutusunu çalıştır; ancak o zaman çıkış kapısının kilidi açılır.", 15)
	d2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d2.custom_minimum_size = Vector2(500, 0)
	d2.add_theme_color_override("font_color", MUTED)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	vb.add_child(sp)
	_btn(vb, "Geri", func() -> void: show_panel("main"))


func _build_journal() -> void:
	var vb := _make_panel("journal", 660)
	_title(vb, "ELİF'İN GÜNLÜĞÜ")
	journal_count = _lbl(vb, "", 15)
	journal_count.add_theme_color_override("font_color", MUTED)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	vb.add_child(g)
	for k in Story.PAGE_COUNT:
		var b := Button.new()
		b.custom_minimum_size = Vector2(196, 54)
		var idx := k
		b.pressed.connect(func() -> void: open_page(idx))
		g.add_child(b)
		journal_btns.append(b)
	var ft := _lbl(vb, "ÖĞRETMEN DOSYALARI", 16)
	ft.add_theme_color_override("font_color", ACCENT)
	var g2 := GridContainer.new()
	g2.columns = 3
	g2.add_theme_constant_override("h_separation", 10)
	g2.add_theme_constant_override("v_separation", 10)
	vb.add_child(g2)
	for k in Teacher.COUNT:
		var fb := Button.new()
		fb.custom_minimum_size = Vector2(196, 42)
		var kk := k
		fb.pressed.connect(func() -> void: open_file(kk))
		g2.add_child(fb)
		file_btns.append(fb)
	var hint := _lbl(vb, "Sayfalar katmanlarda yerde parlayan kağıtlardır. Dosyaları, bir öğretmenin dersinden çıkınca bulursun.", 14)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(600, 0)
	hint.add_theme_color_override("font_color", MUTED)
	_btn(vb, "Geri", func() -> void: show_panel("main"))


func open_journal() -> void:
	var pages: Array = main.cfg.get("pages", [])
	journal_count.text = "Bulunan sayfalar: %d / %d" % [pages.size(), Story.PAGE_COUNT]
	for k in journal_btns.size():
		var b: Button = journal_btns[k]
		if pages.has(k):
			b.text = "%d. %s\nKatman %s" % [k + 1, str(Story.PAGE_TITLES[k]), main.level_name(k + 1)]
			b.disabled = false
		else:
			b.text = "%d. ???\nKatman %s" % [k + 1, main.level_name(k + 1)]
			b.disabled = true
	var files: Array = main.cfg.get("files", [])
	for k in file_btns.size():
		var fb: Button = file_btns[k]
		fb.text = str(Story.FILE_TITLES[k]) if files.has(k) else "???"
		fb.disabled = not files.has(k)
	show_panel("journal")


func _build_page() -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.theme = theme_res
	add_child(cc)
	cc.visible = false
	panels["page"] = cc
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.9, 0.8)
	sb.border_color = Color(0.55, 0.42, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(34)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 20
	sb.shadow_offset = Vector2(6, 8)
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(640, 0)
	cc.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	page_title = Label.new()
	page_title.add_theme_font_override("font", font_hand)
	page_title.add_theme_font_size_override("font_size", 26)
	page_title.add_theme_color_override("font_color", Color(0.22, 0.15, 0.1))
	vb.add_child(page_title)
	page_sub = Label.new()
	page_sub.add_theme_font_size_override("font_size", 14)
	page_sub.add_theme_color_override("font_color", Color(0.45, 0.38, 0.3))
	vb.add_child(page_sub)
	page_body = Label.new()
	page_body.add_theme_font_override("font", font_hand)
	page_body.add_theme_font_size_override("font_size", 21)
	page_body.add_theme_color_override("font_color", Color(0.12, 0.15, 0.38))
	page_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_body.custom_minimum_size = Vector2(570, 0)
	vb.add_child(page_body)
	_btn(vb, "Günlüğe Dön", func() -> void: open_journal())


func open_file(kind: int) -> void:
	page_title.text = "Öğretmen Dosyası  —  %s" % str(Story.FILE_TITLES[kind])
	page_sub.text = "Dosya %d / %d" % [kind + 1, Teacher.COUNT]
	page_body.text = str(Story.TEACHER_FILES[kind])
	page_body.visible_ratio = 1.0
	show_panel("page")


func open_page(idx: int) -> void:
	page_title.text = "Elif'in Günlüğü  —  %s" % str(Story.PAGE_TITLES[idx])
	page_sub.text = "Sayfa %d / %d    ·    Katman %s" % [idx + 1, Story.PAGE_COUNT, main.level_name(idx + 1)]
	var body := str(Story.PAGES[idx])
	page_body.text = body
	page_body.visible_ratio = 0.0
	show_panel("page")
	if _page_tw != null and _page_tw.is_valid():
		_page_tw.kill()
	_page_tw = create_tween()
	_page_tw.tween_property(page_body, "visible_ratio", 1.0, maxf(1.5, float(body.length()) / 60.0))


## Esc ile bir önceki menüye dön
func back() -> void:
	if current == "page":
		open_journal()
	elif current == "mode":
		open_slots(true)
	elif current == "journal" or current == "slots" or current == "ach":
		show_panel("main")


# ---------------------------------------------------------------- kayıt yuvaları

func _build_slots() -> void:
	var vb := _make_panel("slots", 620)
	slot_title = _title(vb, "KAYIT SEÇ")
	slot_hint = _lbl(vb, "", 15)
	slot_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_hint.custom_minimum_size = Vector2(560, 0)
	slot_hint.add_theme_color_override("font_color", MUTED)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(560, 74)
		b.add_theme_font_size_override("font_size", 19)
		var idx := i
		b.pressed.connect(func() -> void: _slot_pressed(idx))
		vb.add_child(b)
		slot_btns.append(b)
	_btn(vb, "Geri", func() -> void: show_panel("main"))


func open_slots(new_game: bool) -> void:
	slots_new = new_game
	slot_title.text = "YENİ OYUN  ·  KAYIT YUVASI SEÇ" if new_game else "DEVAM ET  ·  KAYIT SEÇ"
	slot_hint.text = "Oyunun kaydedileceği yuvayı seç. Dolu bir yuvayı seçersen eski kayıt silinir." if new_game else "Devam etmek istediğin kaydı seç."
	var mode_names := ["Klasik", "Görev Modu"]
	for i in 3:
		var b: Button = slot_btns[i]
		var d: Dictionary = main.slot_info(i)
		if d.is_empty():
			b.text = "KAYIT %d\nBoş" % (i + 1)
			b.disabled = not new_game
		else:
			var lvtxt: String = "Bitirildi" if bool(d.get("done", false)) else "Katman %s" % main.level_name(int(d.get("progress", 1)))
			var dt := str(d.get("date", "")).replace("T", " ")
			if dt.length() > 16:
				dt = dt.substr(0, 16)
			b.text = "KAYIT %d%s\n%s  ·  %s  ·  %s" % [i + 1, ("   (üzerine yazılır)" if new_game else ""), lvtxt, mode_names[clampi(int(d.get("mode", 0)), 0, 1)], dt]
			b.disabled = false
	show_panel("slots")


func _slot_pressed(i: int) -> void:
	if slots_new:
		main.select_new_slot(i)
		show_panel("mode")
	else:
		main.continue_slot(i)


# ---------------------------------------------------------------- başarımlar

func _build_ach() -> void:
	var vb := _make_panel("ach", 640)
	_title(vb, "BAŞARIMLAR")
	ach_count = _lbl(vb, "", 15)
	ach_count.add_theme_color_override("font_color", MUTED)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	ach_list = VBoxContainer.new()
	ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list.add_theme_constant_override("separation", 6)
	sc.add_child(ach_list)
	_btn(vb, "Geri", func() -> void: show_panel("main"))


func open_ach() -> void:
	for ch in ach_list.get_children():
		ch.queue_free()
	var got: Array = main.cfg.get("ach", [])
	ach_count.text = "Açılan: %d / %d" % [got.size(), Story.ACH.size()]
	for a in Story.ACH:
		var on: bool = got.has(str(a[0]))
		var row := Label.new()
		row.text = ("[AÇIK]  " if on else "[KİLİTLİ]  ") + str(a[1]) + "\n      " + str(a[2])
		row.add_theme_font_size_override("font_size", 16)
		row.add_theme_color_override("font_color", ACCENT if on else Color(0.6, 0.6, 0.58))
		ach_list.add_child(row)
	show_panel("ach")


func set_pause_info(text: String) -> void:
	if pause_info != null:
		pause_info.text = text


func _build_pause() -> void:
	var vb := _make_panel("pause", 400)
	pause_title = _title(vb, "DURAKLATILDI")
	pause_info = _lbl(vb, "", 15)
	pause_info.add_theme_color_override("font_color", MUTED)
	_btn(vb, "Devam Et", func() -> void: main.close_pause())
	_btn(vb, "Ayarlar", func() -> void: open_settings("pause"))
	_btn(vb, "Ana Menü", func() -> void: main.leave_to_menu(""))
	var help := _lbl(vb, "Sol taraf: yürü (halkanın dışına itince koş) · Sağ taraf: bak · Düğmeler sağ altta" if main.mobil else "WASD hareket · Shift koş · Ctrl eğil (sessiz) · Space zıpla · F osuruk · E (basılı) işe · L fener · T sohbet", 14)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(340, 0)
	help.add_theme_color_override("font_color", MUTED)


func _build_results() -> void:
	var vb := _make_panel("results", 560)
	results_label = _lbl(vb, "", 22, true)
	results_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	results_label.custom_minimum_size = Vector2(500, 0)
	results_restart = _btn(vb, "Tekrar Oyna", func() -> void: main.restart_from_results())
	results_wait = _lbl(vb, "Host'un yeni oyun başlatması bekleniyor...", 16, true)
	_btn(vb, "Ana Menü", func() -> void: main.leave_to_menu(""))


func show_results(text: String, can_restart: bool) -> void:
	results_label.text = text
	results_restart.visible = can_restart
	results_wait.visible = not can_restart
	show_panel("results")


func _build_status() -> void:
	var vb := _make_panel("status", 460)
	status_label = _lbl(vb, "", 19, true)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(400, 0)
	status_btn = _btn(vb, "Tamam", func() -> void:
		if current == "status" and _status_back == "cancel":
			main.leave_to_menu("")
		else:
			show_panel(_status_back)
	)


## back: geri dönülecek panel; "cancel" verilirse buton bağlantıyı iptal eder.
func show_status(text: String, back: String = "main") -> void:
	status_label.text = text
	_status_back = back
	status_btn.text = "İptal" if back == "cancel" else "Tamam"
	show_panel("status")


func show_panel(panel_name: String) -> void:
	for k in panels:
		panels[k].visible = false
	current = panel_name
	if panel_name != "" and panels.has(panel_name):
		panels[panel_name].visible = true
	backdrop.visible = panel_name != "" and panel_name != "main"
	backdrop.color = Color(0, 0, 0, 0.35 if panel_name == "multi" else 0.6)
	if panel_name == "main":
		refresh_name()
		refresh_main()


func refresh_main() -> void:
	if continue_btn == null or main == null:
		return
	var any := false
	for i in 3:
		if not main.slot_info(i).is_empty():
			any = true
	continue_btn.visible = any
	var cur: Dictionary = main.slot_info(int(main.cfg.get("slot", 0)))
	if cur.is_empty():
		continue_btn.text = "Devam Et"
	else:
		continue_btn.text = "Devam Et   ·   Katman %s" % main.level_name(int(cur.get("progress", 1)))
	var achs: Array = main.cfg.get("ach", [])
	ach_btn.text = "Başarımlar   (%d / %d)" % [achs.size(), Story.ACH.size()]
	var pages: Array = main.cfg.get("pages", [])
	journal_btn.text = "Elif'in Günlüğü   (%d / %d)" % [pages.size(), Story.PAGE_COUNT]
	if title_bar != null:
		title_bar.custom_minimum_size.x = 0.0
		var tw := create_tween()
		tw.tween_property(title_bar, "custom_minimum_size:x", 110.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tip_t = 0.0


func refresh_name() -> void:
	if name_label != null and main != null:
		name_label.text = "Oyuncu: %s" % str(main.cfg["name"])


func set_info(text: String) -> void:
	info_label.text = text


func _process(delta: float) -> void:
	if current == "main" and title_label != null:
		if randf() < 0.03:
			title_label.modulate.a = randf_range(0.35, 0.8)
		else:
			title_label.modulate.a = lerpf(title_label.modulate.a, 1.0, 0.2)
		# kamera kaydı göstergesi
		_rec_t += delta
		rec_dot.visible = fmod(_rec_t, 1.2) < 0.7
		var secs := 23 * 3600 + 41 * 60 + int(_rec_t)
		rec_time.text = "CUMA   %02d:%02d:%02d" % [(secs / 3600) % 24, (secs / 60) % 60, secs % 60]
		# dönen ipuçları
		_tip_t -= delta
		if _tip_t <= 0.0:
			_tip_t = 6.5
			tip_label.text = str(Story.TIPS[_tip_i % Story.TIPS.size()])
			_tip_i += 1
			tip_label.modulate.a = 0.0
			var tw := create_tween()
			tw.tween_property(tip_label, "modulate:a", 1.0, 0.6)