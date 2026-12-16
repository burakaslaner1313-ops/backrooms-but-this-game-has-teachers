# Backrooms — But This Game Has Teachers

**Elif'in Günlüğü** · Godot Engine ile yapılmış Türkçe bir Backrooms korku oyunu. Sürüm **v4.1**.

Cuma gecesi, saat 23:41. Tahir proje yüzünden okulda tek başına kalır, arka duvara yaslanır… ve duvar onu içine alır.
Her katmanda kayıp kız Elif'in günlüğünden bir sayfa var. Seni kovalayan canavarlar okulun kaybolmuş 5 öğretmeni — yakalanırsan onların dersine girersin!

## İndir ve oyna (Windows)

1. [**Releases**](../../releases/latest) sayfasından `Backrooms-v4.1-Windows.zip` dosyasını indir.
2. Zip'i bir klasöre çıkar.
3. `Backrooms.exe`'ye çift tıkla. (Windows "Bilinmeyen yayımcı" derse: *Ek bilgi → Yine de çalıştır*.)

> `Backrooms.exe` 180 MB olduğu için GitHub'ın dosya sınırını aşıyor; bu yüzden repoda değil, Releases'ta duruyor.
> `oyun/` klasöründeki diğer dosyalar (`Backrooms.pck`, modeller vb.) exe ile aynı klasörde olmalı — zip'te hepsi hazır.

## Özellikler

- 10 farklı katman: Sarı Odalar, Beton Depo, Boru Koridorları, Havuz Odaları, Terk Edilmiş Hastane… ve Sonsuz Koridor
- 5 öğretmen canavar: Kimya, Biyoloji, PTU, Beden, İngilizce — sesi ve görüntüyü takip ederler, masaların altına saklanabilirsin
- Yakalanınca o öğretmenin dersi: sınav, PTU'da gizlice telefonla oyun, bahçede beden eğitimi; her dersten sonra öğretmenin gizli dosyası
- İki mod: **Klasik** ve **Görev Modu** (sigortaları topla)
- Enerji, işeme ve osuruk boostu barları, pili biten el feneri
- 3 kayıt yuvası, 18 başarım, giriş/final sinematikleri
- Yerel ağda ve internetten çok oyunculu (UDP 7777), sohbet
- Kendi resim, ses ve 3D modellerini ekleyebilme

## Kontroller

| Tuş | İşlev |
|---|---|
| W A S D | Hareket |
| Sol Shift | Koş |
| Ctrl | Eğilerek (sessiz) yürü |
| Space | Zıpla |
| F | Osuruk boostu |
| E (basılı) | İşe |
| L | El feneri |
| T / Enter | Sohbet |
| Esc | Menü |

Ayrıntılı oyun rehberi: [`oyun/OKU.txt`](oyun/OKU.txt)

## Kaynak kod

`kaynak/` klasörü oyunun Godot 4.7 projesidir. Kendi bilgisayarında açmak için:

1. [Godot 4.7](https://godotengine.org/download)'yi indir.
2. Godot'da **Import** → `kaynak/project.godot` dosyasını seç.
3. F5 ile çalıştır. Exe almak için: *Project → Export → Windows Desktop*. Sesler `sounds/*.pcm` olarak dışa aktarılır, bu ayar `export_presets.cfg` dosyasında hazır.

Oyunda hazır sahne ya da doku dosyası yok: haritalar, canavarlar, menüler ve sinematikler `scripts/` içindeki GDScript kodlarıyla oluşturuluyor.

## Lisanslar ve kaynaklar

- Oyun motoru: [Godot Engine](https://godotengine.org) — MIT lisansı ([`oyun/GODOT_LISANS.txt`](oyun/GODOT_LISANS.txt))
- 3D modeller Sketchfab'den, [CC-BY-4.0](http://creativecommons.org/licenses/by/4.0/):
  - `canavar.glb` — "Bacteria - Kane PIxels Backrooms", yapan [Roman Trace](https://sketchfab.com/RomanTrace)
  - `karakter.glb` — "Escape The Backrooms Hazmat", yapan [taggedk](https://sketchfab.com/taggedk)
