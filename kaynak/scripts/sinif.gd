extends Node3D
## 3 boyutlu sınıf. Sırada oturursun, kağıt önünde durur; bakıp tıklayarak işaretlersin.
## Yandaki arkadaşının kağıdına bakabilirsin ama hoca görürse direkt yenilirsin.
## PTU: hoca tahtaya dönükken kalkıp koridordan bahçeye kaçabilirsin.

const Dil := preload("res://scripts/dil.gd")
const FX := preload("res://scripts/fx.gd")
const Yazi := preload("res://scripts/yazi.gd")
const Ikon := preload("res://scripts/ikon.gd")
const KW := 0.42
const KH := 0.58
const KY := 0.792
const SINAV_SURE := 150.0

var main
var o := Vector3.ZERO               # sınıfın dünyadaki başlangıcı
var ders := ""
var hoca: Node3D
var durum := ""                     # giris, sinav, ptu, kacis, bahce, bitti
var sure := 0.0
var supheli := 0.0
var _t := 0.0
var _kagit                          # Kagit
var _ark                            # arkadaşın Kagit'ı
var _vp: Array = []
var _uzeri := -1                    # işaretçinin üstündeki seçenek (soru*4+şık), 99: teslim
var _hoca_mod := "tahta"
var _hoca_t := 3.0
var _hoca_h := Vector3.ZERO
var _hoca_bas := 0.0
var _goruyor := false
var _bakti := 0.0
var _kopya := false
var _ust: Control
var _kacis_t := 0.0
var _kapi: Node3D
var _fov := 0.0
var _fov2 := 0.0
var _iz: Array = []
var _bilgi := {}                     # ortadaki kart: {baslik, satir: [[metin, renk]], renk}
var _bilgi_a := 0.0
var _bak := 0.0                      # >0: baş kendiliğinden kağıda eğiliyor
var _sonuc_t := 0.0


class Kagit extends Control:
	var sorular: Array = []
	var isaret: Array = [-1, -1, -1, -1]
	var baslik := ""
	var isim := ""
	var uzeri := -1
	var teslim := true
	var not_yazi := ""
	var aktif := -1                   # klavyeyle işaretlenecek soru
	var dogru: Array = []             # teslimden sonra hocanın kırmızı kalemi

	func _draw() -> void:
		var f: Font = Yazi.govde(560)
		var k: Font = Yazi.govde(750)
		var el: Font = Yazi.el()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.92, 0.87))
		for i in 26:
			draw_line(Vector2(40, 190 + i * 40), Vector2(size.x - 40, 190 + i * 40), Color(0.55, 0.65, 0.8, 0.13), 1.5)
		draw_line(Vector2(66, 0), Vector2(66, size.y), Color(0.85, 0.3, 0.3, 0.25), 2.0)
		var m := Color(0.13, 0.12, 0.13)
		draw_string(k, Vector2(84, 74), Dil.t(baslik), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, m)
		draw_string(f, Vector2(84, 122), Dil.t("Adı Soyadı:"), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, m)
		draw_string(el, Vector2(232, 124), isim, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(0.1, 0.16, 0.5))
		draw_line(Vector2(84, 146), Vector2(size.x - 50, 146), m, 2.5)
		for s in sorular.size():
			var q: Dictionary = sorular[s]
			var y := 196.0 + s * 205.0
			draw_multiline_string(k, Vector2(84, y), "%d.  %s" % [s + 1, Dil.t(q["q"])], HORIZONTAL_ALIGNMENT_LEFT, size.x - 130, 27, 2, m)
			if s == aktif:
				draw_rect(Rect2(74, y - 27, 5, 172), Color(0.85, 0.55, 0.1, 0.9))
			for i in 4:
				var p := Vector2(110 + (i % 2) * 330, y + 84 + (i / 2) * 58)
				if s < dogru.size():
					if dogru[s] == i:
						draw_arc(p + Vector2(8, -9), 23.0, 0, TAU, 32, Color(0.1, 0.5, 0.2), 4.0, true)
					elif isaret[s] == i:
						draw_line(p + Vector2(-16, -32), p + Vector2(32, 14), Color(0.8, 0.08, 0.06), 5.0, true)
						draw_line(p + Vector2(32, -32), p + Vector2(-16, 14), Color(0.8, 0.08, 0.06), 5.0, true)
				var ustunde := uzeri == s * 4 + i
				if ustunde:
					draw_rect(Rect2(p + Vector2(-16, -34), Vector2(318, 50)), Color(1.0, 0.85, 0.3, 0.45))
				draw_arc(p + Vector2(8, -9), 14.0, 0, TAU, 28, m, 2.5, true)
				draw_string(f, p + Vector2(34, 0), "%s) %s" % [["A", "B", "C", "D"][i], Dil.t(str(q["options"][i]))], HORIZONTAL_ALIGNMENT_LEFT, 268, 25, m)
				if isaret[s] == i:
					var c := Color(0.1, 0.16, 0.5)
					for j in 7:
						draw_line(p + Vector2(-5 + j * 4.2, -20 + (j % 2) * 4), p + Vector2(-2 + j * 3.4, 3 - (j % 3) * 2), c, 3.6, true)
		if teslim:
			var r := Rect2(size.x * 0.5 - 170, size.y - 88, 340, 60)
			draw_rect(r, Color(0.2, 0.45, 0.25) if uzeri == 99 else Color(0.16, 0.16, 0.17))
			draw_string(k, r.position + Vector2(0, 41), Dil.t("KAĞIDI TESLİM ET"), HORIZONTAL_ALIGNMENT_CENTER, 340, 27, Color.WHITE)
		if not_yazi != "":
			draw_string(el, Vector2(size.x - 330, 110), not_yazi, HORIZONTAL_ALIGNMENT_CENTER, 300, 84, Color(0.8, 0.08, 0.06))


class Ust extends Control:
	var s
	func _draw() -> void:
		s.ust_ciz(self)


func kur() -> void:
	_ust = Ust.new()
	_ust.s = self
	_ust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.add_child(_ust)
	_ust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ust.visible = false


## Kağıt yalnızca değişince yeniden çizilir
func _tazele(k: Kagit) -> void:
	k.queue_redraw()
	(k.get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _kagit_kur(poz: Vector3, donus: float) -> Kagit:
	var vp := SubViewport.new()
	vp.size = Vector2i(760, 1050)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.disable_3d = true
	add_child(vp)
	var k := Kagit.new()
	k.size = Vector2(760, 1050)
	vp.add_child(k)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(KW, KH)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.roughness = 0.9
	mi.material_override = m
	mi.position = poz
	mi.rotation = Vector3(-PI * 0.5, donus, 0)
	add_child(mi)
	_vp.append(vp)
	_vp.append(mi)
	k.set_meta("mi", mi)
	return k


func _ogrenci(poz: Vector3, renk: Color) -> void:
	if main._model_player == null:
		return
	var n := main._model_player.duplicate() as Node3D
	n.visible = true
	add_child(n)
	n.position = poz
	_vp.append(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt: Material = mi.mesh.surface_get_material(i)
			if mt is StandardMaterial3D and str(mt.resource_name).begins_with("sweat"):
				var y := mt.duplicate() as StandardMaterial3D
				y.albedo_color = renk.darkened(0.35) if str(mt.resource_name).ends_with("koyu") else renk
				mi.set_surface_override_material(i, y)
	var ap := FX.find_anim_player(n)
	if ap != null:
		ap.play(FX.pick_anim(ap, ["otur"]))
		ap.seek(randf() * 2.0)


func basla(l: String, h: Node3D) -> void:
	temizle()
	ders = l
	hoca = h
	o = main.world.class_origin
	position = o
	_kapi = main.world.sinif_kapi
	_kapi.rotation.y = 0.0
	_fov = 0.0
	_fov2 = 0.0
	supheli = 0.0
	_kopya = false
	_bakti = 0.0
	_t = 0.0
	durum = "giris"
	sure = SINAV_SURE
	_ust.visible = true
	# arkadaş sırası (senin hemen solunda) ve sınıftaki öğrenciler
	for d in [[Vector3(1.2, 0.05, 0.56), Vector3(-1.32, 0.76, 1.2)], [Vector3(1.16, 0.32, 0.03), Vector3(-1.32, 0.58, 0.94)], [Vector3(0.42, 0.04, 0.4), Vector3(-1.32, 0.45, 1.85)], [Vector3(0.42, 0.34, 0.03), Vector3(-1.32, 0.72, 2.06)], [Vector3(0.05, 0.74, 0.5), Vector3(-0.78, 0.37, 1.2)], [Vector3(0.05, 0.74, 0.5), Vector3(-1.86, 0.37, 1.2)]]:
		_vp.append(main.world._dbox(self, d[0], d[1], main.world._ahsap(Color(0.6, 0.42, 0.24), 0.5)))
	_ogrenci(Vector3(-1.32, 0, 1.78), Color(0.12, 0.3, 0.5))
	for q in [[Vector3(-3, 0, -0.62), Color(0.2, 0.42, 0.25)], [Vector3(3, 0, -0.62), Color(0.5, 0.42, 0.15)], [Vector3(3, 0, 1.78), Color(0.35, 0.18, 0.4)], [Vector3(-3, 0, 4.18), Color(0.4, 0.4, 0.42)]]:
		_ogrenci(q[0], q[1])
	main.player.frozen = true
	main.player.enabled = main.menu.current == ""
	main.player.global_position = o + Vector3(0, 0.02, 1.86)
	main.player.rotation.y = 0.0
	main.player.head.position.y = 1.2
	main.player.head.rotation = Vector3(-0.2, 0, 0)
	if main.menu.current == "":
		main._fare_yakala()
	_bilgi = _kurallar()
	_bilgi_a = 0.0
	_bak = 0.0
	_iz = []
	_hoca_mod = "gir"
	_hoca_t = 0.0
	hoca.global_position = o + Vector3(4.4, 0, -5.2)
	_hoca_h = Vector3(-3.4 if ders == "ptu" else -1.2, 0, -4.7)
	if ders != "ptu":
		_kagit = _kagit_kur(Vector3(0, KY, 1.24), 0.0)
		_ark = _kagit_kur(Vector3(-1.2, KY, 1.24), 0.12)
		_sorular()
	main.world.board_label.text = "PTU\n\nBu derste bir şey yapılmayacak." if ders == "ptu" else "%s SINAVI\n\nKonuşmak yasak.\nKopya çeken direkt kalır." % main.LESSON_NAMES.get(ders, "")
	main.world.set_kapi_isik(false)


## Derse girince ekrana gelen kısa kural kartı
func _kurallar() -> Dictionary:
	var iyi := Color(0.62, 0.92, 0.6)
	var kotu := Color(1.0, 0.45, 0.36)
	var duz := Color(0.96, 0.94, 0.88)
	var l: Array = []
	if ders == "ptu":
		l = [["Dersin bitmesini bekle ya da hoca tahtaya dönükken bahçeye kaç.", duz], ["Bahçeye varırsan aklın yerine gelir.", iyi], ["Kaçarken yakalanırsan oyun biter.", kotu]]
	else:
		l = [["4 sorudan en az 3'ünü doğru yap.", duz], ["Geçersen can kaybetmeden geri dönersin.", iyi]]
		if main.max_lives <= 0:
			l.append(["Kalırsan aklın karışır.", kotu])
		elif main.son_can():
			l.append(["Bu son canın: kalırsan oyun biter.", kotu])
		else:
			l.append(["Kalırsan 1 can kaybedersin.", kotu])
		l.append(["Hoca bakarken kopya çekersen oyun anında biter.", kotu])
	return {"baslik": "%s DERSİ" % main.LESSON_NAMES.get(ders, "") if ders == "ptu" else "%s SINAVI" % main.LESSON_NAMES.get(ders, ""), "satir": l, "renk": Color(1.0, 0.84, 0.42)}


func _sorular() -> void:
	var bank: Array = {"kimya": main.CHEM, "biyoloji": main.BIO}.get(ders, Dil.ENG_SORU if Dil.ingilizce else main.ENG)
	main.exam = main._bank_qs(bank, "", 4)
	_kagit.sorular = main.exam
	_kagit.baslik = "%s SINAVI" % main.LESSON_NAMES.get(ders, "")
	_kagit.isim = str(main.cfg["name"])
	_ark.sorular = main.exam
	_ark.baslik = _kagit.baslik
	_ark.isim = "Kerem"
	_ark.teslim = false
	var yanlis := randi() % 4 if randf() < 0.45 else -1
	for i in main.exam.size():
		var q: Dictionary = main.exam[i]
		var d: int = (q["options"] as Array).find(q["answer"])
		_ark.isaret[i] = posmod(d + 1 + randi() % 3, 4) if i == yanlis else -1
		_ark.set_meta("c%d" % i, _ark.isaret[i] if i == yanlis else d)
		_ark.isaret[i] = -1


func temizle() -> void:
	for n in _vp:
		if is_instance_valid(n):
			n.queue_free()
	_vp.clear()
	_kagit = null
	_ark = null
	_bilgi = {}
	durum = ""
	if _ust != null:
		_ust.visible = false


# ================================================================ kare başına

func tick(delta: float) -> void:
	if hoca == null or not is_instance_valid(hoca):
		return
	_t += delta
	_ust.queue_redraw()
	var p = main.player
	if durum in ["giris", "sinav", "ptu"]:
		p.rotation.y = clampf(wrapf(p.rotation.y, -PI, PI), -1.9, 1.9)
		p.head.position.y = lerpf(p.head.position.y, 1.2, delta * 6.0)
	if _bak > 0.0:
		_bak -= delta
		p.rotation.y = lerp_angle(p.rotation.y, 0.0, minf(1.0, delta * 6.0))
		p.head.rotation.x = lerpf(p.head.rotation.x, -0.55, minf(1.0, delta * 6.0))
	_bilgi_a = move_toward(_bilgi_a, 1.0 if durum in ["giris", "sonuc"] else 0.0, delta * 4.0)
	match durum:
		"giris":
			var geldi := _yuru(_hoca_h, 1.9, delta)
			var gec: bool = _t > 0.35 and p.enabled and (Input.is_action_just_pressed("sec") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"))
			if _t > 5.0 or gec:
				durum = "ptu" if ders == "ptu" else "sinav"
				_t = 0.0
				if ders == "ptu":
					hoca.global_position = o + _hoca_h
					main._ptu_start()
					main.class_time = main.PTU_TIME
				else:
					# hoca masasına yürümeyi sürdürür, sen kağıda eğilirsin
					_hoca_mod = "bak" if geldi else "don"
					_hoca_t = 3.0
					_bak = 0.7
					main.audio.cal("zil", -9.0)
		"sinav":
			_sinav(delta)
		"ptu":
			_ptu(delta)
		"kacis":
			_kacis(delta)
		"sonuc":
			main.player.cam.fov = lerpf(main.player.cam.fov, 52.0, minf(1.0, delta * 5.0))
		"bahce":
			if _t > 5.0:
				durum = "bitti"
				main._leave_class("Teneffüs bitti.")


## Hoca sınıf içinde bir noktaya yürür; vardıysa true
func _yuru(h: Vector3, hiz: float, delta: float) -> bool:
	var g := o + h
	var v := Vector3(g.x - hoca.global_position.x, 0, g.z - hoca.global_position.z)
	if v.length() < 0.12:
		main.hoca_anim(hoca, 0.0)
		return true
	hoca.global_position += v.normalized() * minf(hiz * delta, v.length())
	hoca.rotation.y = lerp_angle(hoca.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 7.0))
	main.hoca_anim(hoca, hiz)
	return false


func _hoca_gorur() -> bool:
	var p: Vector3 = main.player.global_position - hoca.global_position
	p.y = 0
	var y := -hoca.global_transform.basis.z
	return y.dot(p.normalized()) > 0.42


func _sinav(delta: float) -> void:
	sure -= delta
	main.world.clock_label.text = "%02d:%02d" % [int(sure) / 60, int(sure) % 60]
	# Kerem soruları yavaş yavaş çözer
	for i in 4:
		if _ark.isaret[i] < 0 and _t > 9.0 + i * 13.0:
			_ark.isaret[i] = int(_ark.get_meta("c%d" % i))
			main.audio.cal3d("kalem", o + Vector3(-1.2, 0.8, 1.2), self, -6.0)
	# hoca devriyesi
	_hoca_t -= delta
	match _hoca_mod:
		"gir", "bak":
			hoca.rotation.y = lerp_angle(hoca.rotation.y, PI + sin(_t * 0.7) * 0.75, delta * 3.0)
			main.hoca_anim(hoca, 0.0)
			if _hoca_t <= 0.0:
				var r := randf()
				if r < 0.45:
					_hoca_mod = "tahta"
					_hoca_t = randf_range(4.0, 7.5)
				else:
					_hoca_mod = "gez"
					_hoca_h = [Vector3(-4.2, 0, -1.0), Vector3(-4.2, 0, 4.9), Vector3(1.6, 0, 4.9), Vector3(1.6, 0, -2.6), Vector3(4.3, 0, 2.0)][randi() % 5]
		"tahta":
			hoca.rotation.y = lerp_angle(hoca.rotation.y, 0.0, delta * 5.0)
			main.hoca_anim(hoca, 0.0)
			if _hoca_t <= 0.0:
				_hoca_mod = "bak"
				_hoca_t = randf_range(3.0, 6.0)
		"gez":
			if _yuru(_hoca_h, 1.15, delta):
				if randf() < 0.5:
					_hoca_mod = "bak"
					_hoca_t = randf_range(1.5, 3.0)
				else:
					_hoca_mod = "don"
					_hoca_h = Vector3(randf_range(-2.5, 1.0), 0, -4.7)
		"don":
			if _yuru(_hoca_h, 1.15, delta):
				_hoca_mod = "bak"
				_hoca_t = randf_range(2.0, 5.0)
	_goruyor = _hoca_gorur()
	# nereye bakıyorum: kendi kağıdım mı, Kerem'inki mi
	var cam: Camera3D = main.player.cam
	var g := cam.global_position - o
	var y := -cam.global_transform.basis.z
	_uzeri = -1
	var kopyada := false
	var kendi := false
	if y.y < -0.05:
		var v := g + y * ((KY - g.y) / y.y)
		var u := _kagitta(g, y)
		if u != Vector2.INF:
			if u.x > 0 and u.x < 1 and u.y > 0 and u.y < 1:
				_uzeri = _bul(u * Vector2(760, 1050))
			var pay := 0.22 if _fov2 > 0.0 else 0.0
			kendi = u.x > -pay and u.x < 1.0 + pay and u.y > -pay and u.y < 1.0 + pay
		if absf(v.x + 1.2) < 0.42 and absf(v.z - 1.24) < 0.44:
			kopyada = true
	_kagit.uzeri = _uzeri
	_kagit.aktif = _aktif_soru()
	var iz := [_uzeri, _kagit.aktif, _kagit.isaret.hash(), _ark.isaret.hash()]
	if iz != _iz:
		_iz = iz
		_tazele(_kagit)
		_tazele(_ark)
	# kendi kağıdına bakınca kağıdı eline alırsın: yazılar düz karşına gelir
	var kal := ease(_fov2, -1.8)
	var kmi: Node3D = _kagit.get_meta("mi")
	# bakış doğrultusu üstünde yaklaşır ve göze döner: nişangah kağıttaki yerinden kaymaz
	var c0 := Vector3(0, KY, 1.24)
	var c1 := c0.lerp(Vector3(0, g.y, g.z), 0.26 * kal)
	var bk := Vector3(0, g.y, g.z) - c1
	kmi.position = c1
	kmi.rotation.x = lerpf(-PI * 0.5, -atan2(bk.y, bk.z), kal * 0.9)
	# kopyaya bakınca hafif eğilip yakınlaşır
	_fov = move_toward(_fov, 1.0 if kopyada else 0.0, delta * 3.5)
	_fov2 = move_toward(_fov2, 1.0 if kendi else 0.0, delta * 3.0)
	cam.fov = lerpf(lerpf(main.player.base_fov, 44.0, ease(_fov2, 0.6)), 30.0, ease(_fov, 0.6))
	cam.position.x = lerpf(0.0, -0.32, _fov)
	if kopyada:
		_bakti += delta
		if _bakti > 1.2:
			_kopya = true
		if _goruyor:
			var yakin := clampf(1.6 - hoca.global_position.distance_to(main.player.global_position) / 9.0, 0.7, 1.6)
			supheli += delta * 0.95 * yakin
	else:
		supheli = maxf(supheli - delta * 0.35, 0.0)
	if supheli >= 1.0:
		_yakalandi("Kopya çekerken yakalandın.", "kopya_yakalan")
		return
	if (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("sec")) and not main.oy.tus_acik():
		sec()
	elif Input.is_action_just_pressed("jump") and main.player.enabled and hepsi_dolu():
		_teslim()
		return
	if sure <= 0.0 and durum == "sinav":
		_teslim()


## Işının kağıt üstündeki yeri (0..1); kağıt kalkıp eğilse de doğru çalışır
func _kagitta(g: Vector3, y: Vector3) -> Vector2:
	var km: Transform3D = (_kagit.get_meta("mi") as Node3D).transform.affine_inverse()
	var a := km * g
	var b := km.basis * y
	if absf(b.z) <= 0.001 or -a.z / b.z < 0.0:
		return Vector2.INF
	var q := a - b * (a.z / b.z)
	return Vector2(q.x / KW + 0.5, 0.5 - q.y / KH)


func hepsi_dolu() -> bool:
	return _kagit != null and not _kagit.isaret.has(-1)


## Klavyeyle işaretlenecek soru: baktığın soru, yoksa ilk boş soru
func _aktif_soru() -> int:
	if _uzeri >= 0 and _uzeri < 16:
		return _uzeri / 4
	return _kagit.isaret.find(-1)


## 1-4: şıkkı doğrudan işaretle
func _unhandled_input(ev: InputEvent) -> void:
	if durum != "sinav" or not main.player.enabled or main.chat_open or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var i := -1
	if ev.physical_keycode >= KEY_1 and ev.physical_keycode <= KEY_4:
		i = ev.physical_keycode - KEY_1
	elif ev.physical_keycode >= KEY_KP_1 and ev.physical_keycode <= KEY_KP_4:
		i = ev.physical_keycode - KEY_KP_1
	var s := _aktif_soru()
	if i >= 0 and s >= 0:
		_isaretle(s, i)
		get_viewport().set_input_as_handled()


func _isaretle(s: int, i: int) -> void:
	_kagit.isaret[s] = i
	main.audio.cal("kalem", -4.0)


## Dokunmatik: şıkka parmakla dokununca işaretlenir
func dokun(ekran: Vector2) -> void:
	if durum == "giris":
		_t = maxf(_t, 5.0)
		return
	if durum != "sinav":
		return
	var cam: Camera3D = main.player.cam
	var u := _kagitta(cam.project_ray_origin(ekran) - o, cam.project_ray_normal(ekran))
	if u == Vector2.INF or u.x <= 0 or u.x >= 1 or u.y <= 0 or u.y >= 1:
		return
	_uzeri = _bul(u * Vector2(760, 1050))
	sec()


func _bul(p: Vector2) -> int:
	if p.y > 1050 - 92 and absf(p.x - 380) < 175:
		return 99
	for s in 4:
		var y := 196.0 + s * 205.0
		for i in 4:
			var q := Vector2(94 + (i % 2) * 330, y + 50 + (i / 2) * 58)
			if Rect2(q, Vector2(318, 50)).has_point(p):
				return s * 4 + i
	return -1


func sec() -> void:
	if durum == "ptu":
		_kalk()
		return
	if durum != "sinav" or _uzeri < 0:
		return
	if _uzeri == 99:
		_teslim()
		return
	_isaretle(_uzeri / 4, _uzeri % 4)


func _teslim() -> void:
	durum = "sonuc"
	main.player.cam.position.x = 0.0
	_bak = 0.8
	_kagit.aktif = -1
	var d := 0
	for i in main.exam.size():
		var q: Dictionary = main.exam[i]
		var k: int = _kagit.isaret[i]
		if k >= 0 and str(q["options"][k]) == str(q["answer"]):
			d += 1
		_kagit.dogru.append((q["options"] as Array).find(q["answer"]))
	var pct := d * 25
	_kagit.not_yazi = str(pct)
	_kagit.teslim = false
	_kagit.uzeri = -1
	_tazele(_kagit)
	main.audio.cal("sayfa")
	var tok: int = main._exam_token
	if pct >= main.PASS_PCT:
		main._ach("gecer")
		if pct >= 100:
			main._ach("tam")
		if _kopya:
			main._ach("kopya")
		main.world.board_label.text = "AFERİN\n%d" % pct
	else:
		main.world.board_label.text = "KALDIN\n%d" % pct
	var gecti: bool = pct >= main.PASS_PCT
	var iyi := Color(0.62, 0.92, 0.6)
	var kotu := Color(1.0, 0.45, 0.36)
	var sat := ["Can kaybetmedin. Geri dönüyorsun.", iyi]
	if not gecti:
		if main.max_lives <= 0:
			sat = ["Kafan karıştı. Geri dönüyorsun.", kotu]
		elif main.son_can():
			sat = ["Son canın da gitti.", kotu]
		else:
			sat = ["1 can kaybettin.", kotu]
	_bilgi = {"baslik": "GEÇTİN" if gecti else "KALDIN", "satir": [["%d / 4 doğru" % d, Color(0.96, 0.94, 0.88)], sat], "renk": iyi if gecti else kotu, "yan": true}
	main.audio.cal("zil" if gecti else "duduk", -8.0)
	get_tree().create_timer(3.8, false).timeout.connect(func() -> void:
		if tok == main._exam_token and main.in_class:
			if pct < main.PASS_PCT:
				main.oy.akil = maxf(main.oy.akil - 30.0, 6.0)
			main._leave_class("Sınavı geçtin." if gecti else "Sınavdan kaldın.", gecti)
	)


func _yakalandi(sebep: String, basarim: String = "") -> void:
	durum = "bitti"
	if basarim != "":
		main._ach(basarim)
	main.player.cam.fov = main.player.base_fov
	main.player.cam.position.x = 0.0
	main.audio.cal("duduk")
	main._face_scare(main.Teacher.kind_of_lesson(ders), 1.2)
	main.direkt_yenil(sebep)


# ================================================================ PTU ve kaçış

func _ptu(delta: float) -> void:
	main.class_time -= delta
	main.world.clock_label.text = "%02d:%02d" % [int(main.class_time) / 60, int(main.class_time) % 60]
	hoca.rotation.y = lerp_angle(hoca.rotation.y, PI * 0.94 if main._ptu_look > 0.0 else (PI * 0.5 if main._ptu_warn > 0.0 else 0.0), delta * 6.0)
	main.hoca_anim(hoca, 0.0)
	if main.ptu_phone != null:
		main._ptu_tick(delta)
	if Input.is_action_just_pressed("interact") and _t > 0.5:
		_kalk()
	if main.class_time <= 0.0:
		durum = "bitti"
		main.oy.akil = maxf(main.oy.akil - 12.0, 20.0)
		main._leave_class("Ders bitti.")


func _kalk() -> void:
	if main._ptu_look > 0.0 or main._ptu_warn > 0.0:
		_yakalandi("Kaçmaya çalışırken yakalandın.")
		return
	durum = "kacis"
	_t = 0.0
	_kacis_t = 0.0
	main._ptu_stop()
	main.audio.cal("kapi_kapan", -8.0)
	var p = main.player
	p.frozen = false
	p.stamina = 100.0
	p.exhausted = false
	p.global_position = o + Vector3(0.75, 0.05, 1.9)
	p.head.position.y = 1.6
	main.world.set_kapi_isik(true)
	main._story_line("Tahir: Şimdi. Bahçeye!", 2.5)


func _kacis(delta: float) -> void:
	_kacis_t += delta
	var p: Vector3 = main.player.global_position - o
	var h: Vector3 = hoca.global_position - o
	# kapı oyuncu yaklaşınca açılır
	if p.distance_to(Vector3(4.6, 0, -5.2)) < 2.2 and _kapi.rotation.y > -0.1:
		create_tween().tween_property(_kapi, "rotation:y", -1.75, 0.35)
		main.audio.cal3d("kapi", o + Vector3(4.9, 1, -5.2), self, 2.0)
	main.stamina_bar.value = main.player.stamina
	if _kacis_t < 1.9:
		hoca.rotation.y = lerp_angle(hoca.rotation.y, atan2(-(p.x - h.x), -(p.z - h.z)), delta * 4.0)
		if _kacis_t > 1.2 and _kacis_t - delta <= 1.2:
			main.audio.cal("duduk")
			main._story_line("Hoca: NEREYE!", 2.0)
	else:
		var hd := Vector3(p.x, 0, p.z)
		if p.x > 5.0 and h.x < 5.6:
			hd = Vector3(4.3, 0, -5.2) if h.x < 4.0 or absf(h.z + 5.2) > 0.4 else Vector3(7.0, 0, -5.2)
		_yuru(hd, 5.35 + minf(_kacis_t * 0.012, 0.35), delta)
		main.korku = lerpf(main.korku, clampf(1.0 - h.distance_to(p) / 12.0, 0.0, 1.0), 0.1)
		main.oy._filtre.set_shader_parameter("korku", main.korku)
		main.player.shake = main.korku * 1.5
		main.audio.heart_rate = 1.0 + main.korku * 1.6
		if h.distance_to(p) < 1.15:
			_yakalandi("Bahçeye varamadan yakalandın.")
			return
	if p.z > main.world.KORIDOR_SON - 1.3 and p.x > 5.0:
		durum = "bahce"
		_t = 0.0
		main.audio.heart_rate = 0.0
		main.player.shake = 0.0
		main._ach("ptu_kacis")
		main._white_fade()
		main.audio.cal("zil", -4.0)
		main.oy.akil = minf(main.oy.akil + 40.0, 100.0)
		main.player.global_position = main.world.garden_spot
		main.player.rotation.y = 0.0
		hoca.global_position = o + Vector3(0, -50, 0)
		main._story_line("Tahir: Güneş... Gerçek mi bu? Olsun. Beş dakika teneffüs.", 5.0)


# ================================================================ üst yazılar

func ust_ciz(c: Control) -> void:
	var sz := c.size
	var f := Yazi.govde(600)
	var i := Yazi.govde(450)
	var krem := Color(0.96, 0.94, 0.88)
	var m := sz * 0.5
	if main.max_lives > 0 and durum in ["giris", "sinav", "ptu", "kacis", "sonuc"]:
		var can: int = int(main.lives.get(main.my_id, main.max_lives))
		for n in main.max_lives:
			Ikon.ciz(c, "kalp", Vector2(28 + n * 24, 30), 10.0, Color(0.92, 0.22, 0.2) if n < can else Color(1, 1, 1, 0.18))
	if _bilgi_a > 0.0 and not _bilgi.is_empty():
		_kart_ciz(c, sz)
	if durum in ["sinav", "ptu", "kacis"]:
		c.draw_circle(m, 2.2, Color(1, 1, 1, 0.75), true, -1.0, true)
	var alt := ""
	match durum:
		"sinav":
			if hepsi_dolu():
				alt = "Hepsi tamam. Kağıdı teslim et: %s" % ("TESLİM" if main.mobil else main.tus("jump"))
			else:
				alt = ("Şıkka dokun" if main.mobil else "Şıkka bak ve tıkla ya da 1-4 tuşuna bas") + "   ·   Solunda Kerem'in kağıdı var"
			var k := Vector2(110, 90)        # sol üst köşe: kağıdın üstüne binmesin
			var goz := Color(1.0, 0.3, 0.2) if _goruyor else Color(0.6, 0.9, 0.6, 0.6)
			c.draw_circle(k, 30, Color(0, 0, 0, 0.5), true, -1.0, true)
			Ikon.ciz(c, "goz", k, 17, goz)
			if supheli > 0.0:
				c.draw_arc(k, 26, -PI * 0.5, -PI * 0.5 + TAU * supheli, 48, Color(1, 0.25, 0.15), 5.0, true)
			c.draw_string(i, k + Vector2(-90, 50), Dil.t("Hoca sana bakıyor" if _goruyor else "Hoca bakmıyor"), HORIZONTAL_ALIGNMENT_CENTER, 180, 14, goz.lerp(krem, 0.4))
			c.draw_string(f, Vector2(sz.x - (260 if main.mobil else 170), 60), "%d:%02d" % [int(sure) / 60, int(sure) % 60], HORIZONTAL_ALIGNMENT_RIGHT, 130, 30, krem if sure > 20 else Color(1, 0.4, 0.3))
		"ptu":
			alt = "Telefon: %s / %s   ·   Hoca tahtaya dönükken kaç: %s" % (["SOL", "SAĞ", "KAÇ"] if main.mobil else [main.tus("move_left"), main.tus("move_right"), main.tus("interact")])
		"kacis":
			alt = "BAHÇEYE KOŞ!" + ("" if main.mobil else "   " + main.tus("sprint"))
			c.draw_rect(Rect2(m.x - 130, sz.y - 46, 260, 5), Color(1, 1, 1, 0.15))
			c.draw_rect(Rect2(m.x - 130, sz.y - 46, 2.6 * main.player.stamina, 5), Color(1.0, 0.86, 0.45))
		"giris":
			if _t > 0.35:
				alt = "Başlamak için dokun" if main.mobil else "Başlamak için tıkla"
	if alt != "":
		var aw := f.get_string_size(Dil.t(alt), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_rect(Rect2((sz.x - aw) * 0.5 - 16, sz.y - 86, aw + 32, 36), Color(0, 0, 0, 0.62))
		c.draw_string(f, Vector2(0, sz.y - 62), Dil.t(alt), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 18, krem)


func _kart_ciz(c: Control, sz: Vector2) -> void:
	var b := Yazi.baslik(6)
	var f := Yazi.govde(560)
	var l: Array = _bilgi["satir"]
	var w := 380.0 if durum == "giris" else 290.0
	for x in l:
		w = maxf(w, f.get_string_size(Dil.t(x[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 90.0)
	var h := 104.0 + l.size() * 34.0
	var r := Rect2((sz.x - w) * 0.5, sz.y * 0.3, w, h)
	if _bilgi.has("yan"):
		r.position = Vector2(28, sz.y * 0.36)      # sonuç kartı kağıdı kapatmasın
	var a := _bilgi_a
	c.draw_rect(r, Color(0.03, 0.03, 0.03, 0.86 * a))
	c.draw_rect(Rect2(r.position, Vector2(w, 4)), Color(_bilgi["renk"], a))
	c.draw_string(b, r.position + Vector2(0, 62), Dil.t(_bilgi["baslik"]), HORIZONTAL_ALIGNMENT_CENTER, w, 46, Color(_bilgi["renk"], a))
	for i in l.size():
		c.draw_string(f, r.position + Vector2(0, 102 + i * 34), Dil.t(l[i][0]), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(l[i][1], a))
