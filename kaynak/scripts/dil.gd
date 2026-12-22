extends Translation
## Dil katmanı. Oyunun metinleri kodda Türkçe durur; İngilizce seçilince Godot'un çeviri
## sistemi her metni buradan geçirir. "Kalan can: 2 / 3" gibi doldurulmuş metinler
## "Kalan can: %d / %d" kalıbıyla eşleştirilir, çok satırlı metinler satır satır çevrilir.

const EN := preload("res://scripts/dil_en.gd").C

static var ornek
static var ingilizce := false

var eksik := {}                 # çevrilmemiş metinler (test için)
var _bellek := {}
var _tam := {}
var _buyuk := {}
var _ek: Array = [RegEx.create_from_string("^(\\[ .+? \\]\\s+)(.+)()$"), RegEx.create_from_string("^(\\d+\\. )(.+)()$"), RegEx.create_from_string("^()(.+?)(\\s+\\d+ ?/ ?\\d+)$"), RegEx.create_from_string("^(\\d+ m, )(.+)()$"), RegEx.create_from_string("^()(.+)(\\.)$")]
var _kalip: Array = []          # [RegEx, İngilizce kalıp, sabit harf sayısı, ilk sabit parça]


func _init() -> void:
	locale = "en"
	var yer := RegEx.create_from_string("%(\\d*\\.?\\d*)([sdf%])")
	for k in EN:
		_ekle(k, EN[k], yer)
		var a: PackedStringArray = str(k).split("\n")
		var b: PackedStringArray = str(EN[k]).split("\n")
		if a.size() > 1 and a.size() == b.size():
			for i in a.size():
				if a[i].strip_edges() != "" and not EN.has(a[i]):
					_ekle(a[i], b[i], yer)
	_kalip.sort_custom(func(x, y): return x[2] > y[2])


func _ekle(k: String, v: String, yer: RegEx) -> void:
	_tam[k] = v
	_buyuk[k.to_upper()] = v.to_upper()
	if not "%" in k:
		return
	var re := "^"
	var son := 0
	var harf := 0
	var bulunan := 0
	for m in yer.search_all(k):
		var sabit := k.substr(son, m.get_start() - son)
		re += _kacis(sabit)
		harf += sabit.replace(" ", "").length()
		son = m.get_end()
		match m.get_string(2):
			"d": re += "(-?\\d+)"
			"f": re += "(-?[\\d.]+)"
			"s": re += "(.*?)"
			"%": re += "%"
		if m.get_string(2) != "%":
			bulunan += 1
	re += _kacis(k.substr(son)) + "$"
	harf += k.substr(son).replace(" ", "").length()
	if bulunan == 0 or harf < 2:
		return
	_kalip.append([RegEx.create_from_string(re), yer.sub(v.replace("%%", "\u0001"), "\u0002", true).replace("\u0001", "%"), harf])


static func _kacis(s: String) -> String:
	var o := ""
	for c in s:
		o += ("\\" + c) if c in "\\.^$|?*+()[]{}" else c
	return o


func _get_message(src: StringName, _ctx: StringName) -> StringName:
	return StringName(cevir(String(src)))


func cevir(s: String) -> String:
	if s.length() < 2:
		return s
	if _bellek.has(s):
		return _bellek[s]
	if _bellek.size() > 3000:
		_bellek.clear()
	var r := _bul(s)
	_bellek[s] = r
	return r


func _bul(s: String) -> String:
	if _tam.has(s):
		return _tam[s]
	if _buyuk.has(s):
		return _buyuk[s]
	for k in _kalip:
		var m: RegExMatch = k[0].search(s)
		if m == null:
			continue
		var p: PackedStringArray = str(k[1]).split("\u0002")
		var o := p[0]
		for i in range(1, p.size()):
			o += cevir(m.get_string(i)) + p[i]
		return o
	# parça parça kurulan metinler: "[ Q ]   Zıpla", "1. Düşüş", "Anahtarı bul  0 / 3", "... bul."
	for r in _ek:
		var e: RegExMatch = r.search(s)
		if e != null:
			var ic := cevir(e.get_string(2))
			if ic != e.get_string(2):
				return e.get_string(1) + ic + e.get_string(3)
	for ayrac in ["\n", "   ·   ", "  ·  "]:
		if ayrac in s:
			var l: PackedStringArray = []
			for x in s.split(ayrac):
				l.append(cevir(x))
			return ayrac.join(l)
	eksik[s] = true
	return s


static func sec(en: bool) -> void:
	ingilizce = en
	if ornek == null:
		ornek = load("res://scripts/dil.gd").new()
	TranslationServer.remove_translation(ornek)
	# yerel dil zaten hedefse Godot yazıları yenilemez; önce ötekine geç
	TranslationServer.set_locale("tr" if en else "en")
	if en:
		TranslationServer.add_translation(ornek)
	TranslationServer.set_locale("en" if en else "tr")


## Elle çizilen (draw_string) metinler için
static func t(s: String) -> String:
	return ornek.cevir(s) if ingilizce else s


## İngilizce oynayan için İngilizce dersi soruları
const ENG_SORU := [
	["Which word means the opposite of \"open\"?", "Closed", "Wide", "Empty", "Loud"],
	["What is a \"book\"?", "A thing you read", "A thing you eat", "A kind of shoe", "A type of door"],
	["Which sentence is correct?", "I am a student.", "I is a student.", "I are a student.", "Me am student."],
	["Which word is spelled correctly?", "Corridor", "Coridor", "Corridoor", "Koridor"],
	["What is the past tense of \"go\"?", "Went", "Goed", "Gone to", "Going"],
	["\"She ___ a teacher.\" What goes in the blank?", "is", "are", "am", "be"],
	["Which word means the opposite of \"light\"?", "Dark", "Dirty", "Deep", "Dry"],
	["What does someone want when they shout \"Help!\"?", "Assistance", "Silence", "A snack", "A photo"],
	["Which word means the same as \"exit\"?", "Way out", "Way up", "Hallway", "Ceiling"],
	["What is the plural of \"child\"?", "Children", "Childs", "Childes", "Childrens"],
	["\"They ___ playing.\" What goes in the blank?", "are", "is", "am", "be"],
	["What colour do you get from red and yellow?", "Orange", "Green", "Purple", "Brown"],
	["Which word rhymes with \"wall\"?", "Fall", "Well", "Will", "Wool"],
	["Which word means the same as \"afraid\"?", "Scared", "Happy", "Tired", "Hungry"],
]
