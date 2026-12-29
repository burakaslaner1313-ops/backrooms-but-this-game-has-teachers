extends Node
## Katman oynanışı: etkileşim, görevler, çanta, akıl sağlığı, dolapta saklanma,
## şişe atma, hareketler, olaylar ve yaratığa ipucu veren "yönetmen".

const Story := preload("res://scripts/story.gd")
const Katman := preload("res://scripts/katman.gd")
const Yazi := preload("res://scripts/yazi.gd")
const Gosterge := preload("res://scripts/gosterge.gd")
const Emote := preload("res://scripts/emote.gd")
const Manken := preload("res://scripts/manken.gd")
const CANTA_MAX := 4

const DELILIK := """
shader_type canvas_item;
uniform sampler2D ekran : hint_screen_texture, filter_linear;
uniform float deli = 0.0;
uniform float korku = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 m = uv - 0.5;
	float r = dot(m, m);
	uv += m * sin(TIME * 0.9) * 0.018 * deli;
	uv.x += sin(uv.y * 14.0 + TIME * 1.7) * 0.0035 * deli;
	float k = (0.0012 + r * 0.012) * (deli + korku * 0.6);
	vec3 c = vec3(texture(ekran, uv + m * k).r, texture(ekran, uv).g, texture(ekran, uv - m * k).b);
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g) * vec3(1.02, 0.97, 0.94), deli * 0.55);
	float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.5) + fract(TIME) * 91.0, vec2(12.99, 78.23))) * 43758.5);
	c += (n - 0.5) * (0.012 + 0.05 * deli + 0.02 * korku);
	c *= 1.0 - smoothstep(0.1, 0.62, r) * (0.45 + 0.5 * deli + 0.25 * korku);
	COLOR = vec4(c, 1.0);
}
"""

var main
var gosterge: Control
var emote: Control
var _filtre: ShaderMaterial
var odaktaki = null
var canta := {"su": 0, "hap": 0, "pil": 0, "sise": 0}
var akil := 100.0
var say := 0
var hedef := 0
var rakamlar := {}
var kod_ok := false
var dolap = null
var nefes := 1.0
var supheli := 0.0
var mankenler: Array = []
var _bilgi := {}
var _siseler: Array = []
var _iste_t := 0.0
var _sessiz := 0.0
var _mono: Array = []
var _mono_t := 6.0
var _tel_t := 50.0
var _halus_t := 40.0
var _bitti := false
var _akil_ders := false
var _tehdit_p := 0.0            # yönetmenin baskı göstergesi (0..1)
var _dinlen_t := 0.0            # baskı dolunca oyuncuya verilen nefes payı
var _dolap_say := {}            # hangi dolaba kaç kez saklanıldı
var _tus_panel: PanelContainer
var _tus_lbl: Label
var _tus_giris := ""
var _tuttu := false


func kur(hud: CanvasLayer) -> void:
	var f := ColorRect.new()
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filtre = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DELILIK
	_filtre.shader = sh
	f.material = _filtre
	main.hud_game.add_child(f)
	main.hud_game.move_child(f, 0)
	gosterge = Gosterge.new()
	gosterge.main = main
	gosterge.oy = self
	main.hud_game.add_child(gosterge)
	emote = Emote.new()
	main.hud_game.add_child(emote)
	_tus_kur(hud)


func baslat() -> void:
	_bilgi = Katman.bilgi(main.level)
	akil = clampf(float(main.cfg.get("akil", 100.0)), 45.0, 100.0) if main.level > 1 and not main.online else 100.0
	if main.level == 1:
		canta = {"su": 0, "hap": 0, "pil": 0, "sise": 0}
	say = 0
	hedef = int(_bilgi["n"]) if main.world.gorev != "" else 0
	rakamlar.clear()
	kod_ok = false
	dolap = null
	nefes = 1.0
	supheli = 0.0
	odaktaki = null
	_siseler.clear()
	_bitti = false
	_akil_ders = false
	_sessiz = 0.0
	_tel_t = randf_range(35.0, 80.0)
	_halus_t = 30.0
	_mono = (Story.MONOLOG.get(main.level, []) as Array).duplicate()
	_mono_t = 7.0
	_tus_panel.visible = false
	_tehdit_p = 0.0
	_dinlen_t = 0.0
	_dolap_say.clear()
	if main.anomali == "bolluk":
		canta["sise"] = maxi(int(canta["sise"]), 2)
	main.player.pil_kat = 0.5 if main.anomali == "zifiri" else 1.0
	mankenler.clear()
	if main.level == 8 and not main.online:
		for i in 5:
			var m = Manken.new()
			m.world = main.world
			m.game = main
			main.world.add_child(m)
			var c: Vector2i = main.world.far_cell(main.world.cell_center(main.world.start_cell), 4)
			m.global_position = main.world.cell_center(c) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			mankenler.append(m)


# ================================================================ görev metinleri

func gorev_yazi() -> String:
	var g: String = main.world.gorev
	if g == "":
		return "Çıkış kapısını bul" if main.level < main.MAX_LEVEL else "Koridorun sonuna git"
	var d: Array = Katman.GOREV[g]
	if main.world.exit_unlocked:
		return "Çıkış kapısını bul"
	if g == "sigorta":
		return "%s  %d / %d" % [d[0], main.fuses_have, main.fuses_total] if main.task_stage == 0 else "Sigorta kutusunu çalıştır"
	return "%s  %d / %d" % [d[0], say, hedef] if say < hedef else "Şifreyi kapıya gir"


func gorev_alt() -> String:
	var g: String = main.world.gorev
	if main.world.exit_unlocked:
		return "Yeşil tabelalı kapı  ·  " + _yon(main.world.exit_pos) if g != "" else "Yeşil tabelalı kapıyı ara"
	if g == "kod" and not rakamlar.is_empty():
		var t := ""
		for i in hedef:
			t += str(rakamlar.get(i, "_")) + " "
		return "Şifre:  " + t
	if g == "sigorta" and main.task_stage == 1:
		return _yon(main.world.fuse_box_pos)
	if g != "" and say >= hedef and g != "sigorta":
		return str(Katman.GOREV[g][2])
	return str(Katman.GOREV[g][1])


func gorev_simge() -> String:
	if main.world.exit_unlocked:
		return "kapi"
	return {"anahtar": "anahtar", "sigorta": "sigorta", "vana": "vana", "kod": "kilit", "kaset": "kaset", "dosya": "sayfa", "mum": "mum"}.get(main.world.gorev, "kapi")


func _yon(p: Vector3) -> String:
	var dy: float = p.y - main.player.global_position.y
	if absf(dy) > 2.0:
		return "üst katta" if dy > 0 else "alt katta"
	return main._dir_text(p)


# ================================================================ ağ

func _gonder(m: String, a: Array = []) -> void:
	if main.online:
		callv("rpc", [m] + a)
	else:
		callv(m, a)


func _hosta(m: String, a: Array = []) -> void:
	if main.online and not multiplayer.is_server():
		callv("rpc_id", [1, m] + a)
	else:
		callv(m, a)


@rpc("any_peer", "call_remote", "reliable")
func _req_etk(no: int) -> void:
	if not main.is_host() or main.state != "play" or no < 0 or no >= main.world.etk.size():
		return
	var e = main.world.etk[no]
	if e.durum != 0 or (e.tur == "sigorta_kutusu" and main.fuses_have < main.fuses_total):
		return
	_gonder("_net_etk", [no, main._sender() if not main.online else _gonderen()])


func _gonderen() -> int:
	var s := multiplayer.get_remote_sender_id()
	return s if s != 0 else main.my_id


@rpc("authority", "call_local", "reliable")
func _net_etk(no: int, id: int) -> void:
	if main.state != "play" or no >= main.world.etk.size():
		return
	var e = main.world.etk[no]
	if e.durum != 0:
		return
	e.uygula()
	var ben: bool = id == main.my_id
	var ses: String = {"cekmece": "cekmece", "koli": "sayfa", "vana": "vana", "mum": "salter", "kod_not": "sayfa", "kaset": "salter", "belge": "sayfa", "otomat": "kapi_kapan", "sise": "tik", "sigorta_kutusu": "salter", "telefon": "salter"}.get(e.tur, "")
	if ses != "":
		main.audio.cal3d(ses, e.odak(), main.world)
	match e.tur:
		"cekmece", "koli":
			if ben and main._stat_add("aranan", 1.0) >= 50.0:
				main._ach("cekmece50")
			_icerik(e.icerik, ben, id)
		"vana", "mum":
			_ilerle(ben)
			if main.is_host():
				main._req_noise(e.global_position, 14.0)
		"kaset":
			_ilerle(ben)
			if ben:
				var i := int(e.veri.get("i", 0))
				main._show_paper(Story.KASET_BASLIK[i], "Kayıt cihazı kendi kendine çalışmaya başladı", Story.KASETLER[i])
		"kod_not":
			rakamlar[int(e.veri["i"])] = main.world.kod[int(e.veri["i"])]
			_ilerle(ben)
		"belge":
			_icerik(e.icerik, ben, id)
		"sise":
			if ben:
				_al("sise")
		"otomat":
			if ben:
				_al("su")
				_al("su")
			if main.is_host():
				main._req_noise(e.global_position, 22.0)
		"telefon":
			if ben:
				main._ach("telefon")
				main._story_line(Story.TELEFON[int(e.veri.get("i", 0))], 6.0)
				akil = maxf(akil - 6.0, 3.0)
		"sigorta_kutusu":
			main._net_power(id)


func _ilerle(ben: bool) -> void:
	say += 1
	var g: String = main.world.gorev
	if say >= hedef and g != "kod":
		main.task_stage = 2
		main.world.set_exit_unlocked(true)
		main.audio.cal("kapi_kapan", -4.0)
		main._msg(str(Katman.GOREV[g][2]) + ".", 4.0)
	elif say >= hedef:
		main._msg("Bütün rakamlar tamam. Kapıdaki tuş takımına gir.", 4.0)
	elif ben:
		main._msg("%d / %d" % [say, hedef], 2.0)


func _icerik(ic: String, ben: bool, id: int) -> void:
	if ic == "":
		if ben:
			main._msg("Boş.", 1.4)
		return
	var p := ic.split(":")
	var i := int(p[1]) if p.size() > 1 else 0
	match p[0]:
		"anahtar":
			main.audio.cal("anahtar")
			_ilerle(ben)
			if not ben:
				main._msg("%s bir anahtar buldu." % main._pname(id), 3.0)
		"dosya":
			_ilerle(ben)
			if ben:
				main._show_paper(Story.HASTA_BASLIK[i], "Backrooms Hastanesi  ·  Arşiv", Story.HASTALAR[i])
		"odosya":
			if ben:
				main._unlock_teacher_file(i)
		"belge":
			if ben:
				var arr: Array = main.cfg.get("belgeler", [])
				if not arr.has(i):
					arr.append(i)
					main.cfg["belgeler"] = arr
					main.save_settings()
				if arr.size() >= Story.BELGELER.size():
					main._ach("belge12")
				main._show_paper(Story.BELGE_BASLIK[i], "Bulunan belge  ·  %d / %d" % [arr.size(), Story.BELGELER.size()], Story.BELGELER[i])
		_:
			if ben:
				_al(p[0])


func _al(ad: String) -> void:
	var n := int(canta.get(ad, 0))
	var isim: String = {"su": "Badem suyu", "hap": "Sakinleştirici", "pil": "Pil", "sise": "Boş şişe"}.get(ad, ad)
	if n >= CANTA_MAX:
		main._msg("%s için yer yok." % isim, 1.8)
		return
	canta[ad] = n + 1
	gosterge.parlat(ad)
	main.audio.cal("tik")
	main._msg("%s aldın." % isim, 1.8)


# ================================================================ kare başına

const ORTAM := {1: ["kapi_kapan", "damla"], 2: ["boru", "damla", "kapi_kapan"], 3: ["boru", "boru", "damla"], 4: ["bip", "kapi_kapan", "kalem"], 5: ["kapi", "kapi_kapan"], 6: ["damla", "damla", "boru"], 7: ["damla", "boru", "kapi_kapan"], 8: ["bip", "bip", "kapi", "boru"], 9: ["islak", "boru"], 10: ["kapi_kapan"]}
var _ortam_t := 8.0


## Uzaktan gelen katmana özgü sesler ve suda yürüme
func _ortam_sesi(delta: float) -> void:
	var p = main.player
	var w = main.world
	main.audio.bogukluk(dolap != null, delta)
	main.audio.zemin = "su" if w.su_h > 0.0 and p.global_position.y < 0.6 else str(Katman.bilgi(main.level)["adim"])
	_ortam_t -= delta
	if _ortam_t > 0.0:
		return
	_ortam_t = randf_range(7.0, 19.0)
	var l: Array = ORTAM.get(main.level, ORTAM[1])
	var yer: Vector3 = p.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(9.0, 18.0) + Vector3(0, 1.5, 0)
	main.audio.cal3d(l[randi() % l.size()], yer, w, -9.0, randf_range(0.8, 1.1))


func tick(delta: float, sag: bool) -> void:
	var p = main.player
	_ortam_sesi(delta)
	_iste_t = maxf(_iste_t - delta, 0.0)
	_akil_tick(delta, sag)
	_sise_tick(delta)
	_monolog(delta)
	if not sag:
		odaktaki = null
		return
	if dolap != null:
		_dolap_tick(delta)
		return
	_odak_bul()
	if not p.enabled:
		return
	if odaktaki != null:
		if odaktaki.tut > 0.0:
			if Input.is_action_pressed("interact") and _iste_t <= 0.0:
				if odaktaki.tur == "sigorta_kutusu" and main.fuses_have < main.fuses_total:
					main._msg("Önce bütün sigortaları bul (%d / %d)." % [main.fuses_have, main.fuses_total], 2.0)
					_iste_t = 1.0
				else:
					if odaktaki.ilerleme <= 0.0:
						p.eller.uzan()
					odaktaki.ilerleme += delta
					if fmod(odaktaki.ilerleme, 0.8) < delta and odaktaki.tur == "vana":
						main.audio.cal3d("vana", odaktaki.odak(), main.world, -4.0)
						p.eller.uzan()
					if odaktaki.ilerleme >= odaktaki.tut:
						odaktaki.ilerleme = 0.0
						_kullan(odaktaki)
			else:
				odaktaki.ilerleme = maxf(odaktaki.ilerleme - delta * 1.5, 0.0)
		elif Input.is_action_just_pressed("interact") and _iste_t <= 0.0:
			_kullan(odaktaki)


func _kullan(e) -> void:
	_iste_t = 0.35
	main.player.eller.uzan()
	match e.tur:
		"dolap":
			_dolaba_gir(e)
		"radyo":
			_dinlen()
		"tus":
			_tus_ac()
		_:
			_hosta("_req_etk", [e.no])


func _odak_bul() -> void:
	var cam: Camera3D = main.player.cam
	var o := cam.global_position
	var y := -cam.global_transform.basis.z
	var hc: Vector2i = main.world.world_to_cell(main.player.global_position)
	var en = null
	var puan := 0.86
	for e in main.world.etk:
		if not e.acik():
			continue
		if e.hucre != hc and not main.world.can_move(hc, e.hucre):
			continue
		var v: Vector3 = e.odak() - o
		var u := v.length()
		if u > 2.5:
			continue
		var d := v.normalized().dot(y) + (0.06 if u < 1.0 else 0.0)
		if d > puan:
			puan = d
			en = e
	if en != odaktaki and odaktaki != null:
		odaktaki.ilerleme = 0.0
	odaktaki = en


func _yakin_tehdit() -> Array:
	var en := 999.0
	var kim = null
	for c in main.chasers:
		if c.active:
			var d: float = main.world.mesafe(c.global_position, main.player.global_position)
			if d < en:
				en = d
				kim = c
	return [en, kim]


# ---------------------------------------------------------------- dolapta saklanma

func _dolaba_gir(e) -> void:
	dolap = e
	odaktaki = null
	var p = main.player
	p.kilitli = true
	p.velocity = Vector3.ZERO
	if p.crouching:
		p._set_crouch(false)
	p.global_position = e.global_transform * Vector3(0, 0.02, 0.27)
	p.rotation.y = e.rotation.y + PI
	p.head.rotation.x = 0.0
	p.head.position.y = 1.72
	p.flash_on = false
	nefes = 1.0
	supheli = 0.0
	# yaratık öğrenir: aynı dolap her seferinde daha az güvenli
	if not main.chasers.is_empty() and int(main.chasers[0].teacher_kind) < 0:
		_dolap_say[e.no] = int(_dolap_say.get(e.no, 0)) + 1
		if int(_dolap_say[e.no]) == 2:
			main._story_line("Tahir: Bu dolabı kullanmıştım. Umarım o da hatırlamıyordur.", 4.0)
		elif int(_dolap_say[e.no]) >= 3:
			main._story_line("(Dolabın kapağında yeni tırnak izleri var. Artık burayı biliyor.)", 4.5)
	main.audio.cal3d("kapi", e.odak(), main.world, -10.0)


func dolaptan_cik(zorla: bool = false) -> void:
	if dolap == null:
		return
	var e = dolap
	dolap = null
	var p = main.player
	p.kilitli = false
	p.hidden = false
	p.global_position = e.global_transform * Vector3(0, 0.05, 1.05)
	p.flash_on = true
	_iste_t = 0.5
	main.audio.cal3d("kapi_kapan" if zorla else "kapi", e.odak(), main.world, -8.0)


func _dolap_tick(delta: float) -> void:
	var t := _yakin_tehdit()
	var tut: bool = Input.is_action_pressed("jump") and nefes > 0.0 and not _tuttu
	if Input.is_action_just_released("jump"):
		_tuttu = false
	if tut:
		nefes = maxf(nefes - delta / 5.0, 0.0)
		if nefes <= 0.0:
			_tuttu = true
			main.audio.oh()
			supheli += 0.35
	else:
		nefes = minf(nefes + delta / 4.0, 1.0)
	main.audio.breath_level = 0.0 if tut else 0.35
	if t[0] < 4.2 and t[1] != null and int(t[1].teacher_kind) < 0:
		if tut:
			supheli = maxf(supheli - delta * 0.1, 0.0)
			if t[0] < 3.0:
				main._ach("nefes")
		else:
			supheli += delta * 0.34 * (1.0 + 0.6 * minf(float(_dolap_say.get(dolap.no, 1)) - 1.0, 3.0))
		if supheli >= 1.0:
			supheli = 0.0
			main._msg("SENİ DUYDU!", 2.0)
			dolaptan_cik(true)
			t[1].chasing = true
			t[1]._lose_t = 6.0
			t[1]._avoid_t = 0.0
			return
	else:
		supheli = maxf(supheli - delta * 0.25, 0.0)
	if Input.is_action_just_pressed("interact") and _iste_t <= 0.0:
		dolaptan_cik()


# ---------------------------------------------------------------- güvenli oda

func guvenli_mi() -> bool:
	return main.world.guvenli.x >= 0 and main.world.world_to_cell(main.player.global_position) == main.world.guvenli


func _dinlen() -> void:
	main._ach("guvenli")
	if akil < 15.0:
		main._ach("akil")
	akil = 100.0
	main.player.stamina = 100.0
	if not main.online:
		main.cfg["akil"] = akil
		main._write_slot(main.level, false)
		main.save_settings()
	main._msg("Dinlendin. Oyun kaydedildi.", 3.0)
	main._story_line(["Tahir: Bu şarkıyı biliyorum. Annem mutfakta söylerdi.", "Tahir: Beş dakika. Sadece beş dakika.", "(Radyodaki ses bir an adını söyledi gibi oldu.)"][randi() % 3], 4.5)


# ---------------------------------------------------------------- akıl sağlığı

func _akil_tick(delta: float, sag: bool) -> void:
	var p = main.player
	var d := 0.0
	var ev := guvenli_mi()
	if sag:
		var isik := false
		for l in main.world.lights:
			if l["on"] and not l.has("olu") and not main.world.kesinti and main.world.mesafe(l["pos"] - Vector3(0, main.world.wall_h, 0), p.global_position) < 7.0:
				isik = true
				break
		var fener: bool = p.flash_on and p.battery > 0.0
		d = 0.06 if isik else (0.16 if fener else 0.75)
		if main.world.gorev == "kaset" or main.level == 6:
			d += 0.22                      # havuz: burada kalmak insanı unutturur
		if main.level == 9:
			d += 0.1
		var t := _yakin_tehdit()
		if t[0] < 14.0:
			d += 1.6 * (1.0 - t[0] / 14.0)
			if t[1].chasing:
				d += 1.0
		if ev:
			d = -9.0
		if main.kabus:
			d *= 1.4 if d > 0.0 else 1.0
		akil = clampf(akil - d * delta, 0.0, 100.0)
	var deli := clampf(1.0 - akil / 55.0, 0.0, 1.0)
	_filtre.set_shader_parameter("deli", deli)
	_filtre.set_shader_parameter("korku", main.korku)
	main.audio.radyo(1.0 if ev else (0.0 if main.world.guvenli.x < 0 else clampf(1.0 - main.world.mesafe(main.world.cell_center(main.world.guvenli), p.global_position) / 16.0, 0.0, 1.0) * 0.45))
	if sag and akil < 40.0 and main.level < main.MAX_LEVEL:
		_halus_t -= delta
		if _halus_t <= 0.0:
			_halus_t = randf_range(10.0, 26.0) * (0.4 + akil / 50.0)
			match randi() % 5:
				0: main.audio.cal3d("hirilti", p.global_position + p.global_transform.basis.z * 3.0, main.world, -6.0)
				1: main.audio.whisper()
				2: main._story_line(["(Duvar adını söyledi.)", "(Arkandaki ayak sesleri seninle aynı anda durdu.)", "(Ellerin bir an çok uzun göründü.)", "(Annenin yüzünü hatırlayamadın.)"][randi() % 4], 3.5)
				3: main._scare_t = 0.0
				4: main.audio.cal3d("kapi_kapan", p.global_position + Vector3(randf_range(-6, 6), 1, randf_range(-6, 6)), main.world, -3.0)
	if sag and akil <= 0.0 and not _akil_ders and dolap == null:
		# ilk çöküşte gözünü sınıfta açarsın; ikincisi yolun sonu
		_akil_ders = true
		akil = 50.0
		main.akil_dersi()
	elif sag and akil <= 0.0 and not _bitti and not main.online:
		_bitti = true
		main.son_oyna("kalan")


func manken_dokundu(_m) -> void:
	akil = maxf(akil - 24.0, 2.0)
	main.audio.sting()
	main.audio.cal("takirti")
	main.player.shake = 1.0
	main.player.flash_flicker = 1.0
	main._story_line("(Soğuk, sert bir el omzuna dokundu.)", 3.0)


# ---------------------------------------------------------------- çanta

func esya_kullan(ad: String) -> void:
	if int(canta.get(ad, 0)) <= 0 or not main.player.enabled:
		return
	var p = main.player
	match ad:
		"su":
			p.stamina = 100.0
			p.exhausted = false
			akil = minf(akil + 14.0, 100.0)
			main.audio.cal("damla")
			main._msg("Badem suyu içtin.", 2.0)
			if main._stat_add("bottles", 1.0) >= 5.0:
				main._ach("badem5")
		"hap":
			akil = minf(akil + 45.0, 100.0)
			main._msg("Eller titremeyi bıraktı.", 2.0)
		"pil":
			if p.battery > 90.0:
				main._msg("Fenerin zaten dolu.", 1.8)
				return
			p.battery = 100.0
			main._ach("pil")
			main.audio.cal("salter", -8.0)
			main._msg("Yeni pil taktın.", 2.0)
	canta[ad] = int(canta[ad]) - 1
	p.eller.uzan()


func sise_at() -> void:
	if int(canta["sise"]) <= 0 or not main.player.enabled or dolap != null:
		return
	canta["sise"] = int(canta["sise"]) - 1
	main.player.eller.uzan()
	var cam: Camera3D = main.player.cam
	var y := -cam.global_transform.basis.z
	_gonder("_net_sise", [cam.global_position + y * 0.5, y * 11.0 + Vector3(0, 2.2, 0)])


@rpc("any_peer", "call_local", "reliable")
func _net_sise(pos: Vector3, hiz: Vector3) -> void:
	if main.state != "play":
		return
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.4, 0.25, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	main.world._dcyl(n, 0.036, 0.17, Vector3.ZERO, m)
	main.world._dcyl(n, 0.014, 0.08, Vector3(0, 0.12, 0), m)
	main.world.add_child(n)
	n.global_position = pos
	_siseler.append([n, hiz, m])


func _sise_tick(delta: float) -> void:
	for i in range(_siseler.size() - 1, -1, -1):
		var s: Array = _siseler[i]
		var n: Node3D = s[0]
		var v: Vector3 = s[1]
		v.y -= 9.8 * delta
		s[1] = v
		var yeni := n.global_position + v * delta
		var q := PhysicsRayQueryParameters3D.create(n.global_position, yeni)
		q.exclude = [main.player.get_rid()]
		var h: Dictionary = n.get_world_3d().direct_space_state.intersect_ray(q)
		n.global_position = yeni
		n.rotation += Vector3(9, 4, 2) * delta
		if not h.is_empty() or yeni.y < -1.0:
			var y: Vector3 = h.get("position", yeni)
			main.audio.cal3d("cam", y, main.world, 4.0)
			_kirik(y, h.get("normal", Vector3.UP), s[2])
			n.queue_free()
			_siseler.remove_at(i)
			if main.is_host():
				for c in main.chasers:
					if c.active and int(c.teacher_kind) < 0 and main.world.mesafe(c.global_position, y) < 26.0:
						if c.chasing and randf() < 0.6:
							c.chasing = false
						if not c.chasing:
							main._ach("cam")
				main._req_noise(y, 26.0)


func _kirik(p: Vector3, nrm: Vector3, m: Material) -> void:
	var k := CPUParticles3D.new()
	k.amount = 22
	k.one_shot = true
	k.explosiveness = 1.0
	k.lifetime = 1.4
	k.direction = nrm
	k.spread = 60.0
	k.initial_velocity_min = 1.0
	k.initial_velocity_max = 3.6
	k.angular_velocity_max = 400.0
	var b := BoxMesh.new()
	b.size = Vector3(0.035, 0.004, 0.02)
	b.material = m
	k.mesh = b
	main.world.add_child(k)
	k.global_position = p + nrm * 0.03
	k.emitting = true
	get_tree().create_timer(2.5).timeout.connect(k.queue_free)


# ---------------------------------------------------------------- hareketler

func hareket_yap(ad: String) -> void:
	if ad == "" or main.player == null:
		return
	main.player.eller.hareket(ad)
	if ad == "alkis":
		main._on_player_noise(12.0)
	var t := _yakin_tehdit()
	if ad == "salla" and t[0] < 15.0 and int(t[1].teacher_kind) < 0:
		main._ach("emote")
		main._story_line("(Yaratık bir an durdu. Başını yana eğdi.)", 3.5)
		if main.is_host():
			t[1].sasir = 2.5
	if ad == "dans" and guvenli_mi():
		main._ach("dans")
	if main.online:
		rpc("_net_hareket", ad)


@rpc("any_peer", "call_remote", "reliable")
func _net_hareket(ad: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if main.puppets.has(id):
		main.puppets[id].hareket(ad)


# ---------------------------------------------------------------- iç ses, telefon, yönetmen

func _monolog(delta: float) -> void:
	if not _mono.is_empty():
		_mono_t -= delta
		if _mono_t <= 0.0 and not main.story_sub.visible:
			main._story_line(_mono.pop_front(), 4.5)
			_mono_t = randf_range(14.0, 24.0)
	_tel_t -= delta
	if _tel_t <= 0.0:
		_tel_t = 6.0
		for e in main.world.etk:
			if e.tur == "telefon" and e.durum == 0:
				var d: float = main.world.mesafe(e.global_position, main.player.global_position)
				if d < 20.0:
					main.audio.cal3d("telefon", e.odak(), main.world, 2.0)


## Yönetmen: yaratık oyuncunun yerini bilmez. Uzun süre sessizlik olursa yakın bir ipucu alır;
## uzun süre dibinde dolaşırsa da uzağa yollanır ki gerilim boşalıp yeniden kurulabilsin.
func yonet(delta: float) -> void:
	var hedefler: Array = main.alive_targets()
	var en := 999.0
	for c in main.chasers:
		if c.active:
			for t in hedefler:
				en = minf(en, main.world.mesafe(c.global_position, t.global_position))
	_dinlen_t = maxf(_dinlen_t - delta, 0.0)
	_tehdit_p = clampf(_tehdit_p + delta * (0.085 if en < 9.0 else (0.045 if en < 16.0 else -0.03)), 0.0, 1.0)
	if _tehdit_p >= 1.0 and not main.kabus:
		var bos := true
		for c in main.chasers:
			if c.active and c.chasing:
				bos = false
		if bos and not hedefler.is_empty():
			_tehdit_p = 0.0
			_dinlen_t = randf_range(22.0, 34.0)
			for c in main.chasers:
				if c.active:
					c.uzaklas(hedefler[0].global_position)
	if _dinlen_t > 0.0:
		_sessiz = 0.0
		return
	var kovalanan := false
	for c in main.chasers:
		if c.active and c.chasing:
			kovalanan = true
	if kovalanan:
		_sessiz = -25.0                    # kovalamacadan sonra nefes payı
		return
	_sessiz += delta
	if _sessiz > (26.0 if main.kabus else 42.0):
		_sessiz = 0.0
		var h: Array = main.alive_targets()
		if h.is_empty():
			return
		var t = h[randi() % h.size()]
		if t.hidden:
			return
		for c in main.chasers:
			if c.active:
				var hc: Vector2i = main.world.fx_random_cell_near(main.world.world_to_cell(t.global_position), 3)
				c.hear(main.world.cell_center(hc), 999.0)
				break


# ================================================================ tuş takımı

func _tus_kur(hud: CanvasLayer) -> void:
	_tus_panel = PanelContainer.new()
	_tus_panel.set_anchors_preset(Control.PRESET_CENTER)
	_tus_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tus_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.09, 0.1, 0.97)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(22)
	sb.border_color = Color(0.3, 0.3, 0.32)
	sb.set_border_width_all(2)
	_tus_panel.add_theme_stylebox_override("panel", sb)
	hud.add_child(_tus_panel)
	_tus_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_tus_panel.add_child(v)
	_tus_lbl = Label.new()
	_tus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tus_lbl.add_theme_font_override("font", Yazi.baslik(10))
	_tus_lbl.add_theme_font_size_override("font_size", 52)
	_tus_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
	var ek := StyleBoxFlat.new()
	ek.bg_color = Color(0.02, 0.07, 0.03)
	ek.set_corner_radius_all(8)
	_tus_lbl.add_theme_stylebox_override("normal", ek)
	v.add_child(_tus_lbl)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for t in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Sil", "0", "Çık"]:
		var b := Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(84, 62)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Yazi.govde(650))
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void: _tus_bas(t))
		g.add_child(b)


func _tus_ac() -> void:
	_tus_giris = ""
	_tus_goster()
	_tus_panel.visible = true
	main.player.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func tus_acik() -> bool:
	return _tus_panel != null and _tus_panel.visible


func tus_kapat() -> void:
	_tus_panel.visible = false
	main._fare_yakala()
	main._enable_player_soon()


func _tus_goster() -> void:
	_tus_lbl.text = _tus_giris + "_".repeat(maxi(4 - _tus_giris.length(), 0))


func _tus_bas(t: String) -> void:
	main.audio.cal("tik")
	if t == "Çık":
		tus_kapat()
		return
	if t == "Sil":
		_tus_giris = _tus_giris.left(-1)
	elif _tus_giris.length() < 4:
		_tus_giris += t
	_tus_goster()
	if _tus_giris.length() == 4:
		if _tus_giris == main.world.kod:
			_tus_lbl.text = "AÇIK"
			_hosta("_req_kod", [_tus_giris])
			get_tree().create_timer(0.7).timeout.connect(tus_kapat)
		else:
			_tus_giris = ""
			_tus_lbl.text = "HATA"
			main.audio.sting()
			main._on_player_noise(16.0)


func tus_klavye(ev: InputEventKey) -> void:
	var k := ev.keycode
	if k >= KEY_0 and k <= KEY_9:
		_tus_bas(str(k - KEY_0))
	elif k >= KEY_KP_0 and k <= KEY_KP_9:
		_tus_bas(str(k - KEY_KP_0))
	elif k == KEY_BACKSPACE:
		_tus_bas("Sil")
	elif k == KEY_ESCAPE:
		tus_kapat()


@rpc("any_peer", "call_remote", "reliable")
func _req_kod(k: String) -> void:
	if main.is_host() and k == main.world.kod:
		_gonder("_net_kod")


@rpc("authority", "call_local", "reliable")
func _net_kod() -> void:
	kod_ok = true
	main.task_stage = 2
	main.world.set_exit_unlocked(true)
	main.audio.cal("kapi_kapan", -3.0)
	main._msg("Kilit açıldı.", 3.0)
