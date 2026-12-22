extends RefCounted
## Katmanlara özel büyük eşyalar (blender/esyalar.py) ve yerleşimleri.

const FX := preload("res://scripts/fx.gd")
const Yazi := preload("res://scripts/yazi.gd")
const Canli := preload("res://scripts/canli.gd")

## ad -> [ağırlık, genişlik, derinlik, çarpışma yüksekliği (0: yok), yer]
## yer: "duvar" sırtı duvara, "yan" uzun kenarı duvara, "asili" duvarda (yerde durmaz), "son" çıkmaz sokağın dibine
const LISTE := {
	1: {"sandalye_yigini": [3, .5, .6, 1.1, "duvar"], "televizyon": [2, .8, .7, 1.1, "duvar"], "kuru_bitki": [3, 1.0, .6, .6, "duvar"]},
	2: {"raf": [6, 2.7, .85, 2.6, "duvar"], "variller": [3, 1.6, 1.2, .9, "duvar"], "palet": [3, 1.2, 1.1, 1.1, "duvar"]},
	3: {"kazan": [2, 1.6, 1.3, 2.2, "duvar"], "boru_duvar": [6, 3.9, .35, 0, "asili"], "variller": [1, 1.6, 1.2, .9, "duvar"]},
	4: {"calisma_masasi": [7, 1.7, 1.3, .8, "duvar"], "fotokopi": [2, .9, .7, 1.1, "duvar"], "bolme": [3, 1.7, 1.2, 1.5, "duvar"], "kuru_bitki": [1, 1.0, .6, .6, "duvar"]},
	5: {"tablo0": [2, .8, .1, 0, "asili"], "tablo1": [2, .8, .1, 0, "asili"], "tablo2": [2, .8, .1, 0, "asili"], "aplik": [4, .3, .2, 0, "asili"], "ayakli_saat": [1, .7, .55, 2.0, "duvar"], "konsol": [2, 1.2, .4, .8, "duvar"]},
	6: {"havuz_merdiveni": [2, .8, .5, .9, "duvar"], "sezlong": [3, 2.0, .8, .4, "duvar"], "simit": [2, 1.0, 1.0, 0, "duvar"], "soyunma_dolabi": [3, 1.9, .55, 1.9, "duvar"]},
	7: {"koniler": [4, 1.0, .7, 0, "duvar"], "lastikler": [3, .8, .8, .7, "duvar"], "variller": [2, 1.6, 1.2, .9, "duvar"], "servis": [0, 2.4, 2.2, 2.4, "son"]},
	8: {"hastane_yatagi": [4, 2.1, 1.0, .7, "yan"], "ortulu_yatak": [2, 2.1, 1.0, .7, "yan"], "serum": [2, .6, .6, 0, "duvar"], "tekerlekli": [2, .8, .95, .5, "duvar"], "perde": [2, 2.1, 1.2, 0, "duvar"]},
	9: {"et_kok": [6, 1.8, .35, 0, "asili"], "kafes": [1, 1.1, 1.0, 2.0, "duvar"]},
}
const OZEL := {7: ["servis", 3]}          # çıkmaz sokakların dibine, en çok bu kadar

static var _ag := {}


static func _malzeme(w, m: Material) -> Material:
	var b := m as StandardMaterial3D
	if b == null:
		return m
	var ad := str(b.resource_name)
	if ad.begins_with("i_"):
		return b
	var y: StandardMaterial3D = w._ahsap(b.albedo_color, b.roughness) if ad.begins_with("a_") else w._mat(b.albedo_color * 1.18, b.roughness)
	if ad.begins_with("a_"):
		y.albedo_color = b.albedo_color * 1.7
	y.metallic = b.metallic
	if ad.begins_with("c_"):
		y.normal_scale = 0.12
		y.metallic_specular = 0.8
	elif ad.begins_with("p_"):
		y.normal_scale = 0.15
	y.resource_name = ad
	return y


static func ag(w, ad: String) -> Mesh:
	if _ag.is_empty():
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_buffer(FileAccess.get_file_as_bytes("res://modeller/esyalar.bin"), "", st) == OK:
			var s := doc.generate_scene(st)
			var mal := {}
			for n in s.find_children("*", "MeshInstance3D", true, false):
				var me: Mesh = (n as MeshInstance3D).mesh
				for i in me.get_surface_count():
					var m := me.surface_get_material(i)
					if m != null:
						if not mal.has(m.resource_name):
							mal[m.resource_name] = _malzeme(w, m)
						me.surface_set_material(i, mal[m.resource_name])
				_ag[str(n.name)] = me
			s.free()
	return _ag.get(ad)


static func _uygun(w, c: Vector2i) -> bool:
	return not w.dolu.has(c) and c != w.start_cell and c != w.guvenli and not w.gecersiz.has(c) and not w._mer_xz.has(Vector2i(c.x % w.grid, c.y)) and c != w.world_to_cell(w.exit_pos)


static func _bos(w, p: Vector3, r: float) -> bool:
	for n in w.bottles + w.batteries + w.fuses + [w.story_node]:
		if n != null and Vector2(n.position.x - p.x, n.position.z - p.z).length() < r and absf(n.position.y - p.y) < 2.0:
			return false
	return not w.in_hide(p)


static func koy(w, ad: String, c: Vector2i, yan: Vector2i, b: Array, kay: float) -> Node3D:
	var ic := Vector3(-yan.x, 0, -yan.y)
	var boyunca := Vector3(ic.z, 0, -ic.x)
	var dip: Vector3 = w.cell_center(c) + Vector3(yan.x, 0, yan.y) * (w.CELL * 0.5 - w.WALL_T * 0.5) + boyunca * kay
	if b[4] != "asili" and not _bos(w, dip + ic * float(b[2]) * 0.5, maxf(b[1], b[2]) * 0.5 + 0.35):
		return null
	var n := Node3D.new()
	n.position = dip
	n.rotation.y = atan2(ic.x, ic.z)
	w.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = ag(w, ad)
	mi.name = ad
	if b[4] == "yan":
		mi.rotation.y = PI * 0.5
		mi.position = Vector3(-1.05, 0, 0.56)
	n.add_child(mi)
	mi.visibility_range_end = 18.0 if w.kalite == 0 and b[4] != "son" else 0.0
	if float(b[3]) > 0.0:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(b[1], b[3], b[2])
		cs.shape = sh
		cs.position = Vector3(0, b[3] * 0.5, b[2] * 0.5)
		body.add_child(cs)
		n.add_child(body)
	w.dolu[c] = true
	if ad in ["servis", "televizyon", "ayakli_saat", "ortulu_yatak", "kazan", "aplik", "calisma_masasi"]:
		var k = Canli.new()
		k.tur = ad
		k.mi = mi
		k.dunya = w
		n.add_child(k)
	return n


static func yerlestir(w) -> void:
	var t: int = w.theme_id
	if not LISTE.has(t):
		return
	var l: Dictionary = LISTE[t]
	var hucreler: Array = []
	for x in w.genislik():
		for y in w.grid:
			var c := Vector2i(x, y)
			if _uygun(w, c):
				hucreler.append(c)
	for i in range(hucreler.size() - 1, 0, -1):
		var j: int = w.rng.randi_range(0, i)
		var tmp = hucreler[i]
		hucreler[i] = hucreler[j]
		hucreler[j] = tmp
	if OZEL.has(t):
		var kalan: int = OZEL[t][1]
		for c in hucreler:
			var acik: Array = w.komsular(c)
			if kalan > 0 and acik.size() == 1:
				var yon: Vector2i = c - acik[0]
				if absi(yon.x) + absi(yon.y) == 1 and koy(w, OZEL[t][0], c, yon, l[OZEL[t][0]], 0.0) != null:
					kalan -= 1
	var top := 0
	for ad in l:
		top += int(l[ad][0])
	var hedef := int(hucreler.size() * (0.72 if t in [2, 3, 4, 8] else 0.58))
	for c in hucreler:
		if hedef <= 0:
			break
		if w.dolu.has(c):
			continue
		var yan: Vector2i = w._wall_side(c)
		if yan == Vector2i.ZERO:
			continue
		var r: int = w.rng.randi_range(0, top - 1)
		var sec := ""
		for ad in l:
			r -= int(l[ad][0])
			if r < 0:
				sec = ad
				break
		var b: Array = l[sec]
		var bosluk := maxf(0.0, (w.CELL - w.WALL_T) * 0.5 - float(b[1]) * 0.5 - 0.1)
		if koy(w, sec, c, yan, b, w.rng.randf_range(-bosluk, bosluk)) != null:
			hedef -= 1
	_tavan(w, t)
	if t == 9 or t == 5:
		_gozler(w, 16 if t == 9 else 4)
	if t == 6:
		_su(w)


## Boru katmanında koridor boyunca tavan boruları, boşlukta sarkan zincirler
static func _tavan(w, t: int) -> void:
	if t != 3 and t != 9:
		return
	for x in w.genislik():
		for y in w.grid:
			var c := Vector2i(x, y)
			if w.gecersiz.has(c) or w._mer_xz.has(Vector2i(x % w.grid, y)) or c == w.guvenli:
				continue
			var p: Vector3 = w.cell_center(c) + Vector3(0, w.wall_h, 0)
			var mi := MeshInstance3D.new()
			if t == 3:
				var ex: bool = w.can_move(c, c + Vector2i(1, 0)) or w.can_move(c, c + Vector2i(-1, 0))
				var ez: bool = w.can_move(c, c + Vector2i(0, 1)) or w.can_move(c, c + Vector2i(0, -1))
				if ex == ez:
					continue
				mi.mesh = ag(w, "boru_tavan")
				mi.rotation.y = 0.0 if ex else PI * 0.5
				mi.position = p + (Vector3(0, 0, -1.8) if ex else Vector3(-1.8, 0, 0))
			else:
				if w.rng.randf() > 0.3:
					continue
				mi.mesh = ag(w, "zincir")
				mi.position = p + Vector3(w.rng.randf_range(-1.5, 1.5), 0, w.rng.randf_range(-1.5, 1.5))
				mi.rotation.y = w.rng.randf() * TAU
			w.add_child(mi)


static func _gozler(w, n: int) -> void:
	for i in n * 12:
		if n <= 0:
			return
		var c: Vector2i = w.random_cell()
		if not _uygun(w, c):
			continue
		var yan: Vector2i = w._wall_side(c)
		if yan == Vector2i.ZERO:
			continue
		var kume: int = w.rng.randi_range(1, 4) if w.theme_id == 9 else 1
		for k in kume:
			var g = Canli.new()
			g.tur = "goz"
			g.dunya = w
			g.position = w.cell_center(c) + Vector3(yan.x, 0, yan.y) * (w.CELL * 0.5 - w.WALL_T * 0.5 - 0.03) + Vector3(yan.y, 0, yan.x) * w.rng.randf_range(-1.2, 1.2) + Vector3(0, w.rng.randf_range(0.8, 2.3), 0)
			g.rotation.y = atan2(-yan.x, -yan.y)
			g.scale = Vector3.ONE * w.rng.randf_range(0.9, 1.9)
			w.add_child(g)
		w.dolu[c] = true
		n -= 1


## Havuz odaları: zemin kat ayak bileğine kadar su
static func _su(w) -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
varying vec3 dp;
void vertex() { dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float d(vec2 p) {
	return sin(p.x * 2.1 + TIME * 0.9) * 0.5 + sin(p.y * 2.7 - TIME * 0.7) * 0.4 + sin((p.x + p.y) * 4.3 + TIME * 1.6) * 0.22 + sin((p.x * 0.8 - p.y) * 7.1 - TIME * 2.1) * 0.12;
}
void fragment() {
	vec2 p = dp.xz; float e = 0.05;
	vec3 n = normalize(vec3((d(p) - d(p + vec2(e, 0.0))) * 0.55, 1.0, (d(p) - d(p + vec2(0.0, e))) * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float kaus = pow(1.0 - abs(sin(p.x * 3.0 + sin(p.y * 2.3 + TIME * 0.8) * 1.6) * cos(p.y * 3.4 + sin(p.x * 1.9 - TIME * 0.6) * 1.6)), 9.0);
	ALBEDO = mix(vec3(0.05, 0.27, 0.30), vec3(0.45, 0.85, 0.85), kaus * 0.35);
	ROUGHNESS = 0.05; SPECULAR = 0.7;
	ALPHA = mix(0.42, 0.88, f);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var s: float = w.grid * w.CELL
	pm.size = Vector2(s, s)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(s * 0.5, 0.11, s * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)
	w.su_h = 0.11
