extends RefCounted
## Oyunla gelen yazı tipleri (her bilgisayarda aynı görünür, Türkçe harfleri tam).

static var _c := {}

static func _yukle(yol: String) -> Font:
	return load("res://yazi/" + yol)


static func govde(kalin: int = 450) -> Font:
	var k := "g%d" % kalin
	if not _c.has(k):
		var v := FontVariation.new()
		v.base_font = _yukle("Inter.ttf")
		v.variation_opentype = {"wght": kalin}
		_c[k] = v
	return _c[k]


static func baslik(aralik: int = 1) -> Font:
	var k := "b%d" % aralik
	if not _c.has(k):
		var v := FontVariation.new()
		v.base_font = _yukle("Baslik.otf")
		v.spacing_glyph = aralik
		_c[k] = v
	return _c[k]


static func _yedekli(ad: String) -> Font:
	if not _c.has(ad):
		var v := FontVariation.new()
		v.base_font = _yukle(ad + ".ttf")
		v.fallbacks = [_yukle(ad + "2.ttf"), _yukle("Inter.ttf")] as Array[Font]
		_c[ad] = v
	return _c[ad]


static func el() -> Font:
	return _yedekli("El")


static func daktilo() -> Font:
	return _yedekli("Daktilo")
