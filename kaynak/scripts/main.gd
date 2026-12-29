extends Node3D
## Oyunun beyni: menü akışı, ayarlar, yerel ağ (LAN) çok oyunculu,
## "kovalayanlar" klasöründeki resimler ve oyun kuralları.
##
## Ağ modeli: host haritanın seed'ini ve kovalayan resimlerini herkese yollar,
## herkes aynı haritayı kendisi üretir. Kovalayanların yapay zekası host'ta çalışır.
## Her oyuncu kendi konumunu diğerlerine gönderir.

const Dil := preload("res://scripts/dil.gd")
const WorldScript := preload("res://scripts/world.gd")
const PlayerScript := preload("res://scripts/player.gd")
const ChaserScript := preload("res://scripts/chaser.gd")
const PuppetScript := preload("res://scripts/puppet.gd")
const AudioScript := preload("res://scripts/audio.gd")
const MenuScript := preload("res://scripts/menu.gd")
const FX := preload("res://scripts/fx.gd")
const CinematicScript := preload("res://scripts/cinematic.gd")
const Story := preload("res://scripts/story.gd")
const Teacher := preload("res://scripts/teacher.gd")
const SesSohbet := preload("res://scripts/ses_sohbet.gd")
const KolScript := preload("res://scripts/kol.gd")
const SinifScript := preload("res://scripts/sinif.gd")
const OynanisScript := preload("res://scripts/oynanis.gd")
const Katman := preload("res://scripts/katman.gd")
const Yazi := preload("res://scripts/yazi.gd")
const DokunmatikScript := preload("res://scripts/dokunmatik.gd")

const Sonlar := preload("res://scripts/sonlar.gd")
const Ayarlar := preload("res://scripts/ayarlar.gd")
const MOD_ADLARI := ["Hikaye", "Sadece Kaç", "Kâbus"]
const Performans := preload("res://scripts/performans.gd")
const PORT := 7777
const DONUS_KORUMA := 8.0   # dersten dönen oyuncu bu kadar saniye kovalanmaz
const DISC_PORT := 7778
const DISC_TAG := "BACKROOMS1"
const MAX_PLAYERS := 8
const SETTINGS_PATH := "user://ayarlar.cfg"
const CHASER_FOLDER := "kovalayanlar"
const GRID_SIZES := [11, 14, 18]
const SPAWN_TIMES := [40.0, 30.0, 22.0]
const CHASE_SPEEDS := [3.5, 4.0, 4.6]
const LOSE_TIMES := [2.5, 3.5, 4.5]
const LIVES_OPTIONS := [0, 1, 3, 5]   # 0 = can sistemi kapalı (sınırsız)

var cfg := {
	"name": "Tahir",
	"sens": 1.0,
	"fov": 78.0,
	"volume": 0.8,
	"quality": 2,
	"fullscreen": true,
	"vsync": true,
	"chasers": 1,
	"difficulty": 1,
	"map_size": 1,
	"last_ip": "",
	"lives_mode": 2,
	"mode": 0,
	"show_fps": false,
	"chaser_look": 0,
	"bright": 1.0,
	"belgeler": [],
	"sonlar": [],
	"akil": 100.0,
	"tuslar": {},
	"altyazi": 1.0,
	"sarsinti": true,
	"ses_efekt": 1.0,
	"ters_y": false,
	"egil_kalici": false,
	"titreme": true,
	"ogrendi": false,
	"oto_cozunurluk": true,
	"fps_sinir": 0,
	"dil": -1,             # -1: sistem diline göre
	"ani_korku": true,
	"sesli": 1,            # sesli sohbet: 0 kapalı, 1 bas konuş, 2 hep açık
	"cinematics": true,
	"pages": [],
	"files": [],
	"ach": [],
	"stats": {},
	"slots": [{}, {}, {}],
	"slot": 0,
	"progress": 1,
	"shortcut_done": false,
	"fw_done": false,
}

var world
var player
var audio
var menu
var state := "menu"     # menu / connecting / lobby / play / over
var online := false
var my_id := 1
var players_info := {}  # peer_id -> isim
var status := {}        # peer_id -> "alive" / "dead" / "escaped" / "left"
var esc_times := {}
var puppets := {}
var chasers: Array = []
var chaser_images: Array = []
var net_images: Array = []
var game_conf := {}
var elapsed := 0.0

var _ending := false
var _escape_sent := false
var _pending_bottles := {}
var _sync_t := 0.0
var _bc_t := 0.0
var _found_t := 0.0
var _prev_active := 0
var _prev_chasing := false
var udp_bc: PacketPeerUDP
var udp_ls: PacketPeerUDP
var found := {}

# HUD
var hud: CanvasLayer
var hud_game: Control
var overlay_mat: ShaderMaterial
var stamina_bar: ProgressBar
var msg_label: Label
var alive_label: Label
var scare: TextureRect
var flash: ColorRect
var _msg_t := 0.0
var fps_label: Label
var hide_label: Label
var _model_monster: Node3D
var _model_player: Node3D
var _models_loaded := false

# Sinematik ve hikaye
var cine
var cine_active := false
var _elif_done := false
var _son := "uyanis"
var sonlar
var perf
var _class_seen := false
var _caught_level := false
var _hide_acc := 0.0
var _toast: PanelContainer
var _toast_lbl: Label
var _toast_tw: Tween
var _quake_warned := false
var _scare_t := 100.0
var _bat_warned := 0
var battery_bar: ProgressBar
var _page_taken := false
var _whisper_t := 60.0
var _pending_results := ""
var _msg_total := 3.0

# Yeni arayüz parçaları
var hud_font: Font
var hud_font_bold: Font
var card_level: Label
var card_theme: Label
var card_pages: Label
var lives_row: HBoxContainer
var life_icons: Array = []
var fart_bar: ProgressBar
var prompt_label: Label
var story_sub: Label
var banner_sub: Label
var _story_tw: Tween
var _banner_tw: Tween
var diary_root: CenterContainer
var diary_panel: PanelContainer
var diary_title: Label
var diary_sub: Label
var diary_body: Label
var diary_hint: Label
var diary_open := false
var _diary_tw: Tween
var task_label: Label
var _fps_t := 0.0

# Görev modu
var mission := false
var fuses_total := 0
var fuses_have := 0
var task_stage := 0   # 0: sigorta topla, 1: kutuyu çalıştır, 2: çıkışa git
var _pending_fuses := {}
var _power_sent := false
var _locked_msg_t := 0.0

# Ses: nefes ve "ohh"

# Katmanlar ve canlar
const MAX_LEVEL := 10
const LEVEL_NAMES := ["1", "2155", "8963", "16061", "53641", "72713", "103987", "230458", "235760", "84524897598723..."]
const HARD_LEVEL := 9    # 235760. katman: çok zor
const UNLIMITED := 99
var max_lives := 3   # 0 = sınırsız
var anomali := ""             # bu katmanın kuralı (Katman.ANOMALI)
var _son_anomali := ""
var level := 1
var run_time := 0.0
var lives := {}
var level_info: Label
var level_banner: Label
var fart_label: Label

# Sınıf / sınav
const CLASS_TIME := 300.0
const PASS_PCT := 75
var in_class := false
var class_time := 0.0
var teacher: Node3D
var return_t := {}
var exam: Array = []
var exam_idx := 0
var exam_correct := 0
var _exam_token := 0
var exam_panel: PanelContainer
var exam_head: Label
var exam_q: Label
var exam_btns: Array = []
var exam_fb: Label
var exam_timer: Label

const OVERLAY_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float fear = 0.0;
uniform float ghost = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float wob = sin(TIME * 23.0 + uv.y * 40.0) * 0.0015 * fear;
	float off = 0.0015 + fear * 0.006;
	vec3 c;
	c.r = texture(screen_tex, uv + vec2(off + wob, 0.0)).r;
	c.g = texture(screen_tex, uv + vec2(wob, 0.0)).g;
	c.b = texture(screen_tex, uv - vec2(off - wob, 0.0)).b;
	float n = fract(sin(dot(uv * (TIME + 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * (0.07 + fear * 0.08);
	c *= 0.96 + 0.04 * sin(uv.y * 900.0);
	float v = 1.0 - smoothstep(0.35, 0.9, distance(uv, vec2(0.5)));
	c *= mix(1.0, v, 0.55 + fear * 0.4);
	c = mix(c, c * vec3(1.15, 0.75, 0.7), fear * 0.35);
	float gray = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(gray * 0.8, gray * 0.9, gray * 1.1), ghost * 0.85);
	COLOR = vec4(c, 1.0);
}
"""


# ================================================================ kurulum

## Telefon/tablet mi? Bilgisayarda denemek için: Backrooms.exe -- --dokunmatik
var mobil := OS.has_feature("mobile") or "--dokunmatik" in OS.get_cmdline_user_args()
var dokunmatik
var oy
var sinif
var ses
var kol
var yenilgi := ""
var korku := 0.0
var kabus := false
var _kesinti_once := false
var _golge_t := 0.0


## Kullanıcı klasörlerinin (kovalayanlar, modeller, sesler) bulunduğu yer
static func kok_klasor() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://")
	if OS.has_feature("mobile"):
		return OS.get_user_data_dir()
	return OS.get_executable_path().get_base_dir()


## Dokunmatikte fare yakalanmaz (bakış dokunmatik.gd'den gelir)
func _fare_yakala() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mobil else Input.MOUSE_MODE_CAPTURED


## Beden dersi: dokunmatik düğme, ilgili tuşa basılmış sayılır
func pe_dokun(key: int) -> void:
	if in_class and pe_active and pe_waiting:
		_pe_result(key == int(pe_seq[pe_idx]["key"]))


func _notification(what: int) -> void:
	if not mobil or menu == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android geri tuşu = Esc
		var ev := InputEventAction.new()
		ev.action = "ui_cancel"
		ev.pressed = true
		Input.parse_input_event(ev)
	elif what == NOTIFICATION_APPLICATION_PAUSED and state == "play" and not online and menu.current == "":
		open_pause()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_load_settings()
	audio = AudioScript.new()
	add_child(audio)
	_build_hud()
	_restyle_hud()
	oy = OynanisScript.new()
	oy.name = "Oy"
	oy.main = self
	add_child(oy)
	oy.kur(hud)
	sinif = SinifScript.new()
	sinif.main = self
	add_child(sinif)
	sinif.kur()
	ses = SesSohbet.new()
	ses.name = "Ses"
	ses.main = self
	add_child(ses)
	kol = KolScript.new()
	kol.main = self
	add_child(kol)
	sonlar = Sonlar.new()
	sonlar.main = self
	add_child(sonlar)
	cine = CinematicScript.new()
	add_child(cine)
	menu = MenuScript.new()
	menu.main = self
	add_child(menu)
	if mobil:
		if not OS.has_feature("mobile"):
			Input.emulate_touch_from_mouse = true
		dokunmatik = DokunmatikScript.new()
		dokunmatik.main = self
		add_child(dokunmatik)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	chaser_images = load_chaser_images()
	_make_demo_world()
	apply_settings()
	_update_info()
	menu.show_panel("main")
	# Her açılışta masaüstü kısayolunu bu sürüme yönlendir (arka planda)
	create_desktop_shortcut.call_deferred(false)


func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_add_key("move_forward", [KEY_W, KEY_UP])
	_add_key("move_back", [KEY_S, KEY_DOWN])
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("sprint", [KEY_SHIFT])
	_add_key("fart", [KEY_F])
	_add_key("interact", [KEY_E])
	_add_key("throw", [KEY_Q])
	_add_key("item1", [KEY_1])
	_add_key("item2", [KEY_2])
	_add_key("item3", [KEY_3])
	_add_key("emote", [KEY_B])
	_add_key("konus", [KEY_V])
	InputMap.add_action("sec")
	var fare := InputEventMouseButton.new()
	fare.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("sec", fare)
	_add_key("chat", [KEY_T, KEY_ENTER])
	_add_key("flashlight", [KEY_L])
	_add_key("crouch", [KEY_CTRL])
	_add_key("jump", [KEY_SPACE])
	for a in KolScript.TUS.keys() + KolScript.CUBUK.keys():
		for ev in KolScript.olaylar(a):
			InputMap.action_add_event(a, ev)
	for a in Ayarlar.TUSLAR:
		_ilk_tus[a[0]] = InputMap.action_get_events(a[0])


var _ilk_tus := {}


## Ayarlardaki tuş değişikliklerini uygular
func tuslari_uygula() -> void:
	var t: Dictionary = cfg.get("tuslar", {})
	for a in _ilk_tus:
		InputMap.action_erase_events(a)
		if t.has(a):
			var ev := InputEventKey.new()
			ev.physical_keycode = int(t[a])
			InputMap.action_add_event(a, ev)
			for k in KolScript.olaylar(a):
				InputMap.action_add_event(a, k)
		else:
			for ev in _ilk_tus[a]:
				InputMap.action_add_event(a, ev)


func tus_kod(a: String) -> int:
	for ev in InputMap.action_get_events(a):
		if ev is InputEventKey:
			return ev.physical_keycode
	return 0


## Ekranda gösterilecek tuş adı
func tus(a: String) -> String:
	if kol != null and kol.etkin:
		return KolScript.ad(a)
	var k := tus_kod(a)
	var ad := {KEY_SPACE: "Boşluk", KEY_ENTER: "Enter", KEY_UP: "Yukarı", KEY_DOWN: "Aşağı", KEY_LEFT: "Sol ok", KEY_RIGHT: "Sağ ok"}
	if ad.has(k):
		return Dil.t(ad[k])
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" else k)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 1
	add_child(hud)

	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = OVERLAY_SHADER
	overlay_mat.shader = sh
	ov.material = overlay_mat
	# Ekran filtresi kapalı: ov sahneye eklenmiyor.
	ov.free()

	hud_game = Control.new()
	hud_game.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_game.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.visible = false
	hud.add_child(hud_game)

	var dot := ColorRect.new()
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -2
	dot.offset_top = -2
	dot.offset_right = 2
	dot.offset_bottom = 2
	dot.color = Color(1, 1, 1, 0.5)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(dot)

	stamina_bar = ProgressBar.new()
	stamina_bar.show_percentage = false
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stamina_bar.offset_left = 30
	stamina_bar.offset_right = 460
	stamina_bar.offset_top = -46
	stamina_bar.offset_bottom = -36
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.88, 0.6, 0.85)
	stamina_bar.add_theme_stylebox_override("background", bg)
	stamina_bar.add_theme_stylebox_override("fill", fill)
	hud_game.add_child(stamina_bar)

	msg_label = Label.new()
	msg_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	msg_label.offset_top = 40
	msg_label.offset_bottom = 90
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.add_theme_font_size_override("font_size", 24)
	msg_label.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	msg_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(msg_label)

	fps_label = Label.new()
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -160
	fps_label.offset_right = -24
	fps_label.offset_top = 4
	fps_label.offset_bottom = 24
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 15)
	fps_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fps_label)

	hide_label = Label.new()
	hide_label.set_anchors_preset(Control.PRESET_CENTER)
	hide_label.offset_left = -200
	hide_label.offset_right = 200
	hide_label.offset_top = 30
	hide_label.offset_bottom = 60
	hide_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide_label.add_theme_font_size_override("font_size", 18)
	hide_label.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	hide_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hide_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(hide_label)

	task_label = Label.new()
	task_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	task_label.offset_left = 24
	task_label.offset_top = 50
	task_label.offset_right = 600
	task_label.offset_bottom = 80
	task_label.add_theme_font_size_override("font_size", 19)
	task_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	task_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	task_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(task_label)

	alive_label = Label.new()
	alive_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	alive_label.offset_left = -260
	alive_label.offset_right = -24
	alive_label.offset_top = 20
	alive_label.offset_bottom = 50
	alive_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	alive_label.add_theme_font_size_override("font_size", 18)
	alive_label.add_theme_color_override("font_color", Color(1, 0.95, 0.8, 0.85))
	alive_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(alive_label)

	fart_label = Label.new()
	fart_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	fart_label.offset_left = 30
	fart_label.offset_right = 330
	fart_label.offset_top = -126
	fart_label.offset_bottom = -100
	fart_label.add_theme_font_size_override("font_size", 16)
	fart_label.add_theme_color_override("font_color", Color(0.75, 0.62, 0.25))
	fart_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(fart_label)


	level_info = Label.new()
	level_info.set_anchors_preset(Control.PRESET_TOP_LEFT)
	level_info.offset_left = 24
	level_info.offset_top = 18
	level_info.offset_right = 500
	level_info.offset_bottom = 50
	level_info.add_theme_font_size_override("font_size", 20)
	level_info.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	level_info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	level_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(level_info)

	_build_exam_ui()
	_build_chat_ui()

	level_banner = Label.new()
	level_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	level_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_banner.add_theme_font_size_override("font_size", 76)
	level_banner.add_theme_font_override("font", Yazi.baslik(6))
	level_banner.add_theme_constant_override("line_spacing", -6)
	level_banner.add_theme_color_override("font_color", Color(1, 0.93, 0.6))
	level_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	level_banner.add_theme_constant_override("shadow_offset_x", 3)
	level_banner.add_theme_constant_override("shadow_offset_y", 3)
	level_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_banner.modulate.a = 0.0
	hud.add_child(level_banner)

	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.6, 0.0, 0.0, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)

	scare = TextureRect.new()
	scare.set_anchors_preset(Control.PRESET_FULL_RECT)
	scare.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scare.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	scare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scare.visible = false
	hud.add_child(scare)


# ================================================================ ayarlar

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in cfg.keys():
			cfg[k] = cf.get_value("ayarlar", k, cfg[k])
		_fix_slots()
		if int(cf.get_value("ayarlar", "cfg_ver", 1)) < 2:
			cfg["fullscreen"] = true
		if int(cf.get_value("ayarlar", "cfg_ver", 1)) < 3:
			# dahili grafik kartlarında daha akıcı başla; eski "3D yaratık" yerine öğretmenler
			cfg["chaser_look"] = 0
			if RenderingServer.get_video_adapter_name().to_lower().contains("intel"):
				cfg["quality"] = mini(int(cfg["quality"]), 1)
		if int(cf.get_value("ayarlar", "cfg_ver", 1)) < 4:
			# yeni yaratık + öğretmenler birlikte
			pass
		if int(cf.get_value("ayarlar", "cfg_ver", 1)) < 5:
			cfg["chaser_look"] = 0
			cfg["quality"] = _onerilen_kalite()
		if int(cf.get_value("ayarlar", "cfg_ver", 1)) < 6:
			cfg["quality"] = mini(int(cfg["quality"]), 2)   # v6.0 kendiliğinden Ultra veriyordu
	else:
		cfg["quality"] = _onerilen_kalite()
	# Eski sürümlerin otomatik verdiği "OyuncuNN" adları -> ana karakterin adı
	var nm := str(cfg["name"]).strip_edges()
	if nm == "" or nm == "Oyuncu" or (nm.begins_with("Oyuncu") and nm.substr(6).is_valid_int()):
		cfg["name"] = Story.HERO


## Harici ekran kartı: Yüksek. Dahili: Orta. Telefon: Düşük. Ultra yalnızca elle seçilir.
func _onerilen_kalite() -> int:
	if OS.has_feature("mobile"):
		return 0
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return 2
	return 1


func _oyuncu_ayar() -> void:
	player.sens_mult = float(cfg["sens"])
	player.base_fov = float(cfg["fov"])
	player.ters = -1.0 if bool(cfg["ters_y"]) else 1.0
	player.egil_kalici = bool(cfg["egil_kalici"]) and not mobil
	player.sarsinti = 1.0 if bool(cfg["sarsinti"]) else 0.0
	player.titreme = bool(cfg["titreme"])


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in cfg.keys():
		cf.set_value("ayarlar", k, cfg[k])
	cf.set_value("ayarlar", "cfg_ver", 6)
	cf.save(SETTINGS_PATH)


func apply_settings() -> void:
	if int(cfg["dil"]) < 0:
		cfg["dil"] = 0 if OS.get_locale_language() == "tr" else 1
	if Dil.ornek == null or Dil.ingilizce != (int(cfg["dil"]) == 1):
		Dil.sec(int(cfg["dil"]) == 1)
	tuslari_uygula()
	if audio != null:
		audio.efekt = float(cfg["ses_efekt"])
	if cine != null:
		cine.altyazi_boy(float(cfg["altyazi"]))
	if story_sub != null:
		story_sub.add_theme_font_size_override("font_size", int(19.0 * float(cfg["altyazi"])))
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if OS.has_feature("mobile"):
		pass   # telefonda hep tam ekran
	elif bool(cfg["fullscreen"]) and not is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not bool(cfg["fullscreen"]) and is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(cfg["vsync"]) else DisplayServer.VSYNC_DISABLED)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(cfg["volume"]), 0.0001)))
	var q := int(cfg["quality"])
	var vp := get_viewport()
	if perf == null:
		perf = Performans.new()
		add_child(perf)
	perf.ayarla(q, bool(cfg["oto_cozunurluk"]))
	Engine.max_fps = [0, 30, 60, 120][clampi(int(cfg["fps_sinir"]), 0, 3)]
	if mobil and Engine.max_fps == 0:
		Engine.max_fps = 60          # telefon ısınmasın
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][clampi(q, 0, 3)], q < 3, 0.5, 2, 20.0, 40.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 2, 20.0, 40.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if q >= 3 else 48, 64 if q >= 3 else 48)
	RenderingServer.gi_set_use_half_resolution(true)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(q, 0, 3)]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 1 or q == 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][clampi(q, 0, 3)]
	vp.positional_shadow_atlas_size = [1024, 2048, 2048, 4096][clampi(q, 0, 3)]
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][clampi(q, 0, 3)])
	if world != null:
		world.apply_quality(q)
		world.set_parlaklik(float(cfg["bright"]))
		world.titreme = bool(cfg["titreme"])
	if player != null:
		_oyuncu_ayar()
		if player.flash != null:
			player.flash.shadow_enabled = q >= 1


# ================================================================ kovalayan resimleri

func chaser_dir() -> String:
	return kok_klasor().path_join(CHASER_FOLDER)


func load_chaser_images() -> Array:
	var out: Array = []
	var dir_path := chaser_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var da := DirAccess.open(dir_path)
	if da == null:
		return out
	var files := da.get_files()
	files.sort()
	for f in files:
		var ext: String = str(f).get_extension().to_lower()
		if not (ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp"):
			continue
		var img := Image.new()
		if img.load(dir_path.path_join(f)) != OK or img.is_empty():
			continue
		if img.is_compressed():
			continue
		img.convert(Image.FORMAT_RGBA8)
		var m := maxi(img.get_width(), img.get_height())
		if m > 256:
			var sc := 256.0 / float(m)
			img.resize(maxi(1, int(img.get_width() * sc)), maxi(1, int(img.get_height() * sc)), Image.INTERPOLATE_BILINEAR)
		out.append(img)
		if out.size() >= 16:
			break
	return out


func open_chaser_folder() -> void:
	var d := chaser_dir()
	DirAccess.make_dir_recursive_absolute(d)
	if OS.get_name() == "Windows":
		d = d.replace("/", "\\")
	OS.shell_open(d)


func _update_info() -> void:
	chaser_images = load_chaser_images()
	menu.set_info("")


# ================================================================ dünya

func _replace_world(seed_value: int, grid_size: int, demo: bool, dark_level: int = 0, bottles: int = 6, mission_count: int = 0, kat_say: int = 1, gorevli: bool = false) -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
	player = null
	puppets.clear()
	chasers.clear()
	world = WorldScript.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.bottle_count = bottles
	add_child(world)
	world.build(seed_value, grid_size, demo, int(cfg["quality"]), dark_level, mission_count, kat_say, gorevli)
	world.set_parlaklik(float(cfg["bright"]))
	world.titreme = bool(cfg["titreme"])


func _reset_class() -> void:
	if sinif != null:
		sinif.temizle()
	_ptu_stop()
	in_class = false
	pe_active = false
	pe_waiting = false
	_exam_token += 1
	teacher = null
	return_t.clear()
	if exam_panel != null:
		exam_panel.visible = false


func _make_demo_world() -> void:
	_reset_class()
	_replace_world(randi(), 12, true, 0, 6)
	hud_game.visible = false
	overlay_mat.set_shader_parameter("fear", 0.0)
	overlay_mat.set_shader_parameter("ghost", 0.0)
	audio.reset()


func is_host() -> bool:
	return not online or multiplayer.is_server()


func chase_speed() -> float:
	var base: float = CHASE_SPEEDS[int(game_conf.get("difficulty", 1))]
	var hard := (0.6 if level == HARD_LEVEL else 0.0) + (0.4 if kabus else 0.0)
	return base + (level - 1) * 0.1 + hard + minf(elapsed / 200.0, 1.0) * 0.5 - (0.45 if anomali == "uykusuz" else 0.0)


func lose_time() -> float:
	var base: float = LOSE_TIMES[int(game_conf.get("difficulty", 1))]
	return base + (level - 1) * 0.25 + (2.5 if level == HARD_LEVEL else 0.0)


func _node_for(id: int):
	if id == my_id:
		return player
	return puppets.get(id, null)


func alive_targets() -> Array:
	var out: Array = []
	for id in status:
		if status[id] == "alive":
			if elapsed - float(return_t.get(id, -100.0)) < DONUS_KORUMA:
				continue   # dersten yeni döndü
			var n = _node_for(id)
			if n != null and is_instance_valid(n):
				out.append(n)
	return out


func _pname(id: int) -> String:
	return str(players_info.get(id, "Oyuncu"))


func _hdist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() + (100.0 if absf(a.y - b.y) > 2.0 else 0.0)


func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%d dk %02d sn" % [s / 60, s % 60]


func _msg(text: String, secs: float = 3.0) -> void:
	msg_label.text = text
	msg_label.visible = text != ""
	_msg_t = secs
	_msg_total = maxf(secs, 0.3)


# ================================================================ ağ yardımcıları

func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return s if s != 0 else my_id


## Herkese (kendin dahil) gönder. Sadece host kullanır.
func _send(method: String, args: Array = []) -> void:
	if online:
		callv("rpc", [method] + args)
	else:
		callv(method, args)


## Host'a istek gönder (host isen doğrudan çalışır).
func _to_host(method: String, args: Array = []) -> void:
	if online and not multiplayer.is_server():
		callv("rpc_id", [1, method] + args)
	else:
		callv(method, args)


func _local_ips() -> String:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	if out.is_empty():
		return "bulunamadı"
	return ", ".join(out)


# ================================================================ menü akışı

func start_single(mode: int = -1) -> void:
	if mode >= 0:
		cfg["mode"] = mode
		save_settings()
	online = false
	my_id = 1
	players_info = {1: str(cfg["name"])}
	host_start()


func host_game(internet: bool = false) -> void:
	stop_discovery()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS)
	if err != OK:
		menu.show_status("Sunucu açılamadı.\n(Port %d başka bir program tarafından kullanılıyor olabilir.)" % PORT, "multi")
		return
	multiplayer.multiplayer_peer = peer
	online = true
	internet_host = internet
	if not bool(cfg["fw_done"]):
		allow_firewall()
	my_id = 1
	players_info = {1: str(cfg["name"])}
	chat_log.clear()
	state = "lobby"
	_start_broadcast()
	menu.show_panel("lobby")
	if internet:
		_start_upnp()
	_refresh_lobby()
	_update_chat_views()


func join_game(ip: String) -> void:
	if ip == "":
		menu.show_status("Bir IP adresi gir ya da listeden bir oyun seç.", "multi")
		return
	stop_discovery()
	cfg["last_ip"] = ip
	save_settings()
	var host_ip := ip
	var port := PORT
	if ip.count(":") == 1:
		host_ip = ip.get_slice(":", 0)
		port = int(ip.get_slice(":", 1))
	chat_log.clear()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host_ip, port)
	if err != OK:
		menu.show_status("Bağlantı başlatılamadı.", "multi")
		return
	multiplayer.multiplayer_peer = peer
	online = true
	state = "connecting"
	_connect_t = 0.0
	_reg_t = -1.0
	_join_target = "%s:%d" % [host_ip, port]
	menu.show_status("Sunucuya ulaşılıyor: %s ..." % _join_target, "cancel")


func leave_to_menu(reason: String) -> void:
	cine.abort()
	sonlar.kapat()
	sonlar.temizle()
	cine_active = false
	audio.stop_melody()
	_close_diary_now()
	if _story_tw != null and _story_tw.is_valid():
		_story_tw.kill()
	story_sub.visible = false
	prompt_label.visible = false
	flash.color = Color(0.6, 0.0, 0.0, 0.0)
	_close_chat()
	_remove_upnp()
	internet_host = false
	public_ip = ""
	upnp_status = ""
	_stop_broadcast()
	stop_discovery()
	if online:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	my_id = 1
	get_tree().paused = false
	state = "menu"
	_ending = false
	players_info.clear()
	status.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_make_demo_world()
	_update_info()
	if reason != "":
		menu.show_status(reason, "main")
	else:
		menu.show_panel("main")


func _refresh_lobby() -> void:
	var ids := players_info.keys()
	ids.sort()
	var names: Array = []
	for id in ids:
		var t := str(players_info[id])
		if id == 1:
			t = "[Host] " + t
		if id == my_id:
			t += "  (sen)"
		names.append(t)
	var info := ""
	if multiplayer.is_server() and internet_host:
		info = "İNTERNET OYUNU\n"
		if public_ip != "":
			info += "Arkadaşın Çok Oyunculu > IP ile Katıl'a şunu yazsın:  %s\n" % public_ip
		info += upnp_status
		if upnp == null and upnp_status != "" and not upnp_status.begins_with("Router'da"):
			info += "\nOlmazsa: modem arayüzünden UDP %d portunu bu bilgisayara (%s) yönlendir ya da ikiniz de Radmin VPN / ZeroTier kurup oradaki IP ile bağlanın." % [PORT, _local_ips()]
	elif multiplayer.is_server():
		info = "Senin IP adresin: %s\nAynı ağdaki arkadaşların seni listede görür ya da bu IP ile katılır. (Windows güvenlik duvarı sorarsa izin ver.)" % _local_ips()
	else:
		info = "Bağlandın. Oyuncular: %d / %d" % [players_info.size(), MAX_PLAYERS]
	menu.set_lobby(multiplayer.is_server(), names, info)


func open_pause() -> void:
	if cine_active or diary_open:
		return
	menu.set_pause_info("Katman %s  -  %s\nElif'in günlüğü: %d / %d\nSüre: %s" % [level_name(), str(world.theme_name), _pages_found(), Story.PAGE_COUNT, _fmt_time(run_time + elapsed)])
	audio.breath_level = 0.0
	menu.show_panel("pause")
	menu.pause_title.text = "DURAKLATILDI" if not online else "MENÜ (oyun devam ediyor)"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player != null:
		player.enabled = false
	if not online:
		get_tree().paused = true


func close_pause() -> void:
	menu.show_panel("")
	get_tree().paused = false
	if in_class and lesson == "beden":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_fare_yakala()
		if player != null:
			player.enabled = true


func restart_from_results() -> void:
	if not is_host():
		return
	if online:
		var keep := {1: players_info.get(1, cfg["name"])}
		for id in multiplayer.get_peers():
			if players_info.has(id):
				keep[id] = players_info[id]
		players_info = keep
		_send("_net_back_to_lobby", [players_info])
	else:
		host_start()


func _unhandled_input(event) -> void:
	if state == "menu" and event.is_action_pressed("ui_cancel"):
		menu.back()
		return
	if state != "play" or sonlar.acik:
		return
	if online and not chat_open and menu.current == "" and event.is_action_pressed("chat"):
		_open_chat()
		get_viewport().set_input_as_handled()
		return
	if menu.current == "" and player != null and player.enabled and not in_class:
		if event.is_action_pressed("item1"):
			oy.esya_kullan("su")
		elif event.is_action_pressed("item2"):
			oy.esya_kullan("hap")
		elif event.is_action_pressed("item3"):
			oy.esya_kullan("pil")
		elif event.is_action_pressed("throw"):
			oy.sise_at()
		elif event.is_action_pressed("emote") and oy.dolap == null:
			oy.emote.ac()
			player.bakis_kapali = true
	if event.is_action_pressed("ui_cancel"):
		if menu.current == "" and event is InputEventJoypadButton:
			return            # kolda B eğilme tuşu; duraklatma START
		if menu.current == "":
			open_pause()
		elif menu.current == "pause":
			close_pause()
		elif menu.current == "settings":
			menu.back()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and menu.current == "" and not diary_open and not (in_class and lesson == "beden"):
		_fare_yakala()


# ================================================================ yerel ağda oyun bulma

func start_discovery() -> void:
	stop_discovery()
	found.clear()
	udp_ls = PacketPeerUDP.new()
	if udp_ls.bind(DISC_PORT) != OK:
		udp_ls = null
	menu.update_found(found)


func stop_discovery() -> void:
	if udp_ls != null:
		udp_ls.close()
		udp_ls = null


func _start_broadcast() -> void:
	_stop_broadcast()
	udp_bc = PacketPeerUDP.new()
	udp_bc.set_broadcast_enabled(true)
	udp_bc.set_dest_address("255.255.255.255", DISC_PORT)
	_bc_t = 0.0


func _stop_broadcast() -> void:
	if udp_bc != null:
		udp_bc.close()
		udp_bc = null


func _process_discovery(delta: float) -> void:
	if udp_bc != null and state == "lobby":
		_bc_t -= delta
		if _bc_t <= 0.0:
			_bc_t = 1.0
			var txt := "%s|%s|%d|%s" % [DISC_TAG, str(cfg["name"]).replace("|", " "), players_info.size(), ",".join(_local_ip_list())]
			udp_bc.put_packet(txt.to_utf8_buffer())
	if udp_ls != null:
		var now := Time.get_ticks_msec() / 1000.0
		while udp_ls.get_available_packet_count() > 0:
			var pkt := udp_ls.get_packet()
			var ip := udp_ls.get_packet_ip()
			var parts := pkt.get_string_from_utf8().split("|")
			if parts.size() >= 3 and parts[0] == DISC_TAG and ip != "":
				var best := ip
				if parts.size() >= 4:
					best = _pick_reachable_ip(ip, parts[3].split(","))
				found[best] = {"name": parts[1], "count": int(parts[2]), "t": now}
		_found_t -= delta
		if _found_t <= 0.0:
			_found_t = 0.5
			for ip in found.keys():
				if now - float(found[ip]["t"]) > 3.5:
					found.erase(ip)
			menu.update_found(found)


# ================================================================ ağ olayları

func _on_peer_connected(_id: int) -> void:
	pass  # oyuncu kendini _register ile tanıtır


func _on_peer_disconnected(id: int) -> void:
	var was_name := _pname(id)
	if puppets.has(id):
		puppets[id].queue_free()
		puppets.erase(id)
	if state == "play":
		if status.has(id) and status[id] == "alive":
			status[id] = "left"
		_msg("%s oyundan ayrıldı." % was_name, 3.0)
		if multiplayer.is_server():
			_check_end()
	elif multiplayer.is_server():
		players_info.erase(id)
		if state == "lobby":
			rpc("_lobby_update", players_info)
			_refresh_lobby()


func _on_connected() -> void:
	my_id = multiplayer.get_unique_id()
	_connect_t = 0.0
	_reg_t = 3.0
	menu.show_status("Bağlandı! Lobi bilgisi bekleniyor...", "cancel")
	rpc_id(1, "_register", str(cfg["name"]))


func _on_connection_failed() -> void:
	leave_to_menu.call_deferred("Bağlantı kurulamadı.\nIP adresini ve aynı ağda olduğunuzu kontrol et.")


func _on_server_disconnected() -> void:
	leave_to_menu.call_deferred("Host ile bağlantı koptu.")


@rpc("any_peer", "call_remote", "reliable")
func _register(pname: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if state != "lobby":
		rpc_id(id, "_kicked", "Oyun şu an devam ediyor. Lobiye dönünce tekrar dene.")
		return
	if players_info.size() >= MAX_PLAYERS:
		rpc_id(id, "_kicked", "Lobi dolu.")
		return
	# Aynı adı kullanan varsa sonuna numara ekle (Tahir, Tahir 2, ...)
	var nm := pname.strip_edges().substr(0, 16)
	if nm == "":
		nm = Story.HERO
	var base := nm.substr(0, 13)
	var n := 2
	while players_info.values().has(nm):
		nm = "%s %d" % [base, n]
		n += 1
	players_info[id] = nm
	rpc("_lobby_update", players_info)
	_refresh_lobby()


@rpc("authority", "call_remote", "reliable")
func _kicked(reason: String) -> void:
	leave_to_menu.call_deferred(reason)


@rpc("authority", "call_remote", "reliable")
func _lobby_update(pinfo: Dictionary) -> void:
	players_info = pinfo
	if state == "connecting" or state == "lobby":
		state = "lobby"
		if menu.current != "settings":
			menu.show_panel("lobby")
		_refresh_lobby()


@rpc("authority", "call_local", "reliable")
func _net_back_to_lobby(pinfo: Dictionary) -> void:
	players_info = pinfo
	state = "lobby"
	_ending = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_make_demo_world()
	if online and multiplayer.is_server():
		_start_broadcast()
	menu.show_panel("lobby")
	_refresh_lobby()


# ================================================================ oyunu başlatma

func host_start(start_lv: int = 1) -> void:
	if not is_host():
		return
	chaser_images = load_chaser_images()
	if online:
		players_info[1] = str(cfg["name"])
		rpc("_net_clear_images")
		for img in chaser_images:
			rpc("_net_image", img.save_png_to_buffer())
	_start_level(clampi(start_lv, 1, MAX_LEVEL), 0.0)


## Tek oyuncu: kalınan katmandan devam
func start_single_at(lv: int) -> void:
	online = false
	my_id = 1
	players_info = {1: str(cfg["name"])}
	host_start(lv)


func _level_conf(lv: int) -> Dictionary:
	var bilgi := Katman.bilgi(lv)
	var mod := clampi(int(cfg["mode"]), 0, 2)
	var g: int = GRID_SIZES[clampi(int(cfg["map_size"]), 0, 2)] - 2 + lv / 3
	if int(bilgi["kat"]) > 1:
		g = maxi(int(g * 0.8), 10)
	var ek := int(cfg["chasers"]) - 1 + (1 if mod == 2 else 0)
	var adet: int = 0
	if bilgi["tehdit"] == "canavar":
		adet = 1 + (lv - 1) / 5 + ek
	elif bilgi["tehdit"] == "ogretmen":
		adet = 2 + lv / 6 + ek
	var conf := {
		"grid": g,
		"kat": int(bilgi["kat"]),
		"tehdit": str(bilgi["tehdit"]),
		"chasers": clampi(adet, 0, 8),
		"look": clampi(int(cfg["chaser_look"]), 0, 1),
		"lives": 1 if mod == 2 else LIVES_OPTIONS[clampi(int(cfg["lives_mode"]), 0, 3)],
		"difficulty": 2 if mod == 2 else clampi(int(cfg["difficulty"]), 0, 2),
		"level": lv,
		"bottles": maxi(3, g / 3),
		"mode": mod,
		"gorevli": mod != 1,
		"fuses": int(bilgi["n"]) if mod != 1 and bilgi["gorev"] == "sigorta" else 0,
	}
	conf["intro"] = lv == 1
	if lv == MAX_LEVEL:
		# son bölüm: dümdüz uzun koridor, canavar yok, görev yok
		conf["grid"] = 40
		conf["chasers"] = 0
		conf["bottles"] = 0
		conf["fuses"] = 0
	return conf


func level_name(lv: int = -1) -> String:
	var k := level if lv < 0 else lv
	return str(LEVEL_NAMES[clampi(k - 1, 0, LEVEL_NAMES.size() - 1)])


## Host: yeni katmanı herkes için başlatır.
func _start_level(lv: int, total: float) -> void:
	if not is_host():
		return
	var conf := _level_conf(lv)
	conf["run_time"] = total
	conf["anomali"] = Katman.anomali_sec(lv, _son_anomali, int(conf["chasers"]) > 0) if int(conf["mode"]) != 1 else ""
	_son_anomali = str(conf["anomali"])
	if _son_anomali == "bolluk":
		conf["bottles"] = int(conf["bottles"]) * 2
	var seed_value := randi()
	if online:
		var keep := {1: str(cfg["name"])}
		for id in multiplayer.get_peers():
			if players_info.has(id):
				keep[id] = players_info[id]
		players_info = keep
		rpc("_net_start", seed_value, conf, players_info)
	_net_start(seed_value, conf, players_info)


@rpc("authority", "call_remote", "reliable")
func _net_clear_images() -> void:
	net_images.clear()


@rpc("authority", "call_remote", "reliable")
func _net_image(bytes: PackedByteArray) -> void:
	var img := Image.new()
	if img.load_png_from_buffer(bytes) == OK:
		net_images.append(img)


@rpc("authority", "call_remote", "reliable")
func _net_start(seed_value: int, conf: Dictionary, pinfo: Dictionary) -> void:
	get_tree().paused = false
	game_conf = conf
	players_info = pinfo
	my_id = multiplayer.get_unique_id() if online else 1
	_reset_class()
	level = int(conf.get("level", 1))
	run_time = float(conf.get("run_time", 0.0))
	mission = int(conf.get("fuses", 0)) > 0
	anomali = str(conf.get("anomali", ""))
	_replace_world(seed_value, int(conf["grid"]), false, level, int(conf.get("bottles", 6)), int(conf.get("fuses", 0)), int(conf.get("kat", 1)), bool(conf.get("gorevli", false)))
	world.anomali = anomali
	audio.zemin = str(Katman.bilgi(level)["adim"])
	audio.mekan(level)
	kabus = int(conf.get("mode", 0)) == 2
	audio.ugultu(0.5)
	fuses_total = world.fuses.size()
	fuses_have = 0
	task_stage = 0 if world.gorev != "" else 2
	_pending_fuses.clear()
	_power_sent = false
	max_lives = int(conf.get("lives", 3))
	lives.clear()
	for lid in pinfo:
		lives[lid] = max_lives if max_lives > 0 else UNLIMITED
	status.clear()
	esc_times.clear()
	_pending_bottles.clear()
	_escape_sent = false
	_ending = false
	_prev_active = 0
	_prev_chasing = false
	elapsed = 0.0
	for id in pinfo:
		status[id] = "alive"

	var ids := pinfo.keys()
	ids.sort()
	var start: Vector3 = world.cell_center(world.start_cell)
	var yaw := float(seed_value % 628) / 100.0
	for k in ids.size():
		var id: int = ids[k]
		var pos := start + Vector3(float(k % 3 - 1) * 0.9, 0.1, float(k / 3 - 1) * 0.9)
		if id == my_id:
			player = PlayerScript.new()
			world.add_child(player)
			player.global_position = pos
			player.rotation.y = yaw
			player.sens_mult = float(cfg["sens"])
			player.base_fov = float(cfg["fov"])
			player.flash_shadows = int(cfg["quality"]) >= 1
			_oyuncu_ayar()
			player.connect("stepped", Callable(audio, "step"))
			player.connect("farted", Callable(self, "_on_fart"))
			player.connect("noise", Callable(self, "_on_player_noise"))
		else:
			var p = PuppetScript.new()
			p.player_name = str(pinfo[id])
			p.custom_model = _model_player
			world.add_child(p)
			p.global_position = pos
			p.net_pos = pos
			puppets[id] = p

	var imgs: Array = chaser_images if is_host() else net_images
	_load_models()
	for i in int(conf["chasers"]):
		var c = ChaserScript.new()
		c.world = world
		c.game = self
		var look := int(conf.get("look", 0))
		if look == 1 and not imgs.is_empty():
			var im: Image = imgs[i % imgs.size()].duplicate()
			im.generate_mipmaps()
			c.tex = ImageTexture.create_from_image(im)
			c.teacher_kind = i % Teacher.COUNT if str(conf.get("tehdit", "")) == "ogretmen" else -1
		elif str(conf.get("tehdit", "")) == "canavar":
			c.custom_model = _model_monster
			c.teacher_kind = -1
		else:
			c.teacher_kind = (i + level) % Teacher.COUNT
		world.add_child(c)
		chasers.append(c)

	_stop_broadcast()
	stop_discovery()
	audio.reset()
	overlay_mat.set_shader_parameter("fear", 0.0)
	overlay_mat.set_shader_parameter("ghost", 0.0)
	state = "play"
	menu.show_panel("")
	hud_game.visible = true
	player.enabled = true
	_fare_yakala()
	cine.abort()
	cine_active = false
	_close_diary_now()
	_whisper_t = randf_range(45.0, 90.0)
	_scare_t = randf_range(70.0, 140.0)
	_bat_warned = 0
	if player != null:
		player.battery = 100.0
		player.flash_kat = 1.5 if kabus else 1.0
	oy.baslat()
	_page_taken = false
	_elif_done = false
	_caught_level = false
	_ach("ilk_adim")
	if level >= 5:
		_ach("derin")
	if not online:
		cfg["progress"] = level
		_write_slot(level, false)
		save_settings()
	if bool(conf.get("intro", false)) and bool(cfg["cinematics"]):
		_play_intro()
	else:
		_level_intro_ui()


# ================================================================ oyun döngüsü

func _process(delta: float) -> void:
	if world != null and player != null and state == "play":
		world.update_exit_door(delta, player.global_position)
	_fps_t -= delta
	if _fps_t <= 0.0:
		_fps_t = 0.5
		fps_label.visible = bool(cfg["show_fps"])
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	_process_discovery(delta)
	_tick_connecting(delta)
	_tick_chat(delta)
	if _msg_t > 0.0:
		_msg_t -= delta
		msg_label.modulate.a = clampf(minf(_msg_t / 0.5, (_msg_total - _msg_t) / 0.2), 0.0, 1.0)
		if _msg_t <= 0.0:
			msg_label.text = ""
			msg_label.visible = false
	if world != null and not get_tree().paused:
		var threats: Array = []
		for c in chasers:
			if c.active:
				threats.append(c.global_position)
		world.update_lights(delta, threats)
		world.aydinlik(delta, in_class or cine_active)
		if world.kesinti != _kesinti_once:
			_kesinti_once = world.kesinti
			if _kesinti_once and state == "play" and not in_class and not cine_active:
				audio.sting()
				_story_line("(Bütün ışıklar söndü.)", 3.0)

	if state != "play" or get_tree().paused or player == null:
		return
	if ptu_phone != null and not (in_class and lesson == "ptu"):
		_ptu_stop()
	if not cine_active:
		elapsed += delta
	if is_host():
		_host_tick()
	if not (cine_active or diary_open):
		_local_tick(delta)
	_net_sync(delta)


func _host_tick() -> void:
	oy.yonet(get_process_delta_time())
	var base_t: float = maxf(SPAWN_TIMES[int(game_conf["difficulty"])] - (level - 1) * 2.0, 12.0)
	if level == HARD_LEVEL:
		base_t = 6.0
	if anomali == "uykusuz":
		base_t = 5.0
	for i in chasers.size():
		var c = chasers[i]
		if not c.active and elapsed > base_t + i * 10.0:
			var targets := alive_targets()
			if not targets.is_empty():
				var tpos: Array = []
				for tg in targets:
					tpos.append(tg.global_position)
				c.spawn_at(world.cell_center(world.spawn_cell(tpos, 8)))
	for i in chasers.size():
		var c = chasers[i]
		if not c.active:
			continue
		for id in status.keys():
			if status[id] != "alive":
				continue
			var n = _node_for(id)
			if n == null:
				continue
			if elapsed - float(return_t.get(id, -100.0)) < DONUS_KORUMA:
				continue
			if n.hidden:
				continue   # masanın altındaki oyuncu yakalanamaz
			if _hdist(n.global_position, c.global_position) < 1.1:
				# yakalanmak can götürmez: can, sınıfta kalınca gider (son canda da sınıfa gidilir)
				status[id] = "class"
				_send("_net_caught", [id, i, maxi(int(lives.get(id, UNLIMITED)), 1)])
	_check_end()


func _local_tick(delta: float) -> void:
	var me_alive: bool = status.get(my_id, "") == "alive"
	if in_class:
		_class_tick(delta)
		return
	stamina_bar.value = player.stamina
	_update_info_card()
	fart_bar.value = 10.0 - player.fart_cd
	if player.fart_cd > 0.0:
		fart_label.text = "F: Osuruk boost (%.1f sn)" % player.fart_cd
		fart_label.modulate.a = 0.45
	else:
		fart_label.text = "F: Osuruk boost HAZIR"
		fart_label.modulate.a = 1.0
	stamina_bar.modulate = Color(1, 0.4, 0.3) if player.exhausted else Color.WHITE

	if online:
		var a := 0
		for id in status:
			if status[id] == "alive":
				a += 1
		alive_label.text = "Backrooms'ta: %d / %d" % [a, status.size()]
	else:
		alive_label.text = _fmt_time(elapsed) if not mobil else ""

	if me_alive:
		for i in world.bottles.size():
			var b = world.bottles[i]
			if b != null and not _pending_bottles.has(i) and _hdist(b.global_position, player.global_position) < 0.9:
				_pending_bottles[i] = true
				_to_host("_req_bottle", [i])
		if mission:
			_mission_tick(delta)
		if not _escape_sent and task_stage >= 2 and world.entered_exit(player.global_position):
			_escape_sent = true
			_white_fade()
			_to_host("_req_escape")
		elif not _escape_sent and task_stage < 2 and _hdist(world.exit_pos, player.global_position) < 1.6:
			if _locked_msg_t <= 0.0:
				_locked_msg_t = 3.0
				_msg("Kapı kilitli.", 2.0)
				audio.cal("kapi_kapan", -10.0)
	_locked_msg_t = maxf(_locked_msg_t - delta, 0.0)
	_update_task_label()
	_update_body_sounds(delta)
	_story_tick(delta)
	oy.tick(delta, me_alive)
	_golge_t -= delta
	if _golge_t <= 0.0:
		_golge_t = 0.4
		world.golge_guncelle(player.global_position)

	var fear := 0.0
	var active_n := 0
	var chasing_near := false
	for c in chasers:
		if not c.active:
			continue
		active_n += 1
		var d := _hdist(c.global_position, player.global_position)
		var f := clampf(1.0 - d / 22.0, 0.0, 1.0)
		if c.chasing and d < 26.0:
			f = maxf(f, 0.5)
			chasing_near = true
		fear = maxf(fear, f)
	if active_n > _prev_active:
		_msg("Uzaklarda bir şey kıpırdadı...", 4.0)
	_prev_active = active_n
	if me_alive and chasing_near and not _prev_chasing:
		audio.sting()
		_msg("KOŞ.", 2.0)
	_prev_chasing = chasing_near
	if me_alive and chasing_near:
		audio.kovala = 2.5
	if not me_alive:
		fear *= 0.3

	korku = lerpf(korku, fear, 0.08)
	audio.drone_vol = fear * 0.45
	audio.heart_rate = 0.0 if fear < 0.15 else 1.0 + fear * 1.6
	player.shake = fear
	# 3. öğretmen (PTU) yaklaşırken her yer sallanır
	var quake := 0.0
	for c in chasers:
		if c.active and int(c.teacher_kind) == 2 and c.tex == null:
			var dq := _hdist(c.global_position, player.global_position)
			if dq < 20.0:
				quake = maxf(quake, 1.0 - dq / 20.0)
	player.quake = quake
	audio.quake_vol = quake * 0.6
	if quake > 0.0:
		player.shake = maxf(player.shake, quake * 3.0)
		if quake > 0.5 and not _quake_warned:
			_quake_warned = true
			_story_line("(Yer sallanıyor... bir şey yaklaşıyor.)", 3.5)
	elif quake <= 0.0:
		_quake_warned = false
	_scare_tick(delta, me_alive)
	_battery_tick(me_alive)


func _has_los(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _show_banner(text: String, sub: String = "") -> void:
	level_banner.text = text
	banner_sub.text = sub
	level_banner.modulate.a = 0.0
	banner_sub.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	_banner_tw = tw
	tw.tween_property(level_banner, "modulate:a", 1.0, 0.6)
	tw.tween_property(banner_sub, "modulate:a", 1.0, 1.2).set_delay(0.6)
	tw.chain().tween_interval(2.6)
	tw.chain().tween_property(level_banner, "modulate:a", 0.0, 1.2)
	tw.tween_property(banner_sub, "modulate:a", 0.0, 1.2)


func _net_sync(delta: float) -> void:
	if not online:
		return
	_sync_t -= delta
	if _sync_t > 0.0:
		return
	_sync_t = 0.05
	rpc("_pstate", player.global_position, player.rotation.y, player.flash_on, player.crouching, player.hidden)
	if multiplayer.is_server():
		var data := PackedFloat32Array()
		for c in chasers:
			var p: Vector3 = c.global_position
			data.append(p.x)
			data.append(p.y)
			data.append(p.z)
			data.append(1.0 if c.active else 0.0)
			data.append(1.0 if c.chasing else 0.0)
		rpc("_cstate", data)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _pstate(pos: Vector3, rot: float, is_flash: bool, is_crouch: bool, is_hidden: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if puppets.has(id):
		puppets[id].net_pos = pos
		puppets[id].net_rot = rot
		puppets[id].flash_on = is_flash
		puppets[id].crouching = is_crouch
		puppets[id].hidden = is_hidden


@rpc("authority", "call_remote", "unreliable_ordered")
func _cstate(data: PackedFloat32Array) -> void:
	if state != "play":
		return
	for i in chasers.size():
		var k := i * 5
		if k + 4 >= data.size():
			break
		var c = chasers[i]
		c.net_pos = Vector3(data[k], data[k + 1], data[k + 2])
		c.set_active_net(data[k + 3] > 0.5)
		c.chasing = data[k + 4] > 0.5


# ---------------------------------------------------------------- olaylar (host karar verir)

@rpc("any_peer", "call_remote", "reliable")
func _req_bottle(i: int) -> void:
	if not is_host() or state != "play":
		return
	if i >= 0 and i < world.bottles.size() and world.bottles[i] != null:
		_send("_net_bottle", [i, _sender()])


@rpc("authority", "call_local", "reliable")
func _net_bottle(i: int, id: int) -> void:
	if state != "play":
		return
	world.remove_bottle(i)
	if id == my_id:
		oy._al("su")
	else:
		_msg("%s badem suyu buldu." % _pname(id))


@rpc("any_peer", "call_remote", "reliable")
func _req_escape() -> void:
	if not is_host() or state != "play":
		return
	var id := _sender()
	if status.get(id, "") == "alive":
		status[id] = "escaped"
		_send("_net_escaped", [id, elapsed])


@rpc("authority", "call_local", "reliable")
func _net_escaped(id: int, t: float) -> void:
	if state != "play":
		return
	status[id] = "escaped"
	esc_times[id] = t
	if id == my_id:
		player.ghost = true
		_ach("kacis")
		if level == HARD_LEVEL:
			_ach("zor")
		if max_lives > 0 and not _caught_level:
			_ach("kusursuz")
		if kabus:
			_ach("kabus")
		if level >= MAX_LEVEL:
			_msg("SON KAPIYI BULDUN!", 4.0)
		elif online:
			_msg("Çıkışı buldun! Diğerleri bekleniyor (hayalet modundasın).", 6.0)
		else:
			_msg("Kapıdan geçtin! Katman %s'e gidiyorsun..." % level_name(level + 1), 3.0)
	else:
		if puppets.has(id):
			puppets[id].visible = false
		_msg("%s çıkışı buldu!" % _pname(id), 4.0)


@rpc("authority", "call_local", "reliable")
func _net_caught(id: int, ci: int, left: int) -> void:
	if state != "play":
		return
	lives[id] = left
	status[id] = "class" if left > 0 else "out"
	if id == my_id:
		if oy.dolap != null:
			oy.dolaptan_cik(true)
		_caught_level = true
		audio.sting()
		var c = chasers[ci] if ci >= 0 and ci < chasers.size() else null
		if c != null:
			_jumpscare(c)
		player.enabled = false
		var tok := _exam_token
		if left > 0:
			_msg("Yakalandın. Doğru sınıfa!" if ci >= 0 else "Gözlerin karardı...", 3.0)
			get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
				if state == "play" and tok == _exam_token and status.get(my_id, "") == "class":
					_enter_class(c)
			)
		else:
			player.ghost = true
			_msg(yenilgi if yenilgi != "" else "Bütün canların bitti.", 4.0)
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				if state == "play" and tok == _exam_token and menu.current == "":
					player.enabled = true
					if online:
						_msg("Elendin. Hayalet olarak diğerlerini izleyebilirsin.", 5.0)
			)
	else:
		if puppets.has(id):
			puppets[id].visible = false
		if left > 0:
			_msg("%s yakalandı, şimdi sınıfta." % _pname(id), 4.0)
		else:
			_msg("%s bu katmanda elendi!" % _pname(id), 4.0)


func _jumpscare(c) -> void:
	if c != null and c.tex == null and int(c.teacher_kind) >= 0:
		_face_scare(int(c.teacher_kind), 1.0)
	elif c != null and c.custom_model != null and _model_monster != null:
		_monster_scare(1.0)
	var fl := create_tween()
	flash.color = Color(0.6, 0.0, 0.0, 0.85)
	fl.tween_property(flash, "color", Color(0.6, 0.0, 0.0, 0.0), 1.2)
	if c != null and c.tex != null:
		scare.texture = c.tex
		scare.visible = true
		scare.pivot_offset = scare.size * 0.5
		scare.scale = Vector2(0.6, 0.6)
		var tw := create_tween()
		tw.tween_property(scare, "scale", Vector2(1.6, 1.6), 0.9)
		tw.tween_callback(func() -> void: scare.visible = false)


func _check_end() -> void:
	if state != "play" or _ending:
		return
	for id in status:
		if status[id] == "alive" or status[id] == "class":
			return
	_ending = true
	var any_escaped := false
	for id in status:
		if status[id] == "escaped":
			any_escaped = true
	var total := run_time + elapsed
	if any_escaped and level < MAX_LEVEL:
		var nl := level + 1
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if state == "play" and _ending:
				_start_level(nl, total)
		)
		return
	var results := {}
	for id in status:
		results[id] = [_pname(id), status[id], float(esc_times.get(id, -1.0))]
	var lv := level
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if state == "play" and _ending:
			_send("_net_game_over", [results, total, any_escaped, lv])
	)


@rpc("authority", "call_local", "reliable")
func _net_game_over(results: Dictionary, total: float, won: bool, lv: int) -> void:
	if state != "play":
		return
	state = "over"
	_ending = false
	if player != null:
		player.enabled = false
	hud_game.visible = false
	audio.drone_vol = 0.0
	audio.heart_rate = 0.0
	audio.breath_level = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var head := ""
	if won:
		head = "BACKROOMS'TAN KAÇTIN!\n\nSonsuz koridorun sonundaki kapıdan geçtin.\nElif kapıyı senin için tuttu, Tahir."
	elif online:
		head = "OYUN BİTTİ\n\nKatman %s'te herkes elendi." % level_name(lv)
	else:
		head = "YENİLDİN\n\n%s\nTahir de duvarlara kazınan isimlerden biri oldu." % (yenilgi if yenilgi != "" else "Katman %s'te bütün canların bitti." % level_name(lv))
	yenilgi = ""
	var lines := PackedStringArray()
	if online:
		var ids := results.keys()
		ids.sort()
		for id in ids:
			var r: Array = results[id]
			var st := str(r[1])
			var txt := st
			if st == "escaped":
				txt = "kaçtı"
			elif st == "out":
				txt = "elendi"
			elif st == "left":
				txt = "oyundan ayrıldı"
			lines.append("%s  -  %s" % [str(r[0]), txt])
	var text := head
	if lines.size() > 0:
		text += "\n\n" + "\n".join(lines)
	text += "\n\nMod: %s     Toplam süre: %s" % [MOD_ADLARI[clampi(int(game_conf.get("mode", 0)), 0, 2)], _fmt_time(total)]
	text += "\nElif'in günlüğü: %d / %d sayfa" % [_pages_found(), Story.PAGE_COUNT]
	if won:
		cfg["progress"] = 1
		_son = "uyanis"
		_son_kaydet("uyanis")
		if not online:
			_write_slot(1, true)
		save_settings()
	if won and lv >= MAX_LEVEL and bool(cfg["cinematics"]) and world != null:
		_play_ending(text)
	else:
		menu.show_results(text, is_host())


# ================================================================ osuruk boostu

func _on_fart() -> void:
	if _stat_add("farts", 1.0) >= 25.0:
		_ach("osuruk25")
	audio.fart(0.4)
	_on_player_noise(25.0)
	var back: Vector3 = player.transform.basis.z
	back.y = 0.0
	_spawn_fart_cloud(player.global_position + back.normalized() * 0.35, back.normalized())
	player.shake = maxf(player.shake, 0.7)
	player.cam.fov += 7.0
	if online:
		rpc("_pfart", player.global_position)


@rpc("any_peer", "call_remote", "unreliable")
func _pfart(pos: Vector3) -> void:
	if world == null or state != "play":
		return
	_spawn_fart_cloud(pos)
	if player != null:
		var d := _hdist(pos, player.global_position)
		if d < 25.0:
			audio.fart(0.35 * (1.0 - d / 25.0))


func _spawn_fart_cloud(pos: Vector3, yon: Vector3 = Vector3.ZERO) -> void:
	FX.gaz(world, pos + Vector3(0, 0.85, 0), yon, mobil or int(cfg["quality"]) == 0)


# ================================================================ sınıf ve sınav

const PHYS := [
	["Deniz seviyesinde su kaç °C'de kaynar?", "100", "50", "0", "200"],
	["Suyun donma noktası kaç °C'dir?", "0", "100", "-50", "32"],
	["Kuvvetin birimi nedir?", "Newton", "Joule", "Watt", "Volt"],
	["Elektrik akımının birimi nedir?", "Amper", "Ohm", "Metre", "Kelvin"],
	["Dünya'da yerçekimi ivmesi yaklaşık kaç m/s²'dir?", "9,8", "1", "3,5", "98"],
	["Hangisi daha hızlı yayılır?", "Işık", "Ses", "İkisi eşit", "Rüzgar"],
	["Hızın birimi hangisidir?", "m/s", "kg", "°C", "Newton"],
	["Mıknatıslar hangi metali çeker?", "Demir", "Altın", "Bakır", "Alüminyum"],
	["Enerjinin birimi nedir?", "Joule", "Metre", "Saniye", "Amper"],
]

const CHEM := [
	["Suyun kimyasal formülü nedir?", "H2O", "CO2", "O2", "NaCl"],
	["Sofra tuzunun formülü nedir?", "NaCl", "H2O", "CO2", "HCl"],
	["Oksijenin sembolü nedir?", "O", "Ok", "Ox", "G"],
	["Altının sembolü nedir?", "Au", "Al", "Ag", "Gd"],
	["Demirin sembolü nedir?", "Fe", "De", "Ir", "F"],
	["Havada en çok bulunan gaz hangisidir?", "Azot", "Oksijen", "Karbondioksit", "Helyum"],
	["pH değeri 7 olan madde nasıldır?", "Nötr", "Asidik", "Bazik", "Radyoaktif"],
	["Karbondioksitin formülü nedir?", "CO2", "CO", "C2O", "O2"],
	["Maddenin en küçük yapı taşı nedir?", "Atom", "Hücre", "Molekül zinciri", "Kristal"],
	["Gümüşün sembolü nedir?", "Ag", "Au", "Gm", "Si"],
	["Hidrojenin sembolü nedir?", "H", "Hd", "He", "Hy"],
	["Sirke nasıl bir maddedir?", "Asit", "Baz", "Metal", "Soy gaz"],
	["Periyodik tabloda ilk element hangisidir?", "Hidrojen", "Helyum", "Oksijen", "Karbon"],
	["Buzun erimesi ne tür bir değişimdir?", "Fiziksel", "Kimyasal", "Nükleer", "Biyolojik"],
]

const BIO := [
	["Bitkiler besinlerini hangi olayla üretir?", "Fotosentez", "Sindirim", "Terleme", "Mayalanma"],
	["Kanı vücuda pompalayan organ hangisidir?", "Kalp", "Akciğer", "Böbrek", "Mide"],
	["İnsanda kaç kromozom bulunur?", "46", "23", "12", "100"],
	["Hücrenin enerji santrali hangisidir?", "Mitokondri", "Ribozom", "Çekirdek", "Koful"],
	["Solunumda gaz alışverişi hangi organda olur?", "Akciğer", "Karaciğer", "Kalp", "Bağırsak"],
	["Yetişkin bir insanda kaç kemik vardır?", "206", "106", "306", "56"],
	["Kemikler için en önemli mineral hangisidir?", "Kalsiyum", "Altın", "Kurşun", "Neon"],
	["Canlıların en küçük yapı birimi nedir?", "Hücre", "Organ", "Doku", "Sistem"],
	["Kanı temizleyen organ hangisidir?", "Böbrek", "Mide", "Kalp", "Dalak"],
	["Kalıtım bilgisini taşıyan molekül hangisidir?", "DNA", "ATP", "Glikoz", "Nişasta"],
	["Kırmızı kan hücresine ne denir?", "Alyuvar", "Akyuvar", "Kan pulcuğu", "Nöron"],
	["Sinir sisteminin merkezi hangisidir?", "Beyin", "Mide", "Karaciğer", "Pankreas"],
	["Bitkiler fotosentezde hangi gazı alır?", "Karbondioksit", "Oksijen", "Azot", "Helyum"],
	["Kurbağa hangi canlı grubundadır?", "İki yaşamlı", "Sürüngen", "Memeli", "Balık"],
]

const ENG := [
	["\"Elma\" İngilizcede nedir?", "Apple", "Orange", "Pear", "Grape"],
	["\"Book\" ne demektir?", "Kitap", "Kalem", "Defter", "Masa"],
	["\"Ben öğrenciyim\" cümlesinin doğrusu hangisi?", "I am a student.", "I is a student.", "I are a student.", "Me am student."],
	["\"Kapı\" İngilizcede nedir?", "Door", "Window", "Floor", "Wall"],
	["\"Go\" fiilinin geçmiş hali nedir?", "Went", "Goed", "Gone to", "Going"],
	["\"She ___ a teacher.\" boşluğa ne gelir?", "is", "are", "am", "be"],
	["\"Karanlık\" İngilizcede nedir?", "Dark", "Light", "Dirty", "Deep"],
	["\"Help!\" ne demektir?", "İmdat!", "Merhaba!", "Hoşça kal!", "Dur!"],
	["\"Exit\" ne demektir?", "Çıkış", "Giriş", "Asansör", "Merdiven"],
	["\"Run\" ne demektir?", "Koşmak", "Yürümek", "Uyumak", "Okumak"],
	["\"They ___ playing.\" boşluğa ne gelir?", "are", "is", "am", "was"],
	["\"Yellow\" hangi renktir?", "Sarı", "Mavi", "Yeşil", "Kırmızı"],
	["\"Wall\" ne demektir?", "Duvar", "Tavan", "Zemin", "Kapı"],
	["\"Afraid\" ne demektir?", "Korkmuş", "Mutlu", "Yorgun", "Aç"],
]

const PE_MOVES := [
	{"key": KEY_W, "label": "W", "text": "İleri adım at"},
	{"key": KEY_S, "label": "S", "text": "Geri adım at"},
	{"key": KEY_A, "label": "A", "text": "Sola kay"},
	{"key": KEY_D, "label": "D", "text": "Sağa kay"},
	{"key": KEY_SPACE, "label": "BOŞLUK", "text": "Zıpla"},
	{"key": KEY_C, "label": "C", "text": "Çömel"},
	{"key": KEY_Q, "label": "Q", "text": "Kendi etrafında dön"},
]
const PE_COUNT := 8
const PE_KOL := {KEY_W: ["move_forward", "L ↑"], KEY_S: ["move_back", "L ↓"], KEY_A: ["move_left", "L ←"], KEY_D: ["move_right", "L →"], KEY_SPACE: ["jump", "A"], KEY_C: ["crouch", "B"], KEY_Q: ["throw", "RB"]}
const PTU_TIME := 120.0
const LESSONS := ["kimya", "biyoloji", "ptu", "beden", "ingilizce"]
const LESSON_NAMES := {
	"ptu": "PTU",
	"kimya": "KİMYA",
	"biyoloji": "BİYOLOJİ",
	"ingilizce": "İNGİLİZCE",
	"beden": "BEDEN EĞİTİMİ",
}
const TEACHER_NAMES := {
	"ptu": "PTU Öğretmeni",
	"kimya": "Kimya Öğretmeni",
	"biyoloji": "Biyoloji Öğretmeni",
	"ingilizce": "İngilizce Öğretmeni",
	"beden": "Beden Öğretmeni",
}

var lesson := ""
var _teacher_enter_t := 0.0
var ptu_phone: Control
var _ptu_x := 0.5
var _ptu_blocks: Array = []
var _ptu_spawn := 0.0
var _ptu_score := 0
var _ptu_best := 0
var _ptu_look := 0.0          # >0: öğretmen sana bakıyor
var _ptu_warn := 0.0          # >0: dönmek üzere
var _ptu_next_look := 15.0
var _ptu_hit_t := 0.0
var exam_done := false
var pe_active := false
var pe_waiting := false
var pe_seq: Array = []
var pe_idx := 0
var pe_ok := 0
var pe_time := 0.0
var pe_base := Vector3.ZERO


func _build_exam_ui() -> void:
	exam_panel = PanelContainer.new()
	exam_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	exam_panel.offset_left = -400
	exam_panel.offset_right = 400
	exam_panel.offset_top = -330
	exam_panel.offset_bottom = -30
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.1, 0.07, 0.92)
	sb.border_color = Color(0.85, 0.8, 0.55, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	exam_panel.add_theme_stylebox_override("panel", sb)
	exam_panel.visible = false
	hud.add_child(exam_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	exam_panel.add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	exam_head = Label.new()
	exam_head.add_theme_font_size_override("font_size", 20)
	exam_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(exam_head)
	exam_timer = Label.new()
	exam_timer.add_theme_font_size_override("font_size", 20)
	exam_timer.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	top.add_child(exam_timer)

	exam_q = Label.new()
	exam_q.add_theme_font_size_override("font_size", 28)
	exam_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exam_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exam_q.custom_minimum_size = Vector2(760, 0)
	vb.add_child(exam_q)

	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	vb.add_child(g)
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(374, 52)
		b.add_theme_font_size_override("font_size", 22)
		g.add_child(b)
		exam_btns.append(b)

	exam_fb = Label.new()
	exam_fb.add_theme_font_size_override("font_size", 22)
	exam_fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exam_fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exam_fb.custom_minimum_size = Vector2(760, 0)
	vb.add_child(exam_fb)


func _enter_class(c) -> void:
	# açık kalmış pencere sınıfı kilitlemesin
	_close_diary_now()
	if chat_open:
		_close_chat()
	if oy.tus_acik():
		oy._tus_panel.visible = false
	if oy.emote.acik:
		oy.emote.kapat()
	player.bakis_kapali = false
	in_class = true
	_exam_token += 1
	exam_done = false
	pe_active = false
	pe_waiting = false
	_caught_level = true
	_ach("yakalan")
	var kind := randi() % Teacher.COUNT
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	level_banner.modulate.a = 0.0
	banner_sub.modulate.a = 0.0
	if c != null and int(c.teacher_kind) >= 0:
		kind = int(c.teacher_kind)
	lesson = str(Teacher.LESSON_OF[kind])
	class_time = PTU_TIME if lesson == "ptu" else CLASS_TIME
	player.enabled = false
	if player.crouching:
		player._set_crouch(false)
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.head.rotation.x = -0.08
	player.head.rotation.z = 0.0
	player.head.position.y = 1.6
	player.shake = 0.0
	player.quake = 0.0
	audio.quake_vol = 0.0
	audio.drone_vol = 0.0
	audio.heart_rate = 0.0
	audio.breath_level = 0.0
	var outdoor := lesson == "beden"
	if outdoor:
		player.global_position = world.garden_spot
		player.head.rotation.x = -0.12
	else:
		player.global_position = world.class_seat
	if teacher != null and is_instance_valid(teacher):
		teacher.queue_free()
	var t = ChaserScript.new()
	t.teacher_kind = kind
	t.aura = false
	world.add_child(t)
	t.global_position = world.garden_coach_pos if outdoor else world.class_teacher_pos
	t.rotation.y = PI
	t.visible = true
	teacher = t
	hud_game.visible = false
	exam_panel.visible = outdoor
	if not outdoor and not _class_seen:
		_class_seen = true
		_story_line("Tahir: Bu sınıf... bizim okulun aynısı. Duvarda bir KAYIP afişi var: Elif Y.", 7.0)
	_set_buttons_visible(false)
	if outdoor:
		if menu.current == "":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_start_pe()
	else:
		sinif.basla(lesson, t)


## Öğretmen modelinin yürüme / bekleme hareketi
func hoca_anim(t: Node3D, hiz: float) -> void:
	if t.has_method("elle_anim"):
		t.elle_anim(hiz)


## Kopyada ya da kaçarken yakalanmak: can sayılmaz, oyun biter
func direkt_yenil(sebep: String) -> void:
	yenilgi = sebep
	_exam_token += 1
	player.enabled = false
	pe_active = false
	pe_waiting = false
	class_time = 999.0
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if state != "play":
			return
		in_class = false
		sinif.temizle()
		_ptu_stop()
		exam_panel.visible = false
		if online:
			# elenen oyuncu hayalet olarak koridorlara döner, sırada kilitli kalmaz
			player.frozen = false
			player.head.position.y = 1.6
			player.cam.fov = player.base_fov
			player.cam.position.x = 0.0
			if teacher != null and is_instance_valid(teacher):
				teacher.queue_free()
			teacher = null
			hud_game.visible = true
			_uzaga_isinla()
			if menu.current == "":
				_fare_yakala()
		_to_host("_req_yenil")
	)


@rpc("any_peer", "call_remote", "reliable")
func _req_yenil() -> void:
	if not is_host() or state != "play":
		return
	var id := _sender()
	lives[id] = 0
	status[id] = "out"
	_send("_net_caught", [id, -1, 0])


func _class_tick(delta: float) -> void:
	if lesson != "beden":
		sinif.tick(delta)
		return
	class_time -= delta
	var t := maxi(int(ceil(class_time)), 0)
	exam_timer.text = "%02d:%02d" % [t / 60, t % 60]
	if teacher != null and is_instance_valid(teacher):
		var tp: Vector3 = world.garden_coach_pos
		teacher.global_position = Vector3(tp.x + sin(elapsed * 0.6) * 0.9, tp.y, tp.z)
		teacher.rotation.y = PI
		hoca_anim(teacher, 0.0)
	if pe_active and pe_waiting:
		pe_time -= delta
		exam_fb.text = "%.1f sn" % maxf(pe_time, 0.0)
		if pe_time <= 0.0:
			_pe_result(false)
	if class_time <= 0.0:
		_leave_class("Ders bitti.", false)


func _set_buttons_visible(on: bool) -> void:
	for b in exam_btns:
		b.visible = on


func _bank_qs(bank: Array, subject: String, n: int) -> Array:
	var idx: Array = range(bank.size())
	idx.shuffle()
	var out: Array = []
	for k in mini(n, idx.size()):
		var item: Array = bank[idx[k]]
		var opts: Array = item.slice(1)
		opts.shuffle()
		out.append({"subject": subject, "q": str(item[0]), "options": opts, "answer": str(item[1])})
	return out


func _exam_outcome(pct: int) -> void:
	var tok := _exam_token
	if pct >= PASS_PCT:
		_ach("gecer")
		if pct >= 100:
			_ach("tam")
		exam_fb.text = "Geçtin."
		if world.board_label != null:
			world.board_label.text = "AFERİN\n%%%d" % pct
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if tok == _exam_token and in_class:
				_leave_class("Geçtin.")
		)
	else:
		exam_fb.text = "Olmadı. Hoca başını salladı."
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if tok == _exam_token and in_class:
				oy.akil = maxf(oy.akil - 25.0, 6.0)
				_leave_class("Dersten kaldın.", false)
		)


func _start_pe() -> void:
	pe_active = true
	pe_seq.clear()
	for k in PE_COUNT:
		pe_seq.append(PE_MOVES[randi() % PE_MOVES.size()])
	pe_idx = 0
	pe_ok = 0
	pe_base = player.global_position
	exam_head.text = "BEDEN EĞİTİMİ"
	exam_q.text = "Öğretmenin söylediği tuşa zamanında bas!"
	exam_fb.text = "Hazırlan...  %d hareketten en az %d doğru yap." % [PE_COUNT, ceili(PE_COUNT * PASS_PCT / 100.0)]
	var tok := _exam_token
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if tok == _exam_token and in_class:
			_pe_next()
	)


func _pe_next() -> void:
	if pe_idx >= pe_seq.size():
		_pe_finish()
		return
	var m: Dictionary = pe_seq[pe_idx]
	exam_head.text = "BEDEN EĞİTİMİ  -  Hareket %d / %d" % [pe_idx + 1, pe_seq.size()]
	exam_q.text = "[ %s ]   %s" % [PE_KOL[int(m["key"])][1] if kol.etkin else m["label"], m["text"]]
	pe_time = maxf(3.0 - pe_idx * 0.15, 1.8)
	pe_waiting = true


func _pe_result(ok: bool) -> void:
	if not pe_waiting:
		return
	pe_waiting = false
	var m: Dictionary = pe_seq[pe_idx]
	if ok:
		pe_ok += 1
		exam_fb.text = "Güzel!"
		_pe_animate(int(m["key"]))
	else:
		exam_fb.text = "Olmadı! Doğru tuş: %s" % m["label"]
	pe_idx += 1
	var tok := _exam_token
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if tok == _exam_token and in_class:
			_pe_next()
	)


func _pe_animate(key: int) -> void:
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var tw := create_tween()
	match key:
		KEY_W:
			tw.tween_property(player, "global_position", pe_base + fwd * 0.8, 0.25)
		KEY_S:
			tw.tween_property(player, "global_position", pe_base - fwd * 0.8, 0.25)
		KEY_A:
			tw.tween_property(player, "global_position", pe_base - right * 0.8, 0.25)
		KEY_D:
			tw.tween_property(player, "global_position", pe_base + right * 0.8, 0.25)
		KEY_SPACE:
			tw.tween_property(player, "global_position", pe_base + Vector3(0, 0.8, 0), 0.25)
		KEY_C:
			tw.tween_property(player.head, "position:y", 0.9, 0.25)
			tw.tween_interval(0.2)
			tw.tween_property(player.head, "position:y", 1.6, 0.25)
		KEY_Q:
			tw.tween_property(player, "rotation:y", player.rotation.y + TAU, 0.6)
	tw.tween_property(player, "global_position", pe_base, 0.25)


func _pe_finish() -> void:
	pe_active = false
	exam_done = true
	var pct := pe_ok * 100 / maxi(pe_seq.size(), 1)
	exam_head.text = "BEDEN EĞİTİMİ SONUCU"
	exam_q.text = "%d / %d hareket doğru  (%%%d)" % [pe_ok, pe_seq.size(), pct]
	_exam_outcome(pct)


## Yaratığa yakalandın: gözünü haritanın uzak bir köşesinde açarsın
## gecti = false: ders bir can götürür; son can da gittiyse oyun biter
func _leave_class(text: String, gecti: bool = true) -> void:
	if not gecti and son_can():
		direkt_yenil("Sınıfta kaldın ve son canın da gitti.")
		return
	if not gecti and max_lives > 0:
		text += "  Kalan can: %d / %d" % [int(lives.get(my_id, max_lives)) - 1, max_lives]
	in_class = false
	pe_active = false
	pe_waiting = false
	player.frozen = false
	player.head.position.y = 1.6
	player.rotation.y = 0.0
	_exam_token += 1
	exam_panel.visible = false
	sinif.temizle()
	player.cam.fov = player.base_fov
	player.cam.position.x = 0.0
	audio.heart_rate = 0.0
	_ptu_stop()
	var left_kind := Teacher.kind_of_lesson(lesson)
	if teacher != null and is_instance_valid(teacher):
		teacher.queue_free()
	teacher = null
	_unlock_teacher_file(left_kind)
	_uzaga_isinla()
	player.head.rotation.x = 0.0
	hud_game.visible = true
	if menu.current == "":
		player.enabled = true
		_fare_yakala()
	_prev_chasing = false
	_msg(text, 5.0)
	_to_host("_req_return", [gecti])


## Can sistemi açık ve elimde tek can mı kaldı?
func son_can() -> bool:
	return max_lives > 0 and int(lives.get(my_id, max_lives)) <= 1


## Akıl sıfırlanınca da sınıfta uyanırsın (katman başına bir kez)
func akil_dersi() -> void:
	if state != "play" or in_class or status.get(my_id, "") != "alive":
		return
	status[my_id] = "class"
	_send("_net_caught", [my_id, -1, maxi(int(lives.get(my_id, UNLIMITED)), 1)])


func _uzaga_isinla() -> void:
	# Çıkıştan uzak ve kovalayanlardan uzak bir hücre seç
	var best_cell: Vector2i = world.start_cell
	var dist: Dictionary = world.bfs_dist(world.world_to_cell(world.exit_pos))
	var maxd := 0
	for k in dist:
		maxd = maxi(maxd, int(dist[k]))
	var best_score := -INF
	for k in dist:
		if int(dist[k]) < int(maxd * 0.6):
			continue
		if k == world.guvenli or world.gecersiz.has(k):
			continue
		var cp: Vector3 = world.cell_center(k)
		var md := 1000.0
		for c in chasers:
			if c.active:
				md = minf(md, _hdist(c.global_position, cp))
		var score := minf(md, 20.0) + float(dist[k]) * 0.5 + randf() * 3.0
		if score > best_score:
			best_score = score
			best_cell = k
	player.global_position = world.cell_center(best_cell) + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO


@rpc("any_peer", "call_remote", "reliable")
func _req_return(gecti: bool) -> void:
	if not is_host() or state != "play":
		return
	var id := _sender()
	if status.get(id, "") == "class":
		status[id] = "alive"
		return_t[id] = elapsed
		var kalan := int(lives.get(id, UNLIMITED))
		if not gecti and max_lives > 0:
			kalan -= 1
		_send("_net_returned", [id, kalan])


@rpc("authority", "call_local", "reliable")
func _net_returned(id: int, kalan: int) -> void:
	if state != "play":
		return
	lives[id] = kalan
	status[id] = "alive"
	return_t[id] = elapsed
	if id != my_id:
		if puppets.has(id):
			puppets[id].visible = true
		_msg("%s sınıftan çıkıp Backrooms'a döndü." % _pname(id), 3.0)



# ================================================================ internet (UPnP ile port açma)

var internet_host := false
var upnp: UPNP
var public_ip := ""
var upnp_status := ""
var _upnp_thread: Thread
var _ip_http: HTTPRequest


func _start_upnp() -> void:
	upnp_status = "Router'da port açılıyor (UPnP)..."
	_upnp_thread = Thread.new()
	_upnp_thread.start(_upnp_work)


func _upnp_work() -> void:
	var u := UPNP.new()
	var ok := false
	var ip := ""
	var err := u.discover(2000, 2, "InternetGatewayDevice")
	if err == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() != null and u.get_gateway().is_valid_gateway():
		var r := u.add_port_mapping(PORT, PORT, "Backrooms", "UDP", 0)
		ok = r == UPNP.UPNP_RESULT_SUCCESS
		ip = u.query_external_address()
	call_deferred("_upnp_done", u, ok, ip)


func _upnp_done(u: UPNP, ok: bool, ip: String) -> void:
	if _upnp_thread != null:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null
	if not internet_host or state == "menu":
		if ok:
			u.delete_port_mapping(PORT, "UDP")
		return
	if ok:
		upnp = u
		public_ip = ip
		upnp_status = "Port otomatik açıldı (UDP %d). Hazırsın!" % PORT
	else:
		upnp = null
		upnp_status = "Router otomatik port açmaya izin vermedi (UPnP kapalı olabilir)."
		_fetch_public_ip()
	_refresh_lobby()


func _fetch_public_ip() -> void:
	if _ip_http == null:
		_ip_http = HTTPRequest.new()
		add_child(_ip_http)
		_ip_http.request_completed.connect(_on_ip_fetched)
	_ip_http.request("https://api.ipify.org")


func _on_ip_fetched(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and internet_host:
		public_ip = body.get_string_from_utf8().strip_edges()
		_refresh_lobby()


func _remove_upnp() -> void:
	if upnp != null:
		upnp.delete_port_mapping(PORT, "UDP")
		upnp = null


func _exit_tree() -> void:
	if _upnp_thread != null and _upnp_thread.is_started():
		_upnp_thread.wait_to_finish()
	_remove_upnp()


# ================================================================ sohbet

var chat_log: Array = []
var chat_box: Label
var chat_edit: LineEdit
var chat_open := false
var _chat_show_t := 0.0


func _build_chat_ui() -> void:
	chat_box = Label.new()
	chat_box.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chat_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_box.offset_left = 30
	chat_box.offset_right = 560
	chat_box.offset_top = -380
	chat_box.offset_bottom = -170
	chat_box.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	chat_box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_box.add_theme_font_size_override("font_size", 17)
	chat_box.add_theme_color_override("font_color", Color(1, 1, 1))
	chat_box.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	chat_box.add_theme_constant_override("shadow_offset_x", 1)
	chat_box.add_theme_constant_override("shadow_offset_y", 1)
	chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_box.visible = false
	hud.add_child(chat_box)

	chat_edit = LineEdit.new()
	chat_edit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_edit.offset_left = 30
	chat_edit.offset_right = 560
	chat_edit.offset_top = -164
	chat_edit.offset_bottom = -132
	chat_edit.max_length = 200
	chat_edit.placeholder_text = "Mesaj yaz, Enter ile gönder (Esc: kapat)"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.7)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(6)
	chat_edit.add_theme_stylebox_override("normal", sb)
	chat_edit.add_theme_stylebox_override("focus", sb)
	chat_edit.visible = false
	chat_edit.text_submitted.connect(func(t: String) -> void:
		send_chat(t)
		_close_chat()
	)
	hud.add_child(chat_edit)


func send_chat(text: String) -> void:
	var t := text.strip_edges()
	if t == "" or not online:
		return
	rpc("_chat", t.substr(0, 200))


@rpc("any_peer", "call_local", "reliable")
func _chat(text: String) -> void:
	var id := _sender()
	chat_log.append("%s: %s" % [_pname(id), text.substr(0, 200)])
	while chat_log.size() > 40:
		chat_log.pop_front()
	_chat_show_t = 10.0
	_update_chat_views()


func _update_chat_views() -> void:
	var last: Array = chat_log.slice(maxi(chat_log.size() - 7, 0))
	if chat_box != null:
		chat_box.text = "\n".join(PackedStringArray(last))
	menu.set_chat(chat_log)


func _open_chat() -> void:
	if not online or chat_open:
		return
	chat_open = true
	chat_edit.visible = true
	chat_edit.text = ""
	chat_edit.grab_focus()
	if player != null:
		player.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_chat() -> void:
	if not chat_open:
		return
	chat_open = false
	chat_edit.release_focus()
	chat_edit.visible = false
	if state == "play" and menu.current == "" and not (in_class and lesson == "beden"):
		if player != null:
			player.enabled = true
		_fare_yakala()


func _input(event) -> void:
	if oy.tus_acik():
		if event is InputEventKey and event.pressed and not event.echo:
			oy.tus_klavye(event)
			get_viewport().set_input_as_handled()
		return
	if oy.emote.acik:
		if event is InputEventMouseMotion:
			oy.emote.oynat(event.relative)
		if event.is_action_released("emote"):
			_emote_bitir()
		return
	# Sinematik: atla
	if cine != null and (cine.playing or cine.credits_playing):
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("jump") or (mobil and event is InputEventScreenTouch and event.pressed):
			cine.skip()
			get_viewport().set_input_as_handled()
		return
	# Günlük sayfası okunurken: kapat
	if diary_open:
		var close: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")
		if event is InputEventMouseButton and event.pressed:
			close = true
		if close:
			_close_diary()
			get_viewport().set_input_as_handled()
		return
	if chat_open and event.is_action_pressed("ui_cancel"):
		_close_chat()
		get_viewport().set_input_as_handled()
		return
	# Beden eğitimi: doğru tuşa bas
	if in_class and pe_active and pe_waiting and not chat_open and menu.current == "":
		if event is InputEventKey and event.pressed and not event.echo:
			var m: Dictionary = pe_seq[pe_idx]
			if event.physical_keycode == KEY_ESCAPE:
				return
			_pe_result(event.physical_keycode == int(m["key"]))
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
			for k in PE_KOL:
				if pe_waiting and event.is_action_pressed(PE_KOL[k][0]):
					_pe_result(k == int(pe_seq[pe_idx]["key"]))


func _emote_bitir() -> void:
	player.bakis_kapali = false
	oy.hareket_yap(oy.emote.kapat())


func _tick_chat(delta: float) -> void:
	if chat_box == null:
		return
	_chat_show_t = maxf(_chat_show_t - delta, 0.0)
	chat_box.visible = online and state == "play" and (chat_open or _chat_show_t > 0.0) and chat_log.size() > 0



# ================================================================ bağlantı yardımcıları

var _connect_t := 0.0
var _reg_t := -1.0
var _join_target := ""


func _tick_connecting(delta: float) -> void:
	if state != "connecting":
		return
	if _reg_t >= 0.0:
		# Bağlandık ama lobi bilgisi gelmedi: kaydı tekrar gönder
		_reg_t -= delta
		_connect_t += delta
		if _reg_t <= 0.0:
			_reg_t = 3.0
			rpc_id(1, "_register", str(cfg["name"]))
		if _connect_t > 15.0:
			leave_to_menu("Sunucuya bağlandı ama lobi bilgisi gelmedi.\nİki oyuncunun da oyunun aynı (en son) sürümünü kullandığından emin ol.")
		return
	_connect_t += delta
	if _connect_t > 12.0:
		leave_to_menu("Sunucuya ulaşılamadı (%s).\n\nKontrol et:\n- IP adresi doğru mu?\n- Host oyunu kurdu mu, lobide mi?\n- Host'un Windows güvenlik duvarı izin verdi mi?\n  (Host: Lobi > Güvenlik Duvarı İzni)\n- İnternetten bağlanıyorsan port 7777 (UDP) açık mı,\n  ya da Radmin VPN / ZeroTier kullanıyor musunuz?" % _join_target)


func _local_ip_list() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


## Host'un adreslerinden, bizimle aynı alt ağda olanı seç (sanal ağ kartlarına takılmamak için).
func _pick_reachable_ip(src_ip: String, host_ips: PackedStringArray) -> String:
	var mine := _local_ip_list()
	for h in host_ips:
		var hs: String = h
		var hp: String = hs.substr(0, hs.rfind("."))
		for m in mine:
			var ms: String = m
			if ms.substr(0, ms.rfind(".")) == hp:
				return hs
	return src_ip


func allow_firewall() -> void:
	if OS.get_name() != "Windows" or OS.has_feature("editor"):
		return
	cfg["fw_done"] = true
	save_settings()
	# Yönetici izni (UAC) penceresi açılır: UDP 7777-7778'e gelen bağlantılara izin verir.
	var cmd := "Start-Process -FilePath netsh -Verb RunAs -WindowStyle Hidden -ArgumentList 'advfirewall firewall add rule name=BackroomsUDP dir=in action=allow protocol=UDP localport=7777-7778'"
	OS.create_process("powershell.exe", ["-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-Command", cmd])


func create_desktop_shortcut(show_msg: bool) -> void:
	if OS.get_name() != "Windows" or OS.has_feature("editor"):
		if show_msg:
			menu.show_status("Kısayol sadece Windows'ta oluşturulabilir.", "settings")
		return
	var exe_raw := OS.get_executable_path()
	var exe := exe_raw.replace("/", "\\")
	var dir := exe_raw.get_base_dir().replace("/", "\\")
	var desk := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).replace("/", "\\")
	var lnk := desk + "\\Backrooms.lnk"
	# Masaüstündeki "Backrooms Başlat.bat" varsa kısayolu o yönetir (her zaman en yeni sürüm)
	if not show_msg and FileAccess.file_exists(desk + "\\Backrooms Başlat.bat"):
		return
	var cmd := "$s=(New-Object -ComObject WScript.Shell).CreateShortcut('%s');$s.TargetPath='%s';$s.WorkingDirectory='%s';$s.IconLocation='%s,0';$s.Description='Backrooms';$s.Save()" % [lnk.replace("'", "''"), exe.replace("'", "''"), dir.replace("'", "''"), exe.replace("'", "''")]
	cfg["shortcut_done"] = true
	save_settings()
	var args := PackedStringArray(["-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-Command", cmd])
	if not show_msg:
		OS.create_process("powershell.exe", args)
		return
	var out: Array = []
	var code := OS.execute("powershell.exe", args, out)
	if show_msg:
		if code == 0:
			menu.show_status("Masaüstüne 'Backrooms' kısayolu oluşturuldu.", "settings")
		else:
			menu.show_status("Kısayol oluşturulamadı. Oyun klasöründeki 'Masaustune_Kisayol_Olustur.bat' dosyasını çalıştırabilirsin.", "settings")



# ================================================================ görev modu

func _mission_tick(_delta: float) -> void:
	if task_stage == 0:
		for i in world.fuses.size():
			var f = world.fuses[i]
			if f != null and not _pending_fuses.has(i) and _hdist(f.global_position, player.global_position) < 1.0:
				_pending_fuses[i] = true
				_to_host("_req_fuse", [i])


func _update_task_label() -> void:
	pass   # görev metnini artık gosterge.gd çiziyor


## Hedefin yönü ve uzaklığı (oyuncunun baktığı yöne göre).
func _dir_text(target: Vector3) -> String:
	var to: Vector3 = target - player.global_position
	to.y = 0.0
	var dist: float = to.length()
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	var ang := rad_to_deg(fwd.signed_angle_to(to, Vector3.UP))
	var yon := "önünde"
	if absf(ang) > 135.0:
		yon = "arkanda"
	elif ang > 45.0:
		yon = "solunda"
	elif ang < -45.0:
		yon = "sağında"
	return "%d m, %s" % [int(dist), yon]


@rpc("any_peer", "call_remote", "reliable")
func _req_fuse(i: int) -> void:
	if not is_host() or state != "play":
		return
	if i >= 0 and i < world.fuses.size() and world.fuses[i] != null:
		_send("_net_fuse", [i, _sender()])


@rpc("authority", "call_local", "reliable")
func _net_fuse(i: int, id: int) -> void:
	if state != "play":
		return
	if i < 0 or i >= world.fuses.size() or world.fuses[i] == null:
		return
	world.remove_fuse(i)
	fuses_have += 1
	audio.step()
	if fuses_have >= fuses_total:
		task_stage = maxi(task_stage, 1)
		_msg("Bütün sigortalar toplandı! Şimdi sigorta kutusunu bul.", 4.0)
	elif id == my_id:
		_msg("Sigorta aldın (%d / %d)." % [fuses_have, fuses_total], 2.5)
	else:
		_msg("%s bir sigorta buldu (%d / %d)." % [_pname(id), fuses_have, fuses_total], 2.5)


@rpc("any_peer", "call_remote", "reliable")
func _req_power() -> void:
	if not is_host() or state != "play" or task_stage != 1:
		return
	_send("_net_power", [_sender()])


@rpc("authority", "call_local", "reliable")
func _net_power(id: int) -> void:
	if state != "play":
		return
	task_stage = 2
	world.set_power_on()
	audio.sting()
	if id == my_id:
		_msg("Sigortaları taktın! Çıkış kapısının kilidi açıldı.", 4.0)
	else:
		_msg("%s sigorta kutusunu çalıştırdı! Çıkış açık." % _pname(id), 4.0)


# ================================================================ beden sesleri ve fener

func _update_body_sounds(_delta: float) -> void:
	player.hidden = oy.dolap != null or world.in_hide(player.global_position)
	if player.hidden and not _ach_has("sakla"):
		_hide_acc += get_process_delta_time()
		if _hide_acc >= 60.0:
			_ach("sakla")
	if player.hidden:
		hide_label.text = "" if oy.dolap != null else ("Güvendesin" if oy.guvenli_mi() else "Saklanıyorsun")
	elif player.crouching:
		hide_label.text = "Sessiz yürüyorsun"
	else:
		hide_label.text = ""
	hide_label.visible = hide_label.text != ""
	# Yorgunluk nefesi: stamina azaldıkça ve tükenince
	var tired := 0.0
	if player.exhausted:
		tired = 1.0
	elif player.stamina < 45.0:
		tired = clampf((45.0 - player.stamina) / 45.0, 0.0, 1.0) * 0.8
	audio.breath_level = tired
	# Yaratık yakınken fener titrer
	var near := 0.0
	for c in chasers:
		if c.active:
			near = maxf(near, clampf(1.0 - _hdist(c.global_position, player.global_position) / 12.0, 0.0, 1.0))
	player.flash_flicker = near



# ================================================================ ses ile algılama + modeller

func _on_player_noise(radius: float) -> void:
	if player == null or status.get(my_id, "") != "alive":
		return
	_to_host("_req_noise", [player.global_position, radius])


@rpc("any_peer", "call_remote", "reliable")
func _req_noise(pos: Vector3, radius: float) -> void:
	if not is_host() or state != "play":
		return
	for c in chasers:
		c.hear(pos, clampf(radius, 0.0, 30.0) * (1.6 if anomali == "kulak" else 1.0))


func models_dir() -> String:
	return kok_klasor().path_join("modeller")


## modeller/canavar.glb ve modeller/karakter.glb varsa bir kez yüklenir.
func _load_models() -> void:
	if _models_loaded:
		return
	_models_loaded = true
	var d := models_dir()
	DirAccess.make_dir_recursive_absolute(d)
	_model_monster = FX.load_model(d, "canavar", 2.7)
	_model_player = FX.load_model(d, "karakter", 1.8)



func _white_fade() -> void:
	flash.color = Color(1, 1, 1, 0.0)
	var tw := create_tween()
	tw.tween_property(flash, "color", Color(1, 1, 1, 1), 0.6)
	tw.tween_interval(0.6)
	tw.tween_property(flash, "color", Color(1, 1, 1, 0), 1.0)



# ================================================================ yeni arayüz (HUD)

func _hud_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.025, 0.6)
	sb.border_color = Color(1.0, 0.84, 0.32, 0.55)
	sb.border_width_left = 3
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _pill(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


func _bar_style(bar: ProgressBar, col: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.custom_minimum_size = Vector2(230, 10)
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _hud_label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", hud_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _reparent(c: Control, new_parent: Node) -> void:
	if c.get_parent() != null:
		c.get_parent().remove_child(c)
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2.ZERO
	new_parent.add_child(c)


func _stat_row(parent: Control, title: String, bar: ProgressBar, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var l := _hud_label(title, 12, Color(0.85, 0.82, 0.72))
	l.custom_minimum_size = Vector2(64, 0)
	row.add_child(l)
	_reparent(bar, row)
	_bar_style(bar, col)


func _centered(parent: Node, preset: int, top: float, bottom: float) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(preset)
	cc.offset_left = 0
	cc.offset_right = 0
	cc.offset_top = top
	cc.offset_bottom = bottom
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cc)
	return cc


## Eski HUD öğelerini düzenli kartlara taşır ve yenilerini ekler.
func _restyle_hud() -> void:
	hud_font = Yazi.govde(500)
	hud_font_bold = Yazi.govde(800)
	var italic := Yazi.govde(450)

	# --- Sol üst: katman kartı
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _hud_panel_style())
	card.position = Vector2(20, 16)
	card.visible = false          # yerini gosterge.gd aldı
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(cv)
	card_level = _hud_label("KATMAN 1", 26, Color(1, 0.96, 0.85))
	card_level.add_theme_font_override("font", hud_font_bold)
	cv.add_child(card_level)
	card_theme = _hud_label("", 14, Color(0.88, 0.8, 0.6))
	cv.add_child(card_theme)
	lives_row = HBoxContainer.new()
	lives_row.add_theme_constant_override("separation", 5)
	lives_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(lives_row)
	for k in 5:
		var hp := Panel.new()
		hp.custom_minimum_size = Vector2(15, 15)
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(0.9, 0.18, 0.16)
		hsb.set_corner_radius_all(8)
		hsb.border_color = Color(1, 0.6, 0.5, 0.8)
		hsb.set_border_width_all(1)
		hp.add_theme_stylebox_override("panel", hsb)
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lives_row.add_child(hp)
		life_icons.append(hp)
	card_pages = _hud_label("", 14, Color(0.75, 0.85, 1.0))
	cv.add_child(card_pages)
	_reparent(task_label, cv)
	task_label.add_theme_font_override("font", hud_font)
	task_label.add_theme_font_size_override("font_size", 16)
	level_info.visible = false

	# --- Sol alt: durum barları
	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", _hud_panel_style())
	stats.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stats.visible = false
	stats.offset_left = 20
	stats.offset_right = 20
	stats.offset_top = -20
	stats.offset_bottom = -20
	stats.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_game.add_child(stats)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_child(sv)
	_stat_row(sv, "ENERJİ", stamina_bar, Color(0.95, 0.88, 0.6))
	fart_bar = ProgressBar.new()
	fart_bar.max_value = 10.0
	fart_bar.value = 10.0
	fart_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stat_row(sv, "OSURUK", fart_bar, Color(0.62, 0.5, 0.25))
	battery_bar = ProgressBar.new()
	battery_bar.max_value = 100.0
	battery_bar.value = 100.0
	battery_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stat_row(sv, "FENER", battery_bar, Color(0.6, 0.85, 1.0))
	fart_label.visible = false

	# --- Mesajlar: üstte ortada hap kutu
	var mc := _centered(hud_game, Control.PRESET_TOP_WIDE, 62, 112)
	_reparent(msg_label, mc)
	msg_label.add_theme_stylebox_override("normal", _pill(Color(0, 0, 0, 0.55)))
	msg_label.add_theme_font_override("font", hud_font)
	msg_label.add_theme_font_size_override("font_size", 21)
	msg_label.visible = false

	# --- Saklanma bilgisi: nişangahın altında
	var hc := _centered(hud_game, Control.PRESET_HCENTER_WIDE, 34, 74)
	_reparent(hide_label, hc)
	hide_label.add_theme_stylebox_override("normal", _pill(Color(0.05, 0.12, 0.2, 0.6)))
	hide_label.add_theme_font_override("font", hud_font)

	# --- Etkileşim ipucu: altta ortada
	var pc := _centered(hud_game, Control.PRESET_BOTTOM_WIDE, -190, -150)
	prompt_label = _hud_label("", 17, Color(1, 0.95, 0.8))
	prompt_label.add_theme_stylebox_override("normal", _pill(Color(0, 0, 0, 0.5)))
	prompt_label.visible = false
	pc.add_child(prompt_label)

	# --- Hikaye altyazısı / fısıltılar
	var sc := _centered(hud, Control.PRESET_BOTTOM_WIDE, -140, -96)
	story_sub = _hud_label("", 19, Color(0.92, 0.9, 1.0))
	story_sub.add_theme_font_override("font", italic)
	story_sub.add_theme_stylebox_override("normal", _pill(Color(0, 0, 0, 0.45)))
	story_sub.visible = false
	sc.add_child(story_sub)

	# --- Katman başlığı
	banner_sub = Label.new()
	banner_sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner_sub.offset_top = 250
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_sub.add_theme_font_override("font", italic)
	banner_sub.add_theme_font_size_override("font_size", 22)
	banner_sub.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
	banner_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_sub.modulate.a = 0.0
	hud.add_child(banner_sub)

	_build_diary_ui()


func _update_info_card() -> void:
	card_level.text = "KATMAN %s" % level_name()
	card_theme.text = str(world.theme_name)
	var now_lives := maxi(int(lives.get(my_id, max_lives)), 0)
	lives_row.visible = max_lives > 0
	for k in life_icons.size():
		var ic: Panel = life_icons[k]
		ic.visible = k < max_lives
		ic.modulate = Color(1, 1, 1, 1) if k < now_lives else Color(0.25, 0.25, 0.25, 0.7)
	card_pages.text = "Elif'in günlüğü: %d / %d" % [_pages_found(), Story.PAGE_COUNT]
	task_label.visible = task_label.text != ""


func _pages_found() -> int:
	var arr: Array = cfg.get("pages", [])
	return arr.size()


## Altta ortada italik hikaye satırı (fısıltılar, düşünceler)
func _story_line(text: String, secs: float = 5.0) -> void:
	story_sub.text = text
	story_sub.visible = true
	story_sub.modulate.a = 0.0
	if _story_tw != null and _story_tw.is_valid():
		_story_tw.kill()
	_story_tw = create_tween()
	_story_tw.tween_property(story_sub, "modulate:a", 1.0, 0.6)
	_story_tw.tween_interval(secs)
	_story_tw.tween_property(story_sub, "modulate:a", 0.0, 0.9)
	_story_tw.tween_callback(func() -> void: story_sub.visible = false)


# ================================================================ hikaye: oyun içi

func _level_intro_ui() -> void:
	if level == MAX_LEVEL:
		_msg("Koridor boyunca yürü.", 5.0)
	elif max_lives > 0:
		_msg("Çıkışı bul.  %d canın var." % max_lives, 5.0)
	else:
		_msg("Çıkışı bul.", 5.0)
	var teaser := str(Story.LEVEL_TEASERS[clampi(level - 1, 0, Story.LEVEL_TEASERS.size() - 1)])
	if level == HARD_LEVEL:
		teaser = Dil.t("Burası çok tehlikeli. ") + Dil.t(teaser)
	if anomali != "":
		# katmanın bu seferki kuralı: adı ve ne işe yaradığı
		var an: Array = Katman.ANOMALI[anomali]
		teaser = "%s\n%s" % [Dil.t("ANOMALİ:  ") + Dil.t(an[0]), Dil.t(an[1])]
	_show_banner("KATMAN %s\n%s" % [level_name(), str(world.theme_name)], teaser)


func _story_tick(delta: float) -> void:
	if in_class:
		prompt_label.visible = false
		return
	# Günlük sayfası
	var me_alive: bool = status.get(my_id, "") == "alive"
	var sp: Vector3 = world.story_pos()
	var d := _hdist(sp, player.global_position)
	if not _page_taken and world.story_node != null:
		if d < 1.1 and me_alive:
			_take_page()
		elif d < 6.0:
			prompt_label.text = "Yerde parlayan bir kağıt var  ·  almak için üstüne yürü"
			prompt_label.visible = true
		else:
			prompt_label.visible = false
	else:
		prompt_label.visible = false
	# Çıkış kapısı ipucu
	if not prompt_label.visible and me_alive:
		var dx := _hdist(world.exit_pos, player.global_position)
		if dx < 4.0:
			if task_stage < 2 or not world.exit_unlocked:
				prompt_label.text = "Kapı kilitli  ·  önce görevi tamamla"
			else:
				prompt_label.text = "Kapı açık  ·  ışığa doğru yürü"
			prompt_label.visible = true
	# Fısıltılar
	if level < MAX_LEVEL:
		_whisper_t -= delta
		if _whisper_t <= 0.0:
			_whisper_t = randf_range(70.0, 140.0)
			if not _prev_chasing:
				_story_line(str(Story.WHISPERS[randi() % Story.WHISPERS.size()]), 4.5)
				audio.whisper()
	# Son bölüm: kapıdaki kız
	if level == MAX_LEVEL and not _elif_done and world.elif_node != null and me_alive:
		var de := _hdist(world.exit_pos, player.global_position)
		if bool(cfg["cinematics"]):
			if de < 9.0:
				_play_elif_scene()
		elif de < 6.0:
			_elif_done = true
			world.elif_wave()
			if online:
				_story_line("Elif: Geldin, Tahir. Git hadi... ve arkana bakma.", 5.0)
			else:
				_cine_start()
				_elif_sor()


func _take_page() -> void:
	var idx: int = world.story_page
	world.take_story_page()
	_page_taken = true
	if idx < 0:
		return
	var arr: Array = cfg.get("pages", [])
	if not arr.has(idx):
		arr.append(idx)
		cfg["pages"] = arr
		save_settings()
	_ach("sayfa1")
	if arr.size() >= Story.PAGE_COUNT:
		_ach("sayfa9")
	audio.paper()
	_open_diary(idx)


func _build_diary_ui() -> void:
	diary_root = CenterContainer.new()
	diary_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	diary_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diary_root.visible = false
	hud.add_child(diary_root)
	diary_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.9, 0.8)
	sb.border_color = Color(0.55, 0.42, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(34)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 20
	sb.shadow_offset = Vector2(6, 8)
	diary_panel.add_theme_stylebox_override("panel", sb)
	diary_panel.custom_minimum_size = Vector2(640, 0)
	diary_panel.rotation = deg_to_rad(-1.2)
	diary_root.add_child(diary_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	diary_panel.add_child(vb)
	var hand := Yazi.el()
	diary_title = Label.new()
	diary_title.add_theme_font_override("font", hand)
	diary_title.add_theme_font_size_override("font_size", 26)
	diary_title.add_theme_color_override("font_color", Color(0.22, 0.15, 0.1))
	vb.add_child(diary_title)
	diary_sub = Label.new()
	diary_sub.add_theme_font_override("font", hud_font)
	diary_sub.add_theme_font_size_override("font_size", 14)
	diary_sub.add_theme_color_override("font_color", Color(0.45, 0.38, 0.3))
	vb.add_child(diary_sub)
	var sep := ColorRect.new()
	sep.color = Color(0.55, 0.42, 0.28, 0.5)
	sep.custom_minimum_size = Vector2(0, 2)
	vb.add_child(sep)
	diary_body = Label.new()
	diary_body.add_theme_font_override("font", hand)
	diary_body.add_theme_font_size_override("font_size", 21)
	diary_body.add_theme_color_override("font_color", Color(0.12, 0.15, 0.38))
	diary_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diary_body.custom_minimum_size = Vector2(570, 0)
	vb.add_child(diary_body)
	diary_hint = Label.new()
	diary_hint.text = "Kapat: Boşluk / Enter / E / tık"
	diary_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	diary_hint.add_theme_font_override("font", hud_font)
	diary_hint.add_theme_font_size_override("font_size", 13)
	diary_hint.add_theme_color_override("font_color", Color(0.45, 0.38, 0.3))
	vb.add_child(diary_hint)


func _open_diary(idx: int) -> void:
	_show_paper("Elif'in Günlüğü  —  %s" % str(Story.PAGE_TITLES[idx]),
		"Sayfa %d / %d    ·    Katman %s" % [idx + 1, Story.PAGE_COUNT, level_name(idx + 1)],
		str(Story.PAGES[idx]))


func _show_paper(title: String, sub: String, body: String) -> void:
	diary_open = true
	diary_title.text = title
	diary_sub.text = sub
	diary_body.text = body
	diary_body.visible_ratio = 0.0
	diary_root.visible = true
	if _diary_tw != null and _diary_tw.is_valid():
		_diary_tw.kill()
	_diary_tw = create_tween()
	_diary_tw.tween_property(diary_body, "visible_ratio", 1.0, maxf(2.0, float(body.length()) / 45.0))
	if player != null:
		player.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not online:
		get_tree().paused = true


func _close_diary() -> void:
	if diary_body.visible_ratio < 1.0:
		if _diary_tw != null and _diary_tw.is_valid():
			_diary_tw.kill()
		diary_body.visible_ratio = 1.0
		return
	_close_diary_now()
	if state == "play" and menu.current == "" and not in_class and not cine_active and player != null:
		_fare_yakala()
		_enable_player_soon()
	_story_line("(Tahir sayfayı cebine koydu.)", 3.0)


func _close_diary_now() -> void:
	if diary_root == null:
		return
	if diary_open:
		get_tree().paused = false
	diary_open = false
	diary_root.visible = false


# ================================================================ sinematikler

func _ev_crack_on() -> void:
	world.show_crack(true)
	audio.hum_vol = 0.12


func _ev_sting() -> void:
	audio.sting()


func _ev_flicker() -> void:
	world.flicker_class()


func _ev_after_fall() -> void:
	world.show_crack(false)
	world.set_class_night(false)
	audio.hum_vol = 0.05


func _ev_elif_wave() -> void:
	world.elif_wave()


func _ev_story_end() -> void:
	world.show_story_end(true)


func _cine_start() -> void:
	cine_active = true
	if player != null:
		player.enabled = false
	hud_game.visible = false
	prompt_label.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	audio.drone_vol = 0.0
	audio.heart_rate = 0.0
	audio.breath_level = 0.0


func _cine_back_to_player() -> void:
	cine_active = false
	if player != null:
		player.cam.make_current()
	hud_game.visible = state == "play"
	if state == "play" and menu.current == "":
		_fare_yakala()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_enable_player_soon()


## Atlama tuşu (Boşluk) ile kapatınca karakter hemen zıplamasın diye kısa gecikme
func _enable_player_soon() -> void:
	get_tree().create_timer(0.2).timeout.connect(func() -> void:
		if state == "play" and player != null and menu.current == "" and not in_class and not cine_active and not diary_open:
			player.enabled = true
	)


func _play_intro() -> void:
	_cine_start()
	world.set_class_night(true)
	world.show_crack(false)
	if world.board_label != null:
		world.board_label.text = "PROJE TESLİMİ:\nPAZARTESİ"
	if world.clock_label != null:
		world.clock_label.text = "23:41"
	audio.drone_vol = 0.12
	cine.play(_intro_shots(), world, _end_intro)


func _intro_shots() -> Array:
	var co: Vector3 = world.class_origin
	var p: Vector3 = player.global_position
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var eye := p + Vector3(0, 1.6, 0)
	return [
		{"dur": 4.2, "black": true, "card": [0.4, 4.2, "CUMA, 23:41\n\nOkul"]},
		{"dur": 7.0, "from": co + Vector3(-3.6, 1.6, 5.2), "to": co + Vector3(-2.4, 1.6, 3.4),
			"look_from": co + Vector3(0, 1.4, -5.0), "look_to": co + Vector3(0.5, 1.5, -5.5),
			"fade_in": 2.2,
			"subs": [[1.2, 7.0, "Tahir proje yüzünden okulda kalmıştı. Herkes çoktan gitmişti."]]},
		{"dur": 7.0, "from": co + Vector3(-2.4, 1.6, 3.4), "to": co + Vector3(2.7, 1.6, 1.3),
			"look_from": co + Vector3(0.5, 1.5, -5.5), "look_to": co + Vector3(5.0, 1.55, 1.0),
			"subs": [[0.8, 4.0, "Duvardaki afiş yıllardır oradaydı."], [4.0, 7.0, "KAYIP: Elif Y. Tahir ona hiç dikkat etmemişti."]]},
		{"dur": 5.5, "from": co + Vector3(2.7, 1.6, 1.3), "to": co + Vector3(1.0, 1.6, 4.5),
			"look_from": co + Vector3(5.0, 1.55, 1.0), "look_to": co + Vector3(1.0, 1.4, 6.0),
			"events": [[1.6, _ev_crack_on]],
			"subs": [[1.0, 5.5, "Arka duvardan bir vızıltı geliyordu."]]},
		{"dur": 4.6, "from": co + Vector3(1.0, 1.6, 4.5), "to": co + Vector3(1.0, 1.42, 5.6),
			"look_from": co + Vector3(1.0, 1.4, 6.0), "look_to": co + Vector3(1.05, 1.2, 6.3),
			"roll_from": 0.0, "roll_to": 0.4, "shake": 0.0, "shake_to": 1.0,
			"fade_out": 0.8, "fade_color": Color(1, 1, 1),
			"events": [[2.8, _ev_flicker], [3.6, _ev_sting]],
			"subs": [[0.3, 3.6, "Yorgundu. Arka duvara yaslandı..."]]},
		{"dur": 3.2, "black": true, "card": [0.3, 3.2, "...ve duvar onu içine aldı."],
			"events": [[0.1, _ev_after_fall]]},
		{"dur": 7.5, "from": p + Vector3(0, 0.25, 0), "to": eye,
			"look_from": p + Vector3(0.4, 3.0, -0.5), "look_to": eye + fwd * 10.0,
			"fov_from": 72.0, "fov_to": float(cfg["fov"]), "fade_in": 2.6,
			"subs": [[1.6, 4.6, "Vızıltı. Nem kokusu. Floresan ışığı."], [4.6, 7.5, "Sonsuz sarı odalar. Tahir artık Backrooms'taydı."]]},
	]


func _end_intro() -> void:
	world.show_crack(false)
	world.set_class_night(false)
	if world.board_label != null:
		world.board_label.text = "SINAV"
	audio.hum_vol = 0.05
	audio.drone_vol = 0.0
	_cine_back_to_player()
	_level_intro_ui()


func _play_elif_scene() -> void:
	_elif_done = true
	_cine_start()
	cine.play(_elif_shots().slice(0, 2), world, _elif_sor)


## Sahnenin ortasında oyuncu sonunu seçer (çevrim içinde herkes kapıdan geçer)
func _elif_sor() -> void:
	if online:
		elif_gec()
		return
	cine_active = true
	if player != null:
		player.cam.make_current()
		player.look_at(Vector3(world.exit_door.global_position.x, player.global_position.y, world.exit_door.global_position.z))
		player.head.rotation.x = 0.0
	sonlar.sor()


func elif_gec() -> void:
	_cine_start()
	cine.play(_elif_shots().slice(2), world, _end_elif_scene)


## uyanis dışındaki sonlar. Dünya durur, sahneler oynar, jenerik akar.
func son_oyna(id: String) -> void:
	if state != "play":
		return
	state = "over"
	_ending = false
	_son = id
	_son_kaydet(id)
	_cine_start()
	if player != null:
		player.frozen = true
		player.shake = 0.0
		player.quake = 0.0
	for c in chasers:
		c.active = false
		c.visible = false
	audio.radyo(0.0)
	var ad := ""
	for x in Story.SONLAR:
		if str(x[0]) == id:
			ad = str(x[1])
	_pending_results = "SON:  %s\n\n%s\n%s\n\nBulunan sonlar: %d / %d\nElif'in günlüğü: %d / %d sayfa" % [ad.to_upper().replace("I", "I"), Sonlar.jenerik(id)[0], Sonlar.jenerik(id)[1], (cfg["sonlar"] as Array).size(), Story.SONLAR.size(), _pages_found(), Story.PAGE_COUNT]
	if id != "kalan":
		cfg["progress"] = 1
		_write_slot(1, true)
		save_settings()
	flash.color = Color(1, 1, 1, 0)
	cine.play(sonlar.sahneler(id), world, _end_ending)
	cine.adimli = true


func _son_kaydet(id: String) -> void:
	var arr: Array = cfg.get("sonlar", [])
	if not arr.has(id):
		arr.append(id)
	cfg["sonlar"] = arr
	if id != "kalan":
		_ach("final")
	if id != "uyanis":
		_ach("son_" + id)
	if arr.size() >= Story.SONLAR.size():
		_ach("son_hepsi")
	save_settings()


func _elif_shots() -> Array:
	var door: Node3D = world.exit_door
	var d := door.global_position
	var inw: Vector3 = world.exit_inward
	var side := door.global_transform.basis.x
	var e := d + inw * 0.32 + side * 0.26
	var head: Vector3 = player.cam.global_position
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	var a := d + inw * 4.0 + Vector3(0, 1.6, 0)
	var a2 := d + inw * 3.0 + Vector3(0, 1.58, 0)
	var b := d + inw * 2.0 + Vector3(0, 1.55, 0)
	var c := d + inw * 0.5 + Vector3(0, 1.5, 0)
	var face := e + Vector3(0, 1.45, 0)
	return [
		{"dur": 6.0, "from": head, "to": a, "look_from": head + fwd * 6.0, "look_to": face,
			"subs": [[1.0, 3.0, "Elif: Geldin, Tahir."], [3.0, 6.0, "Tahir: Adımı... nereden biliyorsun?"]]},
		{"dur": 7.5, "from": a, "to": a2, "look_from": face, "look_to": face + Vector3(0, 0.03, 0),
			"subs": [[0.3, 3.4, "Elif: Defterde yazıyordu. Mürekkebi daha kurumamıştı."], [3.4, 7.5, "Elif: Üç yıldır bu kapıyı tutuyorum. Kapı yalnızca bir kişiyi geçiriyor."]]},
		{"dur": 7.0, "from": a2, "to": b, "look_from": face + Vector3(0, 0.03, 0), "look_to": face + Vector3(0, 0.05, 0),
			"events": [[0.5, _ev_elif_wave]],
			"subs": [[0.3, 3.5, "Elif: Biri içeride kalmak zorunda. Bu sefer ben kalıyorum."], [3.5, 7.0, "Elif: Git, Tahir. Ve bir daha o duvara yaslanma."]]},
		{"dur": 3.5, "from": b, "to": c, "look_from": face + Vector3(0, 0.05, 0), "look_to": d + Vector3(0, 1.3, 0) - inw * 2.0,
			"fade_out": 1.6, "fade_color": Color(1, 1, 1),
			"subs": [[0.2, 2.4, "Elif: ...Arkana bakma."]]},
	]


func _end_elif_scene() -> void:
	flash.color = Color(1, 1, 1, 1)
	cine_active = false
	if player != null:
		player.cam.make_current()
		player.enabled = false
	hud_game.visible = false
	_escape_sent = true
	_to_host("_req_escape")
	if online:
		# diğer oyuncular devam ederken hayalet olarak izleyebilsin
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(flash, "color:a", 0.0, 1.5)
		tw.tween_callback(func() -> void:
			if state == "play" and player != null and not cine_active:
				hud_game.visible = true
				if menu.current == "":
					player.enabled = true
					_fare_yakala()
		)


func _play_ending(result_text: String) -> void:
	_pending_results = result_text
	_cine_start()
	world.set_class_night(true)
	world.show_story_end(false)
	if world.clock_label != null:
		world.clock_label.text = "23:47"
	if world.board_label != null:
		world.board_label.text = ""
	audio.hum_vol = 0.04
	flash.color = Color(1, 1, 1, 0)
	cine.set_fade(Color(1, 1, 1, 1))
	cine.play(_ending_shots(), world, _end_ending)
	cine.adimli = true


func _ending_shots() -> Array:
	var co: Vector3 = world.class_origin
	return [
		{"dur": 7.0, "from": co + Vector3(1.0, 0.35, 5.2), "to": co + Vector3(1.0, 1.2, 4.6),
			"look_from": co + Vector3(1.3, 3.1, 4.4), "look_to": co + Vector3(0.0, 2.3, -6.0),
			"fade_in": 2.6, "fade_color": Color(1, 1, 1),
			"subs": [[2.2, 4.6, "Tahir gözlerini açtığında sınıftaydı."], [4.6, 7.0, "Saat 23:47'yi gösteriyordu. Sanki hiç zaman geçmemişti."]]},
		{"dur": 6.5, "from": co + Vector3(1.0, 1.2, 4.6), "to": co + Vector3(2.8, 1.55, 2.2),
			"look_from": co + Vector3(0.0, 2.3, -6.0), "look_to": co + Vector3(5.0, 1.5, 1.0),
			"events": [[0.1, _ev_story_end]],
			"subs": [[1.2, 4.0, "Duvardaki afiş hâlâ oradaydı."], [4.0, 6.5, "Altına tanıdık bir el yazısıyla bir not eklenmişti."]]},
		{"dur": 4.5, "from": co + Vector3(2.8, 1.55, 2.2), "to": co + Vector3(4.15, 1.4, 1.0),
			"look_from": co + Vector3(5.0, 1.45, 1.0), "look_to": co + Vector3(5.0, 1.1, 1.0),
			"subs": [[0.6, 4.5, "\"Kapıyı tutuyorum. — E.\""]]},
		{"dur": 7.0, "from": co + Vector3(4.15, 1.4, 1.0), "to": co + Vector3(1.6, 1.55, 3.9),
			"look_from": co + Vector3(5.0, 1.1, 1.0), "look_to": co + Vector3(1.0, 2.0, 6.0),
			"subs": [[1.5, 4.3, "Arka duvarda, Tahir'in yaslandığı yerde, bir sayı kazınmıştı."], [4.3, 7.0, "84524897598724. Bir artmıştı."]]},
		{"dur": 7.0, "from": co + Vector3(1.6, 1.55, 3.9), "to": co + Vector3(-0.6, 1.75, 0.8),
			"look_from": co + Vector3(1.0, 2.0, 6.0), "look_to": co + Vector3(1.0, 1.7, 6.0),
			"fade_out": 2.5,
			"events": [[2.5, _ev_flicker]],
			"subs": [[0.8, 4.5, "Elif artık onlardan biriydi."]]},
		{"dur": 3.2, "black": true, "card": [0.3, 3.2, "PAZARTESİ"]},
		{"dur": 4.5, "black": true, "subs": [[0.3, 4.5, str(Story.EPILOGUE[0])]]},
		{"dur": 4.8, "black": true, "subs": [[0.3, 4.8, str(Story.EPILOGUE[1])]]},
		{"dur": 5.0, "black": true, "subs": [[0.3, 5.0, str(Story.EPILOGUE[2])]]},
		{"dur": 4.2, "black": true, "subs": [[0.3, 4.2, str(Story.EPILOGUE[3])]]},
		{"dur": 7.5, "black": true, "card": [0.5, 7.5, "Ama arka sırada, boş bir masanın üstünde\nmürekkebi henüz kurumamış\nbir isim vardı:\n\nT A H İ R"]},
	]


func _end_ending() -> void:
	cine_active = true
	audio.play_melody()
	cine.play_credits(_credits_lines(), _end_credits)


func _credits_lines() -> Array:
	var found := _pages_found()
	var acc := Color(1.0, 0.84, 0.32)
	var mut := Color(0.7, 0.68, 0.6)
	var jen: Array = Sonlar.jenerik(_son)
	var son_say: int = (cfg.get("sonlar", []) as Array).size()
	var lines: Array = [
		["THE BACKROOMS", 56], ["Elif'in Günlüğü", 26, mut], ["", 60],
		[jen[0], 24], [jen[1], 24], ["", 80],
		["BAŞROLDE", 15, acc], ["Tahir", 24], ["Elif Y.", 24], ["Kerem (kağıdını kapatmayan arkadaş)", 20], ["", 36],
		["ÖĞRETMENLER", 15, acc], ["Nermin Ö. — Kimya", 20], ["Haluk B. — Biyoloji", 20],
		["(adı silinmiş) — PTU", 20], ["Cemil K. — Beden Eğitimi", 20], ["Duru A. — İngilizce", 20], ["", 36],
		["MODELLER, DOKULAR, SESLER", 15, acc], ["Bu oyun için yapıldı (Blender, numpy)", 20], ["", 36],
		["YAZI TİPLERİ", 15, acc], ["Inter  ·  Bebas Neue  ·  Patrick Hand  ·  Special Elite", 20], ["", 36],
		["MOTOR", 15, acc], ["Godot Engine", 20], ["", 36],
		["GÖRDÜĞÜN SONLAR", 15, acc], ["%d / %d" % [son_say, Story.SONLAR.size()], 30], ["", 12],
		["GÜNLÜK SAYFALARI", 15, acc], ["%d / %d" % [found, Story.PAGE_COUNT], 30], ["", 12],
		["ÖĞRETMEN DOSYALARI", 15, acc], ["%d / %d" % [_files_found(), Teacher.COUNT], 30], ["", 12],
	]
	for x in Story.SONLAR:
		if not (cfg.get("sonlar", []) as Array).has(x[0]):
			lines.append(["Başka bir son daha var:  \"%s\"" % x[2], 18, mut])
			break
	if found < Story.PAGE_COUNT:
		lines.append(["Bütün sayfaları bul. Hikayenin tamamı onlarda.", 18, mut])
	else:
		lines.append(["Her sayfayı buldun. Elif seni unutmayacak.", 18, mut])
	lines.append_array([["", 90], ["Elif Y. anısına", 22], ["", 140],
		["Eğer bir gece okulda bir duvarın vızıldadığını duyarsan...", 22, mut], ["", 14], ["...yaslanma.", 30]])
	return lines


func _end_credits() -> void:
	audio.stop_melody()
	cine_active = false
	sonlar.temizle()
	world.show_story_end(false)
	flash.color = Color(0.6, 0.0, 0.0, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show_results(_pending_results, is_host())



# ================================================================ korkutmalar

## Yakalanınca: öğretmenin yüzü kameraya fırlar
func _face_scare(kind: int, dur: float) -> void:
	_yuze_atil(Teacher.model(kind), dur, "idle")


## Yaratık yakalayınca: çığlık atarak kameranın dibine atılır
func _monster_scare(dur: float) -> void:
	_yuze_atil(_model_monster.duplicate() as Node3D, dur, "walk")


## Model çığlık atarak kameranın dibine atılır
func _yuze_atil(m: Node3D, dur: float, hareket: String) -> void:
	if player == null or not bool(cfg["ani_korku"]):
		m.free()
		return
	m.visible = true
	player.cam.add_child(m)
	m.rotation.y = PI
	var bas := Vector3(0, 2.3, 0.7)
	var sk: Skeleton3D = FX.find_skeleton(m)
	if sk != null and sk.find_bone("head") >= 0:
		bas = player.cam.to_local(sk.global_transform * sk.get_bone_global_rest(sk.find_bone("head")).origin)
	var hedef := (Vector3(0.0, 0.1, -0.68) if hareket == "walk" else Vector3(0.0, -0.15, -0.44)) - bas
	m.position = hedef + Vector3(0, -0.25, -1.3)
	var ap: AnimationPlayer = FX.find_anim_player(m)
	if ap != null:
		ap.play(FX.pick_anim(ap, [hareket, "walk"]), -1, 3.0)
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.8, 0.72)
	lt.light_energy = 0.55
	lt.omni_range = 2.2
	player.flash_kis = 0.04
	get_tree().create_timer(dur + 0.3).timeout.connect(func() -> void:
		if player != null:
			player.flash_kis = 1.0
	)
	lt.position = Vector3(0.15, -0.25, 0.05)
	player.cam.add_child(lt)
	audio.scream()
	var tw := create_tween()
	tw.tween_property(m, "position", hedef, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for k in 10:
		tw.tween_property(m, "position", hedef + Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), randf_range(-0.02, 0.05)), dur * 0.08)
	tw.tween_callback(m.queue_free)
	tw.tween_callback(lt.queue_free)


## Ara sıra koridorun ucunda yaratık ya da bir öğretmen belirip kaybolur
func _scare_tick(delta: float, me_alive: bool) -> void:
	if level >= MAX_LEVEL or not me_alive or player == null:
		return
	_scare_t -= delta
	if _scare_t > 0.0:
		return
	_scare_t = randf_range(80.0, 170.0)
	if _prev_chasing:
		return
	var cam: Camera3D = player.cam
	var fwd: Vector3 = -cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		return
	fwd = fwd.normalized()
	var from: Vector3 = cam.global_position
	for dtry in [9.0, 7.0, 5.0]:
		var to: Vector3 = from + fwd * float(dtry)
		if _has_los(from, to):
			var r: Node3D
			if _model_monster != null and randf() < 0.6:
				r = _model_monster.duplicate() as Node3D
				r.visible = true
			else:
				r = Teacher.build(randi() % Teacher.COUNT)["root"]
			world.add_child(r)
			r.global_position = Vector3(to.x, player.global_position.y, to.z)
			r.rotation.y = atan2(fwd.x, fwd.z)
			audio.sting()
			player.flash_flicker = 1.0
			var tw := create_tween()
			tw.tween_interval(0.5)
			tw.tween_callback(r.queue_free)
			tw.tween_callback(func() -> void:
				if player != null:
					player.flash_flicker = 0.0
			)
			get_tree().create_timer(1.0).timeout.connect(func() -> void: _story_line("Tahir: ...O neydi?", 3.0))
			return


# ================================================================ el feneri pili

func _battery_tick(me_alive: bool) -> void:
	if player == null:
		return
	battery_bar.value = player.battery
	battery_bar.modulate = Color(1, 0.4, 0.3) if player.battery < 15.0 else Color.WHITE
	if player.battery <= 0.0 and _bat_warned < 2:
		_bat_warned = 2
		_msg("Pil bitti." + ("  Yeni pil: 3" if int(oy.canta["pil"]) > 0 else ""), 4.0)
	elif player.battery < 20.0 and _bat_warned < 1:
		_bat_warned = 1
		_msg("Pil azalıyor." + ("  Değiştir: 3" if int(oy.canta["pil"]) > 0 else ""), 3.0)
	if not me_alive:
		return
	var bats: Array = world.batteries
	for i in bats.size():
		var b = bats[i]
		if b != null and _hdist(b.global_position, player.global_position) < 0.9:
			if int(oy.canta["pil"]) >= oy.CANTA_MAX:
				continue
			world.take_battery(i)
			oy._al("pil")
			_bat_warned = 0
			_ach("pil")


# ================================================================ PTU: sıranın altında telefon oyunu

func _ptu_start() -> void:
	_ptu_stop()
	ptu_phone = Control.new()
	ptu_phone.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ptu_phone.offset_left = -290
	ptu_phone.offset_right = -36
	ptu_phone.offset_top = -470
	ptu_phone.offset_bottom = -36
	ptu_phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ptu_phone.draw.connect(_ptu_draw)
	hud.add_child(ptu_phone)
	_ptu_x = 0.5
	_ptu_blocks.clear()
	_ptu_spawn = 0.8
	_ptu_score = 0
	_ptu_look = 0.0
	_ptu_warn = 0.0
	_ptu_next_look = randf_range(12.0, 18.0)
	_ptu_hit_t = 0.0


func _ptu_stop() -> void:
	if ptu_phone != null and is_instance_valid(ptu_phone):
		ptu_phone.queue_free()
	ptu_phone = null
	if exam_panel != null:
		exam_panel.offset_left = -400
		exam_panel.offset_right = 400


func _ptu_tick(delta: float) -> void:
	if _teacher_enter_t > 0.0:
		ptu_phone.queue_redraw()
		return
	var dir := 0.0
	if Input.is_action_pressed("move_left"):
		dir -= 1.0
	if Input.is_action_pressed("move_right"):
		dir += 1.0
	# öğretmen arada bir dönüp bakar
	if _ptu_look > 0.0:
		_ptu_look -= delta
		if dir != 0.0:
			_ptu_look = 0.0
			class_time += 15.0
			audio.sting()
			exam_fb.text = "ÖĞRETMEN TELEFONU GÖRDÜ!  +15 saniye"
			_msg("Telefonu gördü! Ders 15 saniye uzadı.", 3.0)
		else:
			exam_fb.text = "Öğretmen sana bakıyor... KIPIRDAMA."
	elif _ptu_warn > 0.0:
		_ptu_warn -= delta
		exam_fb.text = "Öğretmen dönüyor! Tuşları bırak!"
		if _ptu_warn <= 0.0:
			_ptu_look = randf_range(2.5, 4.0)
	else:
		_ptu_next_look -= delta
		if _ptu_next_look <= 0.0:
			_ptu_warn = 1.3
			_ptu_next_look = randf_range(10.0, 20.0)
		exam_fb.text = "A / D: kaç.   Puan: %d   En iyi: %d" % [_ptu_score, _ptu_best]
		_ptu_x = clampf(_ptu_x + dir * delta * 1.5, 0.07, 0.93)
		_ptu_spawn -= delta
		if _ptu_spawn <= 0.0:
			_ptu_spawn = randf_range(0.3, 0.75) / (1.0 + _ptu_score * 0.02)
			_ptu_blocks.append(Vector3(randf_range(0.06, 0.94), -0.05, randf_range(0.35, 0.6) * (1.0 + _ptu_score * 0.01)))
		var i := _ptu_blocks.size() - 1
		while i >= 0:
			var b: Vector3 = _ptu_blocks[i]
			b.y += b.z * delta
			if b.y > 1.05:
				_ptu_blocks.remove_at(i)
				_ptu_score += 1
				_ptu_best = maxi(_ptu_best, _ptu_score)
				if _ptu_score >= 20:
					_ach("ptu20")
			elif b.y > 0.84 and b.y < 0.94 and absf(b.x - _ptu_x) < 0.09:
				_ptu_blocks.remove_at(i)
				_ptu_score = 0
				_ptu_hit_t = 0.4
			else:
				_ptu_blocks[i] = b
			i -= 1
	_ptu_hit_t = maxf(_ptu_hit_t - delta, 0.0)
	ptu_phone.queue_redraw()


func _ptu_draw() -> void:
	if ptu_phone == null:
		return
	var sz := ptu_phone.size
	ptu_phone.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.05, 0.06))
	var scr := Rect2(Vector2(14, 40), sz - Vector2(28, 80))
	var bg := Color(0.08, 0.12, 0.2)
	if _ptu_hit_t > 0.0:
		bg = Color(0.5, 0.08, 0.08)
	ptu_phone.draw_rect(scr, bg)
	var font: Font = ThemeDB.fallback_font
	ptu_phone.draw_string(font, Vector2(14, 28), Dil.t("KAÇ!   Puan: %d" % _ptu_score), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.9))
	for bv in _ptu_blocks:
		var b: Vector3 = bv
		var p := scr.position + Vector2(b.x * scr.size.x - 12, b.y * scr.size.y - 12)
		ptu_phone.draw_rect(Rect2(p, Vector2(24, 24)), Color(0.95, 0.75, 0.15))
	var pp := scr.position + Vector2(_ptu_x * scr.size.x - 16, 0.89 * scr.size.y - 10)
	ptu_phone.draw_rect(Rect2(pp, Vector2(32, 20)), Color(0.3, 0.9, 0.5))
	ptu_phone.draw_circle(Vector2(sz.x * 0.5, sz.y - 20), 9, Color(0.2, 0.2, 0.22))
	if _ptu_warn > 0.0 or _ptu_look > 0.0:
		ptu_phone.draw_rect(scr, Color(0.8, 0.0, 0.0, 0.35))
		ptu_phone.draw_string(font, scr.position + Vector2(0, scr.size.y * 0.45), Dil.t("!!! ÖĞRETMEN !!!"), HORIZONTAL_ALIGNMENT_CENTER, scr.size.x, 22, Color(1, 0.9, 0.9))


# ================================================================ öğretmen dosyaları (hikaye)

func _unlock_teacher_file(kind: int) -> void:
	var arr: Array = cfg.get("files", [])
	if arr.has(kind):
		return
	arr.append(kind)
	cfg["files"] = arr
	save_settings()
	if arr.size() >= Teacher.COUNT:
		_ach("dosya5")
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if state == "play" and not in_class and not cine_active and not diary_open and status.get(my_id, "") == "alive" and menu.current == "":
			_open_teacher_file(kind)
	)


func _open_teacher_file(kind: int) -> void:
	audio.paper()
	_show_paper("Öğretmen Dosyası  —  %s" % str(Story.FILE_TITLES[kind]),
		"Sınıftan çıkarken cebine bir dosya sıkıştırılmış  ·  Dosya %d / %d" % [kind + 1, Teacher.COUNT],
		str(Story.TEACHER_FILES[kind]))



func _files_found() -> int:
	var arr: Array = cfg.get("files", [])
	return arr.size()



# ================================================================ başarımlar




func _ach_has(id: String) -> bool:
	var arr: Array = cfg.get("ach", [])
	return arr.has(id)


func _ach(id: String) -> void:
	if _ach_has(id):
		return
	var arr: Array = cfg.get("ach", [])
	arr.append(id)
	cfg["ach"] = arr
	save_settings()
	var title := id
	for a in Story.ACH:
		if str(a[0]) == id:
			title = str(a[1])
	_show_toast("BAŞARIM AÇILDI\n" + title)


func _stat_add(key: String, amt: float) -> float:
	var st: Dictionary = cfg.get("stats", {})
	var v := float(st.get(key, 0.0)) + amt
	st[key] = v
	cfg["stats"] = st
	save_settings()
	return v


func _show_toast(text: String) -> void:
	if _toast == null:
		_toast = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.05, 0.04, 0.88)
		sb.border_color = Color(1.0, 0.84, 0.32)
		sb.border_width_left = 4
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(14)
		_toast.add_theme_stylebox_override("panel", sb)
		_toast.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_toast.offset_left = -330
		_toast.offset_right = -20
		_toast.offset_top = 90
		_toast.offset_bottom = 90
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_lbl = Label.new()
		_toast_lbl.add_theme_font_size_override("font_size", 18)
		_toast_lbl.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
		_toast.add_child(_toast_lbl)
		var tl := CanvasLayer.new()
		tl.layer = 25
		add_child(tl)
		tl.add_child(_toast)
	_toast_lbl.text = text
	_toast.visible = true
	_toast.modulate.a = 0.0
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_property(_toast, "modulate:a", 1.0, 0.4)
	_toast_tw.tween_interval(3.5)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.6)
	_toast_tw.tween_callback(func() -> void: _toast.visible = false)
	audio.paper()


# ================================================================ kayıt yuvaları (3 adet)

func _fix_slots() -> void:
	var raw = cfg.get("slots", [])
	var arr: Array = []
	if raw is Array:
		arr = raw
	while arr.size() < 3:
		arr.append({})
	if arr.size() > 3:
		arr.resize(3)
	var empty := true
	for d in arr:
		if d is Dictionary and not (d as Dictionary).is_empty():
			empty = false
	if empty and int(cfg.get("progress", 1)) > 1:
		arr[0] = {"progress": int(cfg["progress"]), "mode": int(cfg.get("mode", 0)), "date": "", "done": false}
	cfg["slots"] = arr
	cfg["slot"] = clampi(int(cfg.get("slot", 0)), 0, 2)


func slot_info(i: int) -> Dictionary:
	var arr: Array = cfg.get("slots", [])
	if i < 0 or i >= arr.size() or not (arr[i] is Dictionary):
		return {}
	return arr[i]


func _write_slot(lv: int, done: bool) -> void:
	var arr: Array = cfg.get("slots", [{}, {}, {}])
	var i := clampi(int(cfg.get("slot", 0)), 0, 2)
	while arr.size() < 3:
		arr.append({})
	arr[i] = {"progress": lv, "mode": int(cfg.get("mode", 0)), "date": Time.get_datetime_string_from_system(false, true), "done": done}
	cfg["slots"] = arr


## Menüden: yeni oyun için bu yuvayı seç (eski kayıt silinir)
func select_new_slot(i: int) -> void:
	cfg["slot"] = clampi(i, 0, 2)
	var arr: Array = cfg.get("slots", [{}, {}, {}])
	arr[cfg["slot"]] = {}
	cfg["slots"] = arr
	save_settings()


## Menüden: bu yuvadaki oyuna devam et
func continue_slot(i: int) -> void:
	var d := slot_info(i)
	if d.is_empty():
		return
	cfg["slot"] = clampi(i, 0, 2)
	cfg["mode"] = int(d.get("mode", 0))
	save_settings()
	var lv := int(d.get("progress", 1))
	if bool(d.get("done", false)):
		lv = 1
	start_single_at(clampi(lv, 1, MAX_LEVEL))
