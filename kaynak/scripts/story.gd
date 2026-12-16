extends RefCounted
## Hikaye metinleri: Elif'in günlüğü, final koridorundaki yazılar,
## fısıltılar, katman tanıtım cümleleri ve jenerik.
##
## Hikaye: Okulda geç saate kalan Tahir arka duvara yaslanır ve Backrooms'a düşer.
## Üç yıl önce aynı okulda kaybolan Elif'in günlük sayfalarını bulur. Sayfalar
## sayıların, canavarların ve sınıfın sırrını yavaş yavaş açar. Sonunda Elif'in
## çıkış kapısını içeriden tuttuğu, bir kişinin geçebilmesi için birinin kalması
## gerektiği ortaya çıkar.

## Ana karakterin adı
const HERO := "Tahir"

const PAGE_COUNT := 9

const PAGES := [
	"Eğer bunu okuyorsan, sen de düştün.\n\nAdım Elif. Okulun arka koridorunda bir duvara yaslandım ve duvar beni yuttu.\n\nBurada saat yok, gece yok. Sadece o vızıltı var. Yeşil ışıklı kapıyı ara.\n\nVe sakın koşma. Koşanları duyuyorlar.",
	"Kapının üstündeki sayıyı gördün mü? 2155.\n\nİlk başta katman numarası sandım. Sonra duvarlara kazınmış isimleri saymaya başladım.\n\nTam 2155 isim vardı.\n\nSayılar katman değil. Sayılar, burada kalanlar.",
	"Ahmet benimle birlikte düşmüştü.\n\nSesi duyunca koştu; ben bir masanın altına saklandım. Saatlerce bekledim.\n\nSonra onu gördüm. Ya da ondan geriye kalanı. Kolları yere kadar uzamıştı.\n\nBeni tanımadı.",
	"Beni yakaladılar ve bir sınıfa götürdüler.\n\nBizim okulun sınıfına çok benziyordu. Tahtada benim adım yazıyordu.\n\nÖğretmenin yüzü yoktu. Sınavı geçtim.\n\nGeçemeyenleri bir daha hiç görmedim.",
	"Bu katmanda bir ses kayıt cihazı buldum. İçinde benim sesim vardı.\n\n\"Arkana bakma\" diyordu.\n\nAma ben henüz hiçbir şey kaydetmemiştim.\n\nBelki de kaydedeceğim. Belki de çoktan kaydettim.",
	"Su ılık, ışık yumuşak. Burada insan kalmak istiyor.\n\nKalanları gördüm: önce yavaşladılar, sonra uzadılar, sonra karanlıkta yürümeye başladılar.\n\nOnlar da bir zamanlar bizim gibiydi.\n\nKalma.",
	"Annemin yüzünü hatırlamaya çalışıyorum. Sesini hatırlıyorum ama yüzü gidiyor.\n\nHer katmanda bir şey daha unutuyorum.\n\nSen neyi unutmaya başladın?\n\nHemen bir yere yaz.",
	"Burada bir kayıt defteri var. Binlerce isim.\n\nBenimki de var: Elif Y.\n\nAltında, mürekkebi henüz kurumamış yeni bir satır var. Sadece ilk harfi okunuyor: T.\n\nSanırım o satır senin.",
	"Çıkışı buldum.\n\nKapı kilitli değil ama kendi kendine kapanıyor. Biri içeriden tutmazsa kapanır ve koridor sonsuza uzar.\n\nYani biri kalmak zorunda.\n\nBunu bil. Sonra karar ver.",
]

const PAGE_TITLES := [
	"Düşüş",
	"Sayılar",
	"Ahmet",
	"Sınıf",
	"Kayıt",
	"Kalanlar",
	"Unutmak",
	"Defter",
	"Kapı",
]

## Son bölümde koridor duvarlarında sırayla beliren yazılar (Elif'in el yazısı)
const CORRIDOR_NOTES := [
	"Buraya kadar geldin.",
	"Koridor bitmiyor sanma.",
	"Ben buradayım.",
	"Üç yıl oldu.",
	"Her gün aynı kapı.",
	"Kapıyı tutuyorum.",
	"Biraz daha.",
	"Arkana bakma.",
	"Az kaldı.",
	"Seni görüyorum, Tahir.",
]

## Oyun sırasında ara sıra duyulan sesler (altyazı)
const WHISPERS := [
	"(Uzaktan bir kız sesi: \"...kimse var mı?\")",
	"(Duvarın içinden tırmalama sesi.)",
	"(Biri fısıldadı: \"...Tahir...\")",
	"(Bir yerlerde bir kapı kapandı.)",
	"(Uzaktan ağlama sesi. Sonra sessizlik.)",
	"(Kız sesi: \"...koşma...\")",
	"(Ayak sesleri. Senin değil.)",
	"(Floresanların vızıltısı bir an sustu.)",
	"(Kız sesi: \"...yeşil kapı...\")",
	"(Çok uzakta biri sayı sayıyor.)",
	"(Uzaktan bir düdük sesi. Sonra bir tane daha.)",
	"(Bir kadın sesi: \"Repeat after me...\")",
	"(Gaz maskesinden gelen bir nefes sesi.)",
]

## Her katmanın başında gösterilen kısa cümle
const LEVEL_TEASERS := [
	"Vızıltı hiç durmuyor.",
	"Kapının üstünde bir sayı vardı: 2155.",
	"Borular nefes alıyor gibi.",
	"Ofiste kimse yok. Ama ekranlar hâlâ açık.",
	"Duvarlar neden kırmızı?",
	"Su ılık. Burada kalmak istersin. Kalma.",
	"Arabalar yok. Sadece ayak izleri.",
	"Bir kayıt defteri seni bekliyor.",
	"Burada ışık yok. Sadece o var.",
	"Koridorun sonunda biri bekliyor.",
]

## Öğretmen dosyaları: her öğretmenin dersinden çıkınca bir dosya bulursun (5 dosya)
const FILE_TITLES := [
	"Nermin Ö.  (Kimya)",
	"Haluk B.  (Biyoloji)",
	"Adı silinmiş  (PTU)",
	"Cemil K.  (Beden Eğitimi)",
	"Duru A.  (İngilizce)",
]

const TEACHER_FILES := [
	"Nermin Ö. — Kimya öğretmeni. 1996'da laboratuvardaki bir gaz kaçağından sonra kayboldu.\n\nDosyanın kenarına kurşun kalemle yazılmış:\n\"Burada hava yok. Maskeyi çıkarırsam vızıltıyı soluyorum.\"\n\n\"Kaybolan çocukları yakalayıp sınıfa getiriyorum. Sınavı geçen geri dönebiliyor. Onları kurtarmanın bildiğim tek yolu bu.\"\n\nAltında başka bir el yazısı: \"Bizden korkuyorlar. Haklılar.\"",
	"Haluk B. — Biyoloji öğretmeni. 2003'te okulun bodrumundaki çatlak duvarı incelemeye indi.\n\n\"Buradaki her şey bir canlı gibi. Duvarlar nefes alıyor, sayılar büyüyor.\"\n\n\"Kendimi diktim. Her katmanda biraz daha dağılıyorum; dikişler tutmazsa ben de dağılacağım.\"\n\n\"Elif adında bir kız gördüm. Benden korkmadı. Bana kendi adımı hatırlattı.\"",
	"Dosyada isim yok. Fotoğrafın yerine kalemle bir gülümseme çizilmiş.\n\n\"Bu sınıfı ilk ben kurdum. Kapıyı ilk tutan bendim. Sonra bıraktım ve biri benim yerime kaldı.\"\n\n\"Bu yüzden yüzüm yok. Bir kapıyı bıraktığın yerde yüzünü de bırakırsın.\"\n\n\"Yaklaştığımda her şey sallanır. Çünkü burası hâlâ beni hatırlıyor.\"",
	"Cemil K. — Beden eğitimi öğretmeni. 2011'de bahçede son düdüğünü çaldıktan sonra kayboldu.\n\n\"Öğrencilere hep 'Koridorda koşmayın' derdim. Koşanları duyarlar. Haklıymışım.\"\n\n\"Şimdi her gün aynı bahçede ders veriyorum. Hareketi doğru yapınca bir an evlerini hatırlıyorlar; gözlerinden anlıyorum.\"\n\n\"Düdüğü bırakırsam ağzım bir daha kapanmayacak.\"",
	"Duru A. — İngilizce öğretmeni. 2023. Elif'in son dersine giren öğretmen.\n\n\"Elif kaybolduğu gün onu arka koridora ben gönderdim. Kütüphaneden bir kitap almaya.\"\n\n\"Peşinden indim. Burada gözlerim yerinden kaydı; artık her şeyi yanlış yerden görüyorum.\"\n\n\"Tahir adında bir öğrenci gelirse ona söyleyin: Elif kapıyı sonsuza kadar tutamaz. Kapıyı bırakan, kapının yerine geçer.\"",
]

## Final sonrası epilog satırları
const EPILOGUE := [
	"Okulda kimse Elif'i hatırlamıyordu. Duvarda afiş yoktu.",
	"Kimya laboratuvarının kapısı kilitliydi. İçeriden ince bir vızıltı geliyordu.",
	"Öğretmenler odasının duvarında beş eski fotoğraf asılıydı. Birinin yüzü yoktu.",
	"Tahir o günden sonra hiçbir duvara yaslanmadı.",
]

## Başarımlar: [kimlik, başlık, açıklama]
const ACH := [
	["ilk_adim", "İlk Adım", "Backrooms'a ilk kez düş."],
	["kacis", "Kapıdan Geç", "Bir katmandan kaç."],
	["derin", "Derinlere", "53641. katmana ulaş."],
	["zor", "Hayatta Kalan", "235760. katmanı geç."],
	["final", "Kapıyı Tutan", "Oyunu bitir."],
	["sayfa1", "İlk Sayfa", "Elif'in günlüğünden bir sayfa bul."],
	["sayfa9", "Elif'in Hikayesi", "Günlüğün 9 sayfasını da bul."],
	["dosya5", "Öğretmenler Odası", "5 öğretmen dosyasını da bul."],
	["yakalan", "Sınıfta Kal", "İlk kez yakalan."],
	["gecer", "Geçer Not", "Bir sınavı geç."],
	["tam", "Tam Puan", "Bir sınavdan %100 al."],
	["ptu20", "Telefon Bağımlısı", "PTU dersindeki oyunda 20 puan yap."],
	["osuruk25", "Doğal Gaz", "Toplam 25 kez osur."],
	["oh", "Oh Be", "İlk kez işe."],
	["sakla", "Görünmez", "Masaların altında toplam 60 saniye saklan."],
	["pil", "Yedek Enerji", "El feneri için bir pil bul."],
	["badem5", "Badem Sever", "Toplam 5 badem suyu iç."],
	["kusursuz", "Kusursuz", "Can sistemi açıkken hiç yakalanmadan bir katmanı geç."],
]

const TIPS := [
	"İpucu: Ctrl ile eğilerek yürürsen canavar seni duymaz.",
	"İpucu: Masaların altında canavar seni göremez ve yakalayamaz.",
	"İpucu: Badem suyu enerjini doldurur ama çişini getirir.",
	"İpucu: Işıklar titriyorsa yaratık yakındır.",
	"İpucu: Elif'in günlük sayfaları her katmanda bir yerde parlıyor.",
	"İpucu: Zıplamak enerjinin yedide birini harcar ve ses çıkarır.",
	"İpucu: L tuşu el fenerini açar ve kapatır.",
	"İpucu: Yakalanırsan seni yakalayan öğretmenin dersine girersin. %75 yeterli.",
	"İpucu: El fenerinin pili tükenir. Yerde sarı uçlu piller ara.",
	"İpucu: Yer sallanmaya başladıysa PTU öğretmeni yakındır.",
	"İpucu: PTU dersinde öğretmen dönünce telefonla oynamayı bırak.",
	"İpucu: Her öğretmenin dersinden sonra onun dosyasını bulursun.",
]
