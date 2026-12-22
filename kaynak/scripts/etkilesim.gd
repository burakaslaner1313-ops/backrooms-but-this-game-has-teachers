extends Node3D
## Dünyadaki etkileşimli nesne. Bakıp E'ye basılır (ya da basılı tutulur).
## tur: cekmece, koli, dolap, vana, mum, kod_not, tus, kaset, belge, telefon, otomat, radyo, sise, sigorta_kutusu

var tur := ""
var no := 0
var hucre := Vector2i.ZERO
var durum := 0                 # 0 kullanılmadı, 1 kullanıldı
var icerik := ""
var veri := {}
var odak_h := 1.0
var odak_z := 0.35
var tut := 0.0                 # >0: bu kadar saniye basılı tutulmalı
var ilerleme := 0.0
var _parca: Node3D
var _isik: OmniLight3D
var _mat: StandardMaterial3D


func odak() -> Vector3:
	return global_transform * Vector3(0, odak_h, odak_z)


func acik() -> bool:
	return visible and (durum == 0 or tur in ["dolap", "radyo", "tus"])


func metin() -> String:
	match tur:
		"cekmece": return "Çekmeceyi karıştır"
		"koli": return "Koliyi aç"
		"dolap": return "Dolaba saklan"
		"vana": return "Vanayı kapat"
		"mum": return "Feneri yak"
		"kod_not": return "Notu oku"
		"tus": return "Şifreyi gir"
		"kaset": return "Kaseti al"
		"belge": return "Belgeyi oku"
		"telefon": return "Telefonu aç"
		"otomat": return "Otomatı tekmele"
		"radyo": return "Dinlen ve kaydet"
		"sise": return "Boş şişeyi al"
		"sigorta_kutusu": return "Sigortaları tak"
	return "Kullan"


## Herkeste çalışan görsel sonuç
func uygula() -> void:
	durum = 1
	var tw := create_tween()
	match tur:
		"cekmece":
			tw.tween_property(_parca, "position:z", _parca.position.z + 0.34, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		"koli":
			for i in _parca.get_child_count():
				var k: Node3D = _parca.get_child(i)
				tw.parallel().tween_property(k, "rotation:x" if i < 2 else "rotation:z", k.get_meta("ac"), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"vana":
			tw.tween_property(_parca, "rotation:z", _parca.rotation.z - 1.2, 0.5)
			_isik.light_color = Color(0.3, 1.0, 0.4)
			for c in get_children():
				if c is CPUParticles3D:
					c.emitting = false
		"mum":
			_isik.visible = true
			_isik.light_energy = 0.0
			tw.tween_property(_isik, "light_energy", 2.6, 1.2)
			_mat.emission_energy_multiplier = 5.0
		"kaset", "sise", "belge", "kod_not":
			tw.kill()
			if tur != "kod_not":
				visible = false
		"telefon":
			veri["calar"] = false
			tw.tween_property(_parca, "position:y", _parca.position.y + 0.12, 0.2)
		"otomat":
			tw.tween_property(self, "rotation:z", 0.03, 0.05)
			tw.tween_property(self, "rotation:z", -0.02, 0.06)
			tw.tween_property(self, "rotation:z", 0.0, 0.08)
			if _isik != null:
				_isik.light_energy *= 0.4
		_:
			tw.kill()


func _ready() -> void:
	set_process(tur == "mum" or tur == "vana")     # ötekilerin her kare işi yok


func _process(delta: float) -> void:
	if tur == "mum" and durum == 1 and _isik != null and _isik.light_energy > 1.0:
		_isik.light_energy = 2.4 + sin(Time.get_ticks_msec() * 0.011) * 0.18 + randf() * 0.12
	elif tur == "vana" and ilerleme > 0.0 and durum == 0:
		_parca.rotation.z -= delta * 2.2
