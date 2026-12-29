extends VBoxContainer
## Sekmeli ayarlar ekranı. Satırlar tablodan kurulur; her değişiklik anında uygulanır.

const Dil := preload("res://scripts/dil.gd")
const Yazi := preload("res://scripts/yazi.gd")
const ALTIN := Color(1.0, 0.84, 0.42)
const KREM := Color(0.96, 0.94, 0.88)
const SOLUK := Color(0.96, 0.94, 0.88, 0.55)

## [tür, anahtar, ad, açıklama, ek]
const SEKME := [
	["GÖRÜNTÜ", [
		["sec", "quality", "Grafik kalitesi", "Ultra: duvarlardan seken ışık ve hacimli sis. Güçlü ekran kartı ister.", ["Düşük", "Orta", "Yüksek", "Ultra"]],
		["ac", "oto_cozunurluk", "Otomatik çözünürlük", "Oyun yavaşlarsa 3B görüntüyü kısa süreliğine küçültür. Yazılar hep net kalır.", null],
		["sec", "fps_sinir", "FPS sınırı", "Bilgisayar ısınıyor ya da ses yapıyorsa 60 seç.", ["Sınırsız", "30", "60", "120"]],
		["kay", "bright", "Parlaklık", "Karanlıkta en yakın duvarı zor seçiyorsan artır.", [0.6, 2.0, 0.05, "%d%%", 100.0]],
		["kay", "fov", "Görüş açısı", "Yüksek değer daha çok yer gösterir, hız hissini artırır.", [60, 110, 1, "%d°", 1.0]],
		["ac", "fullscreen", "Tam ekran", "", null],
		["ac", "vsync", "Dikey eşitleme (VSync)", "Ekran yırtılmasını önler.", null],
		["ac", "show_fps", "FPS göstergesi", "", null],
	]],
	["SES", [
		["kay", "volume", "Ana ses", "", [0.0, 1.0, 0.01, "%d%%", 100.0]],
		["sec", "sesli", "Sesli sohbet", "Çok oyunculuda arkadaşın yaklaştıkça sesini duyarsın. Bağırırsan yaratık da duyar.", ["Kapalı", "Bas konuş", "Hep açık"]],
		["kay", "ses_efekt", "Efektler", "Ayak sesi, kapı, yaratık ve nesne sesleri.", [0.0, 1.5, 0.05, "%d%%", 100.0]],
	]],
	["KONTROL", [
		["kay", "sens", "Bakış hassasiyeti", "", [0.2, 3.0, 0.05, "%d%%", 100.0]],
		["ac", "ters_y", "Dikey bakışı ters çevir", "", null],
		["ac", "egil_kalici", "Eğilme tuşu aç/kapa olsun", "Kapalıyken basılı tutman gerekir.", null],
		["tuslar", "", "", "", null],
	]],
	["OYUN", [
		["sec", "dil", "Dil", "Language", ["Türkçe", "English"]],
		["ad", "name", "Oyuncu adı", "Çok oyunculuda ve sınav kağıdında görünür.", null],
		["sec", "difficulty", "Zorluk", "Kovalayanların hızı ve sabrı.", ["Kolay", "Normal", "Zor"]],
		["sec", "lives_mode", "Can sistemi", "", ["Sınırsız", "1 can", "3 can", "5 can"]],
		["sec", "map_size", "Harita boyutu", "", ["Küçük", "Orta", "Büyük"]],
		["kay", "chasers", "Kovalayan sayısı", "Tehditli katmanlarda başlangıç sayısı.", [1, 8, 1, "%d", 1.0]],
		["sec", "chaser_look", "Öğretmen görünümü", "PNG: \"kovalayanlar\" klasörüne koyduğun resimler.", ["3B model", "PNG resimler"]],
		["ac", "cinematics", "Ara sahneler", "", null],
		["klasor", "", "", "", null],
	]],
	["ERİŞİLEBİLİRLİK", [
		["kay", "altyazi", "Altyazı boyutu", "", [0.8, 1.8, 0.1, "%d%%", 100.0]],
		["ac", "sarsinti", "Kamera sarsıntısı", "Baş dönmesi yaşıyorsan kapat.", null],
		["ac", "titreme", "Işık titremesi", "Yanıp sönen ışığa duyarlıysan kapat.", null],
		["ac", "ani_korku", "Ani korkutmalar", "Kapalıyken yakalanınca ekran sadece kararır.", null],
	]],
]
const TUSLAR := [["move_forward", "İleri"], ["move_back", "Geri"], ["move_left", "Sol"], ["move_right", "Sağ"], ["sprint", "Koş"], ["crouch", "Eğil"], ["jump", "Zıpla / nefes tut"], ["interact", "Etkileşim"],
	["flashlight", "Fener"], ["throw", "Şişe at"], ["item1", "Badem suyu iç"], ["item2", "Hap al"], ["item3", "Pil tak"], ["emote", "Hareket çarkı"], ["fart", "Osur"], ["chat", "Sohbet"], ["konus", "Bas konuş"]]

var main
var _sekmeler: Array = []
var _sayfa: VBoxContainer
var _secili := 0
var _bekleyen := ""            # yeni tuşu beklenen eylem
var _kaydir: ScrollContainer


func kur() -> void:
	add_theme_constant_override("separation", 14)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	add_child(h)
	for i in SEKME.size():
		_sekmeler.append(sekme_dugme(h, SEKME[i][0], func() -> void: ac(i)))
	_kaydir = ScrollContainer.new()
	_kaydir.custom_minimum_size = Vector2(900, 410)
	_kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_kaydir)
	_sayfa = VBoxContainer.new()
	_sayfa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sayfa.add_theme_constant_override("separation", 6)
	_kaydir.add_child(_sayfa)


static func kutu(c: Color, r: int = 8, ic: float = 0.0, kenar: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(ic)
	if kenar.a > 0.0:
		s.border_color = kenar
		s.set_border_width_all(1)
	return s


static func sekme_dugme(h: Control, ad: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = ad
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_override("font", Yazi.govde(650))
	b.add_theme_font_size_override("font_size", 15)
	var bos := kutu(Color(1, 1, 1, 0.0), 6, 10)
	bos.content_margin_left = 16
	bos.content_margin_right = 16
	var uz: StyleBoxFlat = bos.duplicate()
	uz.bg_color = Color(1, 1, 1, 0.06)
	var on: StyleBoxFlat = bos.duplicate()
	on.bg_color = Color(ALTIN, 0.13)
	on.border_color = ALTIN
	on.border_width_bottom = 2
	b.add_theme_stylebox_override("normal", bos)
	b.add_theme_stylebox_override("hover", uz)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", SOLUK)
	b.add_theme_color_override("font_pressed_color", ALTIN)
	b.add_theme_color_override("font_hover_pressed_color", ALTIN)
	b.pressed.connect(cb)
	h.add_child(b)
	return b


func ac(i: int) -> void:
	_secili = i
	_bekleyen = ""
	for k in _sekmeler.size():
		_sekmeler[k].set_pressed_no_signal(k == i)
	for c in _sayfa.get_children():
		c.queue_free()
	_kaydir.scroll_vertical = 0
	for s in SEKME[i][1]:
		if main.mobil and s[1] in ["fullscreen", "vsync", "egil_kalici", "chaser_look"]:
			continue
		match s[0]:
			"tuslar":
				if not main.mobil:
					_tus_tablosu()
			"klasor":
				if not main.mobil:
					_klasor()
			_:
				_satir(s)


func _satir(s: Array) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", kutu(Color(1, 1, 1, 0.035), 8, 10))
	_sayfa.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	_yazi(v, s[2], 17, KREM)
	if s[3] != "":
		_yazi(v, s[3], 13, SOLUK)
	var k: String = s[1]
	match s[0]:
		"kay":
			var d := _yazi(h, "", 16, ALTIN)
			d.custom_minimum_size.x = 60
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var c := HSlider.new()
			c.min_value = s[4][0]
			c.max_value = s[4][1]
			c.step = s[4][2]
			c.custom_minimum_size = Vector2(260, 34)
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.set_value_no_signal(float(main.cfg[k]))
			d.text = s[4][3] % roundi(float(main.cfg[k]) * s[4][4])
			var tam: bool = main.cfg[k] is int
			c.value_changed.connect(func(x: float) -> void:
				main.cfg[k] = int(x) if tam else x
				d.text = s[4][3] % roundi(x * s[4][4])
				main.apply_settings()
			)
			h.add_child(c)
		"sec":
			var g := HBoxContainer.new()
			g.add_theme_constant_override("separation", 2)
			g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(g)
			var ds: Array = []
			for i in s[4].size():
				var b := Button.new()
				b.text = s[4][i]
				b.toggle_mode = true
				b.custom_minimum_size = Vector2(84, 36)
				b.add_theme_font_size_override("font_size", 15)
				b.add_theme_stylebox_override("normal", kutu(Color(0, 0, 0, 0.35), 5, 8))
				b.add_theme_stylebox_override("hover", kutu(Color(1, 1, 1, 0.1), 5, 8))
				b.add_theme_stylebox_override("pressed", kutu(ALTIN, 5, 8))
				b.add_theme_stylebox_override("hover_pressed", kutu(ALTIN, 5, 8))
				b.add_theme_color_override("font_pressed_color", Color(0.1, 0.08, 0.03))
				b.add_theme_color_override("font_hover_pressed_color", Color(0.1, 0.08, 0.03))
				b.set_pressed_no_signal(i == int(main.cfg[k]))
				ds.append(b)
				b.pressed.connect(func() -> void:
					for x in ds.size():
						ds[x].set_pressed_no_signal(x == i)
					main.cfg[k] = i
					main.apply_settings()
				)
				g.add_child(b)
		"ac":
			var b := Button.new()
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(54, 28)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			for n in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				b.add_theme_stylebox_override(n, StyleBoxEmpty.new())
			b.set_pressed_no_signal(bool(main.cfg[k]))
			b.draw.connect(func() -> void:
				var on := b.button_pressed
				b.draw_style_box(kutu(ALTIN if on else Color(1, 1, 1, 0.16), 14), Rect2(Vector2.ZERO, Vector2(54, 28)))
				b.draw_circle(Vector2(40 if on else 14, 14), 10.0, Color(0.1, 0.08, 0.03) if on else KREM, true, -1.0, true)
			)
			b.toggled.connect(func(on: bool) -> void:
				main.cfg[k] = on
				main.apply_settings()
				b.queue_redraw()
			)
			h.add_child(b)
		"ad":
			var e := LineEdit.new()
			e.max_length = 16
			e.text = str(main.cfg[k])
			e.custom_minimum_size = Vector2(260, 40)
			e.text_changed.connect(func(t: String) -> void:
				main.cfg[k] = t
				main.menu.refresh_name()
			)
			h.add_child(e)


func _yazi(p: Control, t: String, boy: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", c)
	p.add_child(l)
	return l


func _klasor() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_sayfa.add_child(h)
	for d in [["Kovalayanlar klasörünü aç", main.open_chaser_folder], ["Masaüstüne kısayol", main.create_desktop_shortcut.bind(true)]]:
		var b := Button.new()
		b.text = d[0]
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(d[1])
		h.add_child(b)


func _tus_tablosu() -> void:
	_yazi(_sayfa, "TUŞLAR   (değiştirmek için tıkla, sonra yeni tuşa bas)", 13, ALTIN)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	_sayfa.add_child(g)
	for t in TUSLAR:
		var ey: String = t[0]
		var b := Button.new()
		b.custom_minimum_size = Vector2(288, 42)
		for n in [["normal", Color(1, 1, 1, 0.04)], ["hover", Color(1, 1, 1, 0.09)], ["pressed", Color(ALTIN, 0.2)]]:
			b.add_theme_stylebox_override(n[0], kutu(n[1], 6))
		b.draw.connect(func() -> void:
			b.draw_string(Yazi.govde(500), Vector2(12, 27), Dil.t(t[1]), HORIZONTAL_ALIGNMENT_LEFT, 170, 15, KREM)
			var bekle := _bekleyen == ey
			b.draw_style_box(kutu(ALTIN if bekle else Color(0, 0, 0, 0.45), 5), Rect2(188, 7, 92, 28))
			b.draw_string(Yazi.govde(650), Vector2(190, 26), Dil.t("Bas...") if bekle else main.tus(ey), HORIZONTAL_ALIGNMENT_CENTER, 88, 13, Color(0.1, 0.08, 0.03) if bekle else ALTIN)
		)
		b.pressed.connect(func() -> void:
			_bekleyen = ey
			_tazele(g)
		)
		g.add_child(b)
	var s := Button.new()
	s.text = "Varsayılana dön"
	s.custom_minimum_size = Vector2(288, 42)
	s.pressed.connect(func() -> void:
		main.cfg["tuslar"] = {}
		main.tuslari_uygula()
		_tazele(g)
	)
	g.add_child(s)


func _tazele(g: Control) -> void:
	for c in g.get_children():
		c.queue_redraw()


func _input(ev) -> void:
	if _bekleyen == "" or not is_visible_in_tree() or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	get_viewport().set_input_as_handled()
	var k: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
	if k != KEY_ESCAPE:
		var d: Dictionary = main.cfg["tuslar"]
		# aynı tuş başka işteyse yer değiştirsinler
		for t in TUSLAR:
			if t[0] != _bekleyen and main.tus_kod(t[0]) == k:
				d[t[0]] = main.tus_kod(_bekleyen)
		d[_bekleyen] = k
		main.tuslari_uygula()
	_bekleyen = ""
	for c in _sayfa.get_children():
		if c is GridContainer:
			_tazele(c)
