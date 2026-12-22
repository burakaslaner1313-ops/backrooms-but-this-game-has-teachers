extends RefCounted
## Etkileşimli eşyaları kurar ve katmana yerleştirir. Aynı tohum -> her oyuncuda aynı yerleşim.

const Etk := preload("res://scripts/etkilesim.gd")
const Story := preload("res://scripts/story.gd")
const Yazi := preload("res://scripts/yazi.gd")


static func _isikli(c: Color, guc: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = guc
	return m


static func _kati(e: Node3D, boyut: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = boyut
	c.shape = s
	c.position = pos
	b.add_child(c)
	e.add_child(b)


static func _yazi(e: Node3D, t: String, pos: Vector3, boy: int, renk: Color, font: Font = null, rot: Vector3 = Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = font if font != null else Yazi.govde(700)
	l.font_size = boy
	l.pixel_size = 0.0025
	l.outline_size = 0
	l.modulate = renk
	l.shaded = true
	l.double_sided = false
	l.position = pos
	l.rotation = rot
	e.add_child(l)
	return l


static func _isik(e: Node3D, renk: Color, guc: float, menzil: float, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 24.0
	e.add_child(l)
	return l


## w: dünya; c: hücre. duvar=true ise bir duvara yaslanır (+Z odaya bakar).
static func ekle(w, tur: String, c: Vector2i, duvar: bool = true, yan: Vector2i = Vector2i.ZERO) -> Node3D:
	var e = Etk.new()
	e.tur = tur
	e.no = w.etk.size()
	e.hucre = c
	var side: Vector2i = yan if yan != Vector2i.ZERO else (w._wall_side(c) if duvar else Vector2i.ZERO)
	var p: Vector3 = w.cell_center(c)
	if side != Vector2i.ZERO:
		var ic := Vector3(-side.x, 0, -side.y)
		e.position = p + Vector3(side.x, 0, side.y) * (w.CELL * 0.5 - w.WALL_T * 0.5)
		e.rotation.y = atan2(ic.x, ic.z)
	else:
		e.position = p + Vector3(w.rng.randf_range(-1.0, 1.0), 0, w.rng.randf_range(-1.0, 1.0))
		e.rotation.y = w.rng.randf() * TAU
	w.add_child(e)
	w.etk.append(e)
	w.dolu[c] = true
	_kur(w, e)
	return e


static func _kur(w, e) -> void:
	var gri: StandardMaterial3D = w._dmat("e_metal", Color(0.36, 0.4, 0.38), 0.42)
	gri.metallic = 0.55
	var koyu: StandardMaterial3D = w._dmat("e_koyu", Color(0.07, 0.07, 0.075), 0.5)
	var ahsap: StandardMaterial3D = w._ahsap(Color(0.42, 0.3, 0.19)) if e.tur == "cekmece" else null
	match e.tur:
		"cekmece":
			# üç çekmeceli şifonyer / dosya dolabı
			var g: Material = ahsap if w.theme_id in [1, 5, 10] else gri
			w._dbox(e, Vector3(0.74, 0.96, 0.03), Vector3(0, 0.5, 0.02), g)
			for sx in [-1.0, 1.0]:
				w._dbox(e, Vector3(0.03, 0.96, 0.46), Vector3(sx * 0.37, 0.5, 0.24), g)
			w._dbox(e, Vector3(0.8, 0.035, 0.52), Vector3(0, 0.99, 0.25), g)
			w._dbox(e, Vector3(0.72, 0.05, 0.42), Vector3(0, 0.05, 0.23), koyu)
			for i in 3:
				var ck := Node3D.new()
				ck.position = Vector3(0, 0.22 + i * 0.3, 0.24)
				e.add_child(ck)
				w._dbox(ck, Vector3(0.7, 0.27, 0.025), Vector3(0, 0, 0.225), g)
				w._dbox(ck, Vector3(0.64, 0.02, 0.4), Vector3(0, -0.11, 0), koyu)
				for sx in [-1.0, 1.0]:
					w._dbox(ck, Vector3(0.015, 0.18, 0.4), Vector3(sx * 0.32, -0.03, 0), g)
				w._dcyl(ck, 0.012, 0.16, Vector3(0, 0.02, 0.255), koyu, Vector3(0, 0, PI * 0.5))
				if i == 1:
					e._parca = ck
			_kati(e, Vector3(0.8, 1.0, 0.5), Vector3(0, 0.5, 0.25))
			e.odak_h = 0.6
		"koli":
			var k: StandardMaterial3D = w._dmat("koli", Color(0.6, 0.44, 0.27), 0.92)
			w._dbox(e, Vector3(0.6, 0.42, 0.02), Vector3(0, 0.21, 0.13), k)
			w._dbox(e, Vector3(0.6, 0.42, 0.02), Vector3(0, 0.21, 0.57), k)
			for sx in [-1.0, 1.0]:
				w._dbox(e, Vector3(0.02, 0.42, 0.44), Vector3(sx * 0.29, 0.21, 0.35), k)
			w._dbox(e, Vector3(0.56, 0.02, 0.42), Vector3(0, 0.02, 0.35), koyu)
			w._dbox(e, Vector3(0.07, 0.1, 0.004), Vector3(0, 0.36, 0.583), w._dmat("bant", Color(0.75, 0.68, 0.5), 0.3))
			e._parca = Node3D.new()
			e._parca.position = Vector3(0, 0.425, 0.35)
			e.add_child(e._parca)
			for i in 4:
				var men := Node3D.new()
				var s := 1.0 if i % 2 == 0 else -1.0
				men.position = Vector3(0, 0, s * 0.225) if i < 2 else Vector3(s * 0.295, 0.004, 0)
				men.set_meta("ac", s * 2.1 if i < 2 else -s * 2.1)
				e._parca.add_child(men)
				w._dbox(men, Vector3(0.59, 0.008, 0.215) if i < 2 else Vector3(0.28, 0.008, 0.43), Vector3(0, 0, -s * 0.107) if i < 2 else Vector3(-s * 0.14, 0, 0), k)
			_kati(e, Vector3(0.6, 0.44, 0.46), Vector3(0, 0.22, 0.35))
			e.odak_h = 0.42
		"dolap":
			# insan boyu okul dolabı: içine saklanılır
			var m: StandardMaterial3D = w._dmat("dolap%d" % (w.theme_id % 3), [Color(0.2, 0.32, 0.4), Color(0.36, 0.17, 0.14), Color(0.3, 0.35, 0.27)][w.theme_id % 3], 0.4)
			m.metallic = 0.5
			w._dbox(e, Vector3(0.9, 2.0, 0.03), Vector3(0, 1.0, 0.02), m)
			for sx in [-1.0, 1.0]:
				w._dbox(e, Vector3(0.03, 2.0, 0.6), Vector3(sx * 0.45, 1.0, 0.31), m)
			w._dbox(e, Vector3(0.93, 0.03, 0.62), Vector3(0, 2.0, 0.31), m)
			w._dbox(e, Vector3(0.9, 0.08, 0.58), Vector3(0, 0.04, 0.31), koyu)
			e._parca = Node3D.new()
			e._parca.position = Vector3(-0.44, 0, 0.61)
			e.add_child(e._parca)
			w._dbox(e._parca, Vector3(0.88, 1.5, 0.025), Vector3(0.44, 0.83, 0), m)
			w._dbox(e._parca, Vector3(0.88, 0.1, 0.025), Vector3(0.44, 1.93, 0), m)
			for sx in [0.06, 0.82]:
				w._dbox(e._parca, Vector3(0.12, 0.32, 0.025), Vector3(sx, 1.73, 0), m)
			for i in 6:
				w._dbox(e._parca, Vector3(0.66, 0.018, 0.03), Vector3(0.44, 1.6 + i * 0.052, 0), m, Vector3(0.6, 0, 0))
			w._dbox(e._parca, Vector3(0.03, 0.14, 0.04), Vector3(0.8, 1.05, 0.03), koyu)
			_yazi(e, "%d" % (100 + e.no * 7), Vector3(0, 1.42, 0.626), 40, Color(0.9, 0.88, 0.8))
			_kati(e, Vector3(0.93, 2.0, 0.62), Vector3(0, 1.0, 0.31))
			e.odak_h = 1.25
			e.odak_z = 0.62
		"vana":
			var boru: StandardMaterial3D = w._dmat("boru", Color(0.33, 0.26, 0.2), 0.45)
			boru.metallic = 0.6
			var kir: StandardMaterial3D = w._dmat("vana", Color(0.62, 0.05, 0.04), 0.35)
			w._dcyl(e, 0.09, w.wall_h, Vector3(-0.28, w.wall_h * 0.5, 0.14), boru)
			w._dcyl(e, 0.09, 1.7, Vector3(0, 1.2, 0.14), boru, Vector3(0, 0, PI * 0.5))
			for px in [-0.5, 0.45]:
				w._dcyl(e, 0.125, 0.05, Vector3(px, 1.2, 0.14), boru, Vector3(0, 0, PI * 0.5))
			w._dcyl(e, 0.035, 0.26, Vector3(0, 1.2, 0.27), koyu, Vector3(PI * 0.5, 0, 0))
			e._parca = Node3D.new()
			e._parca.position = Vector3(0, 1.2, 0.4)
			e.add_child(e._parca)
			var halka := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.15
			tm.outer_radius = 0.19
			halka.mesh = tm
			halka.material_override = kir
			halka.rotation.x = PI * 0.5
			e._parca.add_child(halka)
			for i in 3:
				w._dbox(e._parca, Vector3(0.33, 0.026, 0.02), Vector3.ZERO, kir, Vector3(0, 0, i * PI / 3.0))
			var bu := CPUParticles3D.new()
			bu.amount = 26
			bu.lifetime = 1.3
			bu.position = Vector3(0.45, 1.24, 0.2)
			bu.direction = Vector3(0.3, 0.5, 1)
			bu.spread = 16.0
			bu.initial_velocity_min = 1.0
			bu.initial_velocity_max = 1.9
			bu.gravity = Vector3(0, 0.7, 0)
			bu.scale_amount_min = 0.35
			bu.scale_amount_max = 0.9
			bu.mesh = load("res://scripts/fx.gd").duman_mesh(Color(0.85, 0.85, 0.85, 0.16))
			e.add_child(bu)
			e._isik = _isik(e, Color(1.0, 0.2, 0.1), 0.9, 3.2, Vector3(0, 1.7, 0.6))
			e.tut = 2.8
			e.odak_h = 1.2
			e.odak_z = 0.4
		"mum":
			# yerde duran sönük gaz feneri
			var cam_m := _isikli(Color(1.0, 0.62, 0.25), 0.05)
			w._dcyl(e, 0.11, 0.05, Vector3(0, 0.03, 0.5), koyu)
			w._dcyl(e, 0.075, 0.2, Vector3(0, 0.16, 0.5), cam_m)
			w._dcyl(e, 0.09, 0.05, Vector3(0, 0.285, 0.5), koyu)
			w._dbox(e, Vector3(0.2, 0.012, 0.012), Vector3(0, 0.42, 0.5), koyu)
			for sx in [-0.1, 0.1]:
				w._dbox(e, Vector3(0.012, 0.36, 0.012), Vector3(sx, 0.24, 0.5), koyu)
			e._mat = cam_m
			e._isik = _isik(e, Color(1.0, 0.6, 0.25), 2.6, 9.0, Vector3(0, 0.6, 0.6))
			e._isik.visible = false
			# uzaktan seçilsin diye minik kor
			var kor := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.012
			sm.height = 0.024
			kor.mesh = sm
			kor.material_override = _isikli(Color(1.0, 0.4, 0.1), 6.0)
			kor.position = Vector3(0, 0.33, 0.5)
			e.add_child(kor)
			e.tut = 1.6
			e.odak_h = 0.25
			e.odak_z = 0.5
		"kod_not":
			var sari: StandardMaterial3D = w._dmat("postit", Color(0.95, 0.62, 0.05), 0.95)
			w._dbox(e, Vector3(0.26, 0.26, 0.004), Vector3(0, 1.5, 0.012), sari, Vector3(0, 0, 0.06))
			_yazi(e, str(e.veri.get("rakam", "?")), Vector3(0, 1.48, 0.017), 120, Color(0.12, 0.1, 0.35), Yazi.el())
			_isik(e, Color(1.0, 0.85, 0.4), 0.35, 1.8, Vector3(0, 1.6, 0.5))
			e.odak_h = 1.5
			e.odak_z = 0.02
		"tus":
			w._dbox(e, Vector3(0.24, 0.36, 0.06), Vector3(0, 1.3, 0.03), koyu)
			w._dbox(e, Vector3(0.18, 0.06, 0.01), Vector3(0, 1.42, 0.063), _isikli(Color(0.15, 0.9, 0.35), 0.8))
			for i in 12:
				w._dbox(e, Vector3(0.045, 0.045, 0.012), Vector3((i % 3 - 1) * 0.058, 1.34 - (i / 3) * 0.056, 0.063), w._dmat("tus_t", Color(0.55, 0.55, 0.52), 0.5))
			_isik(e, Color(0.2, 1.0, 0.4), 0.5, 2.0, Vector3(0, 1.4, 0.4))
			e.odak_h = 1.3
			e.odak_z = 0.06
		"kaset":
			var km: StandardMaterial3D = w._dmat("kaset", Color(0.12, 0.11, 0.12), 0.35)
			w._dbox(e, Vector3(0.5, 0.42, 0.34), Vector3(0, 0.21, 0.3), w._ahsap(Color(0.4, 0.3, 0.2)))
			w._dbox(e, Vector3(0.36, 0.12, 0.22), Vector3(0, 0.48, 0.3), km)
			w._dbox(e, Vector3(0.11, 0.07, 0.012), Vector3(-0.08, 0.49, 0.415), w._dmat("etiket", Color(0.92, 0.9, 0.82), 0.8))
			w._dcyl(e, 0.035, 0.02, Vector3(0.1, 0.49, 0.415), gri, Vector3(PI * 0.5, 0, 0))
			w._dbox(e, Vector3(0.015, 0.015, 0.01), Vector3(0.16, 0.53, 0.415), _isikli(Color(1, 0.1, 0.05), 5.0))
			_isik(e, Color(1.0, 0.3, 0.2), 0.6, 2.4, Vector3(0, 0.8, 0.6))
			e.odak_h = 0.5
			e.odak_z = 0.4
		"belge":
			w._dbox(e, Vector3(0.21, 0.004, 0.297), Vector3(0, 0.006, 0.6), w._dmat("kagit_b", Color(0.93, 0.91, 0.84), 0.9), Vector3(0, w.rng.randf() * 3.0, 0))
			w._dbox(e, Vector3(0.21, 0.004, 0.297), Vector3(0.05, 0.011, 0.62), w._dmat("kagit_b", Color(0.93, 0.91, 0.84), 0.9), Vector3(0, w.rng.randf() * 3.0, 0))
			_isik(e, Color(0.9, 0.9, 1.0), 0.25, 1.5, Vector3(0, 0.5, 0.6))
			e.odak_h = 0.02
			e.odak_z = 0.6
		"telefon":
			var bk: StandardMaterial3D = w._dmat("bakalit", Color(0.05, 0.05, 0.055), 0.2)
			w._dbox(e, Vector3(0.24, 0.34, 0.1), Vector3(0, 1.4, 0.05), bk)
			w._dcyl(e, 0.075, 0.02, Vector3(0, 1.35, 0.105), w._dmat("kadran", Color(0.75, 0.74, 0.7), 0.3), Vector3(PI * 0.5, 0, 0))
			e._parca = Node3D.new()
			e._parca.position = Vector3(0, 1.52, 0.13)
			e.add_child(e._parca)
			w._dbox(e._parca, Vector3(0.26, 0.04, 0.045), Vector3.ZERO, bk)
			for sx in [-0.11, 0.11]:
				w._dbox(e._parca, Vector3(0.065, 0.065, 0.06), Vector3(sx, -0.03, 0), bk)
			w._dcyl(e, 0.006, 0.6, Vector3(0.09, 1.0, 0.07), bk)
			e.odak_h = 1.45
			e.odak_z = 0.12
		"otomat":
			var om: StandardMaterial3D = w._dmat("otomat", Color(0.45, 0.06, 0.06), 0.35)
			w._dbox(e, Vector3(0.95, 1.9, 0.75), Vector3(0, 0.95, 0.39), om)
			w._dbox(e, Vector3(0.6, 1.2, 0.01), Vector3(-0.12, 1.15, 0.77), _isikli(Color(0.75, 0.86, 0.9), 0.9))
			for i in 4:
				for j in 5:
					w._dcyl(e, 0.03, 0.13, Vector3(-0.35 + j * 0.115, 0.72 + i * 0.27, 0.765), w._dmat("ot%d" % ((i + j) % 3), [Color(0.9, 0.86, 0.7), Color(0.2, 0.35, 0.6), Color(0.6, 0.3, 0.1)][(i + j) % 3], 0.4))
			w._dbox(e, Vector3(0.6, 0.18, 0.02), Vector3(-0.12, 0.32, 0.775), koyu)
			w._dbox(e, Vector3(0.14, 0.3, 0.02), Vector3(0.34, 1.2, 0.775), koyu)
			_yazi(e, "BADEM SUYU", Vector3(0, 1.83, 0.78), 60, Color(1, 0.95, 0.8), Yazi.baslik())
			e._isik = _isik(e, Color(0.75, 0.88, 1.0), 1.2, 5.0, Vector3(0, 1.3, 1.2))
			_kati(e, Vector3(0.95, 1.9, 0.75), Vector3(0, 0.95, 0.39))
			e.odak_h = 1.1
			e.odak_z = 0.78
		"radyo":
			var ra: StandardMaterial3D = w._ahsap(Color(0.45, 0.28, 0.15))
			w._dbox(e, Vector3(0.7, 0.6, 0.42), Vector3(0, 0.3, 0.25), ra)
			w._dbox(e, Vector3(0.44, 0.26, 0.18), Vector3(0, 0.74, 0.25), ra)
			w._dbox(e, Vector3(0.2, 0.18, 0.01), Vector3(-0.09, 0.74, 0.342), w._dmat("hoparlor", Color(0.5, 0.42, 0.28), 0.95))
			w._dbox(e, Vector3(0.13, 0.07, 0.01), Vector3(0.12, 0.78, 0.342), _isikli(Color(1.0, 0.75, 0.35), 2.0))
			_kati(e, Vector3(0.7, 0.9, 0.42), Vector3(0, 0.45, 0.25))
			e.odak_h = 0.74
			e.tut = 1.5
		"sise":
			var cm := StandardMaterial3D.new()
			cm.albedo_color = Color(0.25, 0.4, 0.25, 0.55)
			cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cm.roughness = 0.05
			cm.metallic_specular = 0.9
			w._dcyl(e, 0.036, 0.17, Vector3(0, 0.085, 0.45), cm)
			w._dcyl(e, 0.014, 0.08, Vector3(0, 0.21, 0.45), cm)
			e.odak_h = 0.12
			e.odak_z = 0.45


# ================================================================ yerleştirme

static func _uygun(w, dist: Dictionary, en_az: int, duvarli: bool, kullan: Dictionary) -> Vector2i:
	for i in 400:
		var c: Vector2i = w.random_cell()
		if w.dolu.has(c) or kullan.has(c) or c == w.start_cell or not dist.has(c) or int(dist[c]) < en_az:
			continue
		if c == w.world_to_cell(w.exit_pos):
			continue
		if duvarli and w._wall_side(c) == Vector2i.ZERO:
			continue
		var yakin := false
		if i < 200:
			for k in kullan:
				if absi(k.x - c.x) + absi(k.y - c.y) < 3:
					yakin = true
		if not yakin:
			return c
	return Vector2i(-1, -1)


static func yerlestir(w, bilgi: Dictionary, gorevli: bool) -> void:
	var dist: Dictionary = w.bfs_dist(w.start_cell)
	var alan: int = w.grid * w.genislik()
	var g: String = str(bilgi["gorev"]) if gorevli else ""
	var n := int(bilgi["n"])
	var secilen := {}
	w.gorev = g
	# --- güvenli oda
	if w.guvenli.x >= 0:
		_guvenli_oda(w)
	# --- görev nesneleri
	if g in ["vana", "mum", "kaset"]:
		for i in n:
			var c := _uygun(w, dist, 4, g != "mum", secilen)
			if c.x >= 0:
				secilen[c] = true
				var e = ekle(w, g, c)
				e.veri["i"] = i
	elif g == "kod":
		w.kod = ""
		for i in n:
			w.kod += str(w.rng.randi_range(0, 9))
		for i in n:
			var c := _uygun(w, dist, 3, true, secilen)
			if c.x < 0:
				continue
			secilen[c] = true
			var e = Etk.new()
			e.veri = {"rakam": ["①", "②", "③", "④"][i] + " " + w.kod[i], "i": i}
			e.tur = "kod_not"
			e.no = w.etk.size()
			e.hucre = c
			var side: Vector2i = w._wall_side(c)
			e.position = w.cell_center(c) + Vector3(side.x, 0, side.y) * (w.CELL * 0.5 - w.WALL_T * 0.5)
			e.rotation.y = atan2(-side.x, -side.y)
			w.add_child(e)
			w.etk.append(e)
			w.dolu[c] = true
			_kur(w, e)
		var t = Etk.new()
		t.tur = "tus"
		t.no = w.etk.size()
		t.hucre = w.world_to_cell(w.exit_pos)
		w.exit_door.add_child(t)
		t.position = Vector3(0.95, 0, 0)
		w.etk.append(t)
		_kur(w, t)
	elif g == "sigorta":
		var k = Etk.new()
		k.tur = "sigorta_kutusu"
		k.tut = 2.2
		k.no = w.etk.size()
		k.hucre = w.world_to_cell(w.fuse_box_pos)
		w.fuse_box.add_child(k)
		k.odak_h = 1.4
		k.odak_z = 0.35
		w.etk.append(k)
	# --- kaplar: çekmece ve koliler; içlerine görev eşyası ve ganimet dağıtılır
	var kap: Array = []
	var kapsay := clampi(alan / 13, 8, 34)
	for i in kapsay:
		var c := _uygun(w, dist, 1, true, {})
		if c.x >= 0:
			kap.append(ekle(w, "cekmece" if w.rng.randf() < 0.6 else "koli", c))
	var sira: Array = range(kap.size())
	for i in range(sira.size() - 1, 0, -1):
		var j: int = w.rng.randi_range(0, i)
		var tmp = sira[i]
		sira[i] = sira[j]
		sira[j] = tmp
	var konacak: Array = []
	if g in ["anahtar", "dosya"]:
		for i in n:
			konacak.append(g + ":%d" % i)
	# öğretmen dosyaları (iyi son için)
	var od: Array = {4: [0, 1, 2], 7: [3, 4], 8: [2]}.get(w.theme_id, [])
	for k in od:
		konacak.append("odosya:%d" % k)
	konacak.append("belge:%d" % ((w.theme_id - 1) % Story.BELGELER.size()))
	if w.theme_id <= 3:
		konacak.append("belge:%d" % (w.theme_id + 8))
	# görev eşyası başlangıçtan uzak kaplara
	var bos: Array = []
	for i in sira:
		bos.append(kap[i])
	for x in konacak:
		var en = null
		for e in bos:
			if int(dist.get(e.hucre, 0)) >= 4 or not str(x).begins_with(g):
				en = e
				break
		if en == null and not bos.is_empty():
			en = bos[0]
		if en != null:
			en.icerik = str(x)
			bos.erase(en)
	for e in bos:
		var z: float = w.rng.randf()
		e.icerik = "su" if z < 0.22 else ("pil" if z < 0.42 else ("hap" if z < 0.56 else ("sise" if z < 0.7 else "")))
	# --- saklanma dolapları, boş şişeler, telefon, otomat, yerdeki belge
	for i in clampi(alan / 45, 3, 9):
		var c := _uygun(w, dist, 1, true, {})
		if c.x >= 0:
			ekle(w, "dolap", c)
	for i in clampi(alan / 40, 3, 9):
		var c := _uygun(w, dist, 1, false, {})
		if c.x >= 0:
			ekle(w, "sise", c)
	for tur in ["telefon", "otomat", "belge"]:
		var c := _uygun(w, dist, 3, true, {})
		if c.x >= 0 and (tur != "otomat" or w.theme_id in [1, 2, 4, 7, 8]):
			var e = ekle(w, tur, c)
			e.veri["i"] = w.rng.randi_range(0, Story.TELEFON.size() - 1)
			if tur == "belge":
				e.icerik = "belge:%d" % ((w.theme_id + 3) % Story.BELGELER.size())
	w.set_exit_unlocked(g == "")


static func _guvenli_oda(w) -> void:
	var c: Vector2i = w.guvenli
	var p: Vector3 = w.cell_center(c)
	w.hides.append([p, 1.95, 1.95])
	var yanlar: Array[Vector2i] = []
	for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not w.can_move(c, c + s):
			yanlar.append(s)
	var acik := Vector2i.ZERO
	for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if w.can_move(c, c + s):
			acik = s
	var karsi := -acik
	var e = ekle(w, "radyo", c, true, karsi if yanlar.has(karsi) else yanlar[0])
	e.veri["guvenli"] = true
	var oda := Node3D.new()
	oda.position = p
	oda.rotation.y = atan2(float(acik.x), float(acik.y))   # +Z = kapı
	w.add_child(oda)
	# halı, koltuk, lamba, bitki, battaniyeli duvar
	var hali: StandardMaterial3D = w._mat(Color(0.55, 0.2, 0.15), 0.95)
	w._dbox(oda, Vector3(2.4, 0.015, 1.8), Vector3(0, 0.008, 0), hali)
	w._dbox(oda, Vector3(2.1, 0.016, 1.5), Vector3(0, 0.009, 0), w._mat(Color(0.75, 0.6, 0.4), 0.95))
	var ku: StandardMaterial3D = w._mat(Color(0.25, 0.34, 0.3), 0.95)
	for a in [[Vector3(0.8, 0.22, 1.7), Vector3(-1.4, 0.3, 0)], [Vector3(0.22, 0.65, 1.7), Vector3(-1.75, 0.6, 0)], [Vector3(0.8, 0.4, 0.2), Vector3(-1.4, 0.42, -0.85)], [Vector3(0.8, 0.4, 0.2), Vector3(-1.4, 0.42, 0.85)]]:
		w._dbox(oda, a[0], a[1], ku)
	w._dbox(oda, Vector3(0.42, 0.42, 0.14), Vector3(-1.52, 0.58, -0.45), w._mat(Color(0.8, 0.55, 0.2), 0.95), Vector3(0.3, 1.2, 0))
	w._dcyl(oda, 0.14, 0.03, Vector3(1.5, 0.02, -1.4), w._mat(Color(0.1, 0.1, 0.1)))
	w._dcyl(oda, 0.015, 1.5, Vector3(1.5, 0.76, -1.4), w._mat(Color(0.1, 0.1, 0.1)))
	var ab := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.13
	cy.bottom_radius = 0.22
	cy.height = 0.26
	cy.cap_top = false
	cy.cap_bottom = false
	ab.mesh = cy
	var am := _isikli(Color(1.0, 0.75, 0.42), 1.6)
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	ab.material_override = am
	ab.position = Vector3(1.5, 1.6, -1.4)
	oda.add_child(ab)
	var l := _isik(oda, Color(1.0, 0.72, 0.42), 3.2, 7.0, Vector3(1.3, 1.6, -1.1))
	w.ek_golge.append(l)          # gölgesi yalnızca oyuncu yakındayken açılır
	# kapı üstü tabela + ışık
	var t := _yazi(oda, "GÜVENLİ ODA", Vector3(0, w.wall_h - 0.42, w.CELL * 0.5 + 0.14), 110, Color(1.0, 0.8, 0.45), Yazi.baslik(2))
	t.shaded = false
	w._dbox(oda, Vector3(w.CELL, 0.7, 0.1), Vector3(0, w.wall_h - 0.35, w.CELL * 0.5 + 0.06), w.wall_mat)
	for sx in [-1.0, 1.0]:
		w._dbox(oda, Vector3(1.25, w.wall_h, 0.1), Vector3(sx * 1.37, w.wall_h * 0.5, w.CELL * 0.5 + 0.06), w.wall_mat)
		_kati(oda, Vector3(1.25, w.wall_h, 0.12), Vector3(sx * 1.37, w.wall_h * 0.5, w.CELL * 0.5 + 0.06))
	for i in 7:
		_yazi(oda, ["Elif burada uyudu.", "Ahmet, 11-B", "Radyo hep aynı şarkıyı çalıyor.", "Yazan unutmaz.", "Burada dört kişiydik.", "Kapıyı açma. Yok zaten.", "Annemin sesi: do mi sol."][i],
			Vector3(-1.0 + (i % 3) * 0.95, 1.25 + (i / 3) * 0.32, -w.CELL * 0.5 + w.WALL_T * 0.5 + 0.02), 44, Color(0.2, 0.14, 0.1, 0.9), Yazi.el())
