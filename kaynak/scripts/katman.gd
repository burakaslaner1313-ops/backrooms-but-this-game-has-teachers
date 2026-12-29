extends RefCounted
## Katman tasarımı. tehdit: "yok" | "canavar" | "ogretmen" (ikisi asla aynı katmanda olmaz).
## gorev: çıkış kapısını açan iş. n: kaç tane. kat: üst üste kaç kat.

const KATMAN := [
	{"tehdit": "yok", "gorev": "anahtar", "n": 1, "kat": 1, "adim": "hali"},
	{"tehdit": "canavar", "gorev": "sigorta", "n": 3, "kat": 2, "adim": "beton"},
	{"tehdit": "canavar", "gorev": "vana", "n": 3, "kat": 1, "adim": "metal"},
	{"tehdit": "ogretmen", "gorev": "kod", "n": 4, "kat": 2, "adim": "hali"},
	{"tehdit": "canavar", "gorev": "anahtar", "n": 3, "kat": 1, "adim": "hali"},
	{"tehdit": "yok", "gorev": "kaset", "n": 3, "kat": 2, "adim": "fayans"},
	{"tehdit": "ogretmen", "gorev": "sigorta", "n": 4, "kat": 2, "adim": "beton"},
	{"tehdit": "canavar", "gorev": "dosya", "n": 4, "kat": 2, "adim": "fayans"},
	{"tehdit": "canavar", "gorev": "mum", "n": 5, "kat": 1, "adim": "beton"},
	{"tehdit": "yok", "gorev": "", "n": 0, "kat": 1, "adim": "hali"},
]

## görev -> [liste başlığı, yapılacak iş, bitince]
const GOREV := {
	"anahtar": ["Anahtarı bul", "Çekmeceleri, kolileri ve dolapları karıştır", "Anahtar sende. Çıkış kapısını bul"],
	"sigorta": ["Sigortaları topla", "Turuncu ışıklı sigortaları ara", "Sigortaları kutuya tak, sonra çıkışı bul"],
	"vana": ["Vanaları kapat", "Kırmızı vanaları basılı tutarak çevir", "Buhar kesildi. Çıkış kapısını bul"],
	"kod": ["Kapı şifresini çöz", "Sarı not kağıtlarındaki rakamları bul", "Şifre tamam. Çıkış kapısındaki tuş takımına gir"],
	"kaset": ["Elif'in kasetlerini bul", "Kasetler kısık sesle fısıldıyor", "Kasetler tamam. Çıkış kapısını bul"],
	"dosya": ["Hasta dosyalarını topla", "Dosyalar dolap ve çekmecelerde", "Dosyalar tamam. Çıkış kapısını bul"],
	"mum": ["Fenerleri yak", "Sönük fenerleri bulup yak", "Işık yolu açtı. Çıkış kapısını bul"],
	"": ["Yürü", "Koridorun sonuna git", "Koridorun sonuna git"],
}

## Her oyunda değişen katman kuralı: [ad, açıklama]. Her biri hem zorlaştırır hem yardım eder.
const ANOMALI := {
	"sis": ["YOĞUN SİS", "Uzağı göremezsin. O da seni uzaktan göremez."],
	"kulak": ["KESKİN KULAK", "Kovalayanlar daha iyi duyuyor ama az görüyor. Eğilerek yürü."],
	"uykusuz": ["UYKUSUZ", "Kovalayanlar seni beklemiyor, hemen geliyor. Ama yorgunlar, yavaşlar."],
	"zifiri": ["ZİFİRİ KARANLIK", "Lambaların çoğu ölü. Fenerin pili iki kat dayanıyor."],
	"bolluk": ["UNUTULMUŞ ERZAK", "Badem suyu bol. Çantanda iki boş şişe var."],
}


## Tehditsiz katmanda kovalayanı değiştiren kural çıkmaz; aynı kural arka arkaya gelmez
static func anomali_sec(lv: int, onceki: String, tehdit: bool) -> String:
	if lv < 2 or lv >= 10 or randf() > 0.7:
		return ""
	var l: Array = ["sis", "zifiri", "bolluk"] + (["kulak", "uykusuz"] if tehdit else [])
	l.erase(onceki)
	return l[randi() % l.size()]


## tema -> yüzeyler [duvar, zemin, tavan]; her biri [doku, ölçek m, renk, kir, ıslaklık, normal gücü, (alt renk, alt yükseklik)]
const YUZEY := {
	1: [["kagit_sari", 2.0, "ffffff", 0.7, 0.0, 0.7], ["hali_sari", 1.6, "ffffff", 0.5, 0.18, 1.0], ["tavan", 1.2, "ffffff", 0.5, 0.0, 0.8]],
	2: [["beton_duvar", 4.0, "ffffff", 0.8, 0.0, 0.8], ["beton_zemin", 4.0, "ffffff", 0.6, 0.4, 0.7], ["beton_duvar", 4.0, "b0b0b0", 0.6, 0.0, 0.8]],
	3: [["metal_duvar", 2.7, "ffffff", 0.9, 0.0, 1.0], ["metal_zemin", 1.4, "ffffff", 0.6, 0.38, 1.0], ["metal_duvar", 2.7, "8a8a8a", 0.7, 0.0, 1.0]],
	4: [["siva", 2.4, "f2f0e2", 0.6, 0.0, 0.7], ["hali_ofis", 2.0, "ffffff", 0.5, 0.0, 1.0], ["tavan", 1.2, "ffffff", 0.5, 0.0, 0.8]],
	5: [["kagit_kirmizi", 2.4, "ffffff", 0.9, 0.0, 0.8], ["hali_kirmizi", 1.6, "ffffff", 0.6, 0.0, 1.0], ["siva", 2.4, "6b2622", 0.8, 0.0, 0.7]],
	6: [["fayans", 1.9, "ffffff", 0.5, 0.0, 0.6], ["fayans_zemin", 2.0, "ffffff", 0.4, 0.62, 0.6], ["fayans", 1.9, "dfe8e8", 0.4, 0.0, 0.5]],
	7: [["beton_duvar", 4.0, "d8cdb8", 0.9, 0.0, 0.8, "c9962c", 1.1], ["asfalt", 3.0, "ffffff", 0.6, 0.42, 1.0], ["beton_duvar", 4.0, "a0a0a0", 0.8, 0.0, 0.8]],
	8: [["siva", 2.4, "e3e6d8", 1.0, 0.0, 0.7, "5f8f7a", 1.35], ["linolyum", 2.4, "ffffff", 0.7, 0.3, 0.6], ["tavan", 1.2, "e6eee6", 0.9, 0.0, 0.8]],
	9: [["et_duvar", 3.0, "ffffff", 0.8, 0.0, 1.2], ["et_zemin", 3.0, "ffffff", 0.6, 0.45, 1.2], ["et_duvar", 3.0, "808080", 0.8, 0.0, 1.2]],
	10: [["kagit_sari", 2.0, "fff6dc", 0.4, 0.0, 0.7], ["hali_sari", 1.6, "ffffff", 0.3, 0.0, 1.0], ["tavan", 1.2, "ffffff", 0.3, 0.0, 0.8]],
}


static func bilgi(lv: int) -> Dictionary:
	return KATMAN[clampi(lv - 1, 0, KATMAN.size() - 1)]


static var _doku := {}

static func doku(ad: String) -> Texture2D:
	if not _doku.has(ad):
		_doku[ad] = load("res://dokular/%s.webp" % ad)
	return _doku[ad]
