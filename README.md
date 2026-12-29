# Backrooms — But This Game Has Teachers

**Elif'in Günlüğü** · Godot 4.8 ile yapılmış Türkçe bir Backrooms korku oyunu. Sürüm **v7.1**.

Cuma gecesi, saat 23:41. Tahir okulda tek başına, arka duvara yaslanır ve duvar onu içine alır. Kayıp kız Elif bir kapıyı tutuyor. Kapı yalnızca bir kişiyi geçiriyor.

## İndir ve oyna

[**Releases**](../../releases/latest) sayfasından:

- **Windows:** `Backrooms-v7.1-Windows.zip` → çıkar → `Backrooms.exe`
- **Android:** `Backrooms-v7.1-Android.apk`

## Özellikler

- Türkçe ve İngilizce (English supported: button on the main menu)
- 10 katman, 5'i merdivenli iki katlı. Bazılarında yaratık, bazılarında öğretmenler, bazılarında hiçbir şey yok
- Yakalanınca sınıf: sınavı geçersen can kaybetmezsin, kalırsan 1 can gider (son canda da sınıfa gidilir)
- Her oyunda değişen katman anomalileri: yoğun sis, keskin kulak, uykusuz, zifiri karanlık, unutulmuş erzak
- İzini kaybedince çevreni arayan, aynı dolabı kullanırsan öğrenen yaratık
- Çok oyunculuda yakınlık sesli sohbeti (V: bas konuş) ve oyun kolu desteği
- Katmana özel eşyalar: raflı depo, ekranları açık ofis, hastane yatakları, duvardan çıkan okul servisi, seni izleyen gözler
- 7 görev türü: anahtar, sigorta, vana, kapı şifresi, kaset, hasta dosyası, fener
- 3B sınıfta sınav, arkadaşının kağıdından kopya, PTU'dan bahçeye kaçış
- 5 son, 9 günlük sayfası, 12 belge, 5 öğretmen dosyası, 35 başarım
- Dolaba saklanma ve nefes tutma, şişe atma, akıl sağlığı, güvenli odalar, telefonlar, mankenler
- 8 hareketli emote çarkı, koşarken görünen eller
- Yerel ağda ve internetten çok oyunculu (UDP 7777), sohbet
- Dokunmatik kontroller, tuş atama, erişilebilirlik ayarları

Tuşlar ve oyun rehberi: [`oyun/OKU.txt`](oyun/OKU.txt)

## Kaynak kod

`kaynak/` klasörü oyunun Godot 4.8 projesidir. Kendi bilgisayarında açmak için:

1. [Godot 4.8](https://godotengine.org/download)'yi indir.
2. Godot'da **Import** → `kaynak/project.godot` dosyasını seç.
3. F5 ile çalıştır. Exe almak için: *Project → Export → Windows Desktop*. Sesler `sounds/*.pcm` olarak dışa aktarılır, bu ayar `export_presets.cfg` dosyasında hazır.

Haritalar, menüler ve sahneler `scripts/` içindeki GDScript ile kurulur. Dokular `araclar/doku_uret.py`, sesler `araclar/ses_uret.py`, modeller `blender/*.py` ile üretilir.

### Telefonda (Android)

Proje dokunmatik kontrolleri içerir: sol taraf yürüme çubuğu (halkanın dışına itince koşar), sağ taraf bakış, sağ altta düğmeler. APK almak için Godot 4.8'de *Project → Export → Android* seçilir; ilk seferde Godot Android SDK, JDK ve export şablonlarını ister. Bilgisayarda denemek için oyunu `-- --dokunmatik` ile başlat.

## Lisanslar ve kaynaklar

- Oyun motoru: [Godot Engine](https://godotengine.org) — MIT lisansı ([`oyun/GODOT_LISANS.txt`](oyun/GODOT_LISANS.txt))
- Modeller, dokular ve efekt sesleri bu oyun için üretildi. Yeniden üretmek için: `pip install bpy scikit-image scipy pillow`, sonra `python3 blender/karakter.py` gibi
- Yazı tipleri: Inter, Bebas Neue, Patrick Hand, Special Elite ([lisanslar](kaynak/yazi/LISANSLAR.txt))
