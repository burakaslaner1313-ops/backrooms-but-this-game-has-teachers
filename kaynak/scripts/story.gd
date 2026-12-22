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

## Başarımlar: [kimlik, başlık, açıklama, bölüm, simge, hedef (sayaçlı ise), sayaç adı]
const ACH := [
	["ilk_adim", "İlk Adım", "Backrooms'a ilk kez düş.", "Hikaye", "kapi"],
	["kacis", "Kapıdan Geç", "Bir katmandan kaç.", "Hikaye", "kapi"],
	["derin", "Derinlere", "53641. katmana ulaş.", "Hikaye", "merdiven"],
	["zor", "Hayatta Kalan", "235760. katmanı geç.", "Hikaye", "kafatasi"],
	["final", "Kapının Önünde", "Oyunu bitir.", "Hikaye", "yildiz"],
	["son_nobet", "Nöbetçi Öğrenci", "Kapıyı sen tut.", "Hikaye", "yildiz"],
	["son_birlikte", "Son Zil", "Herkesi eve götür.", "Hikaye", "yildiz"],
	["son_dongu", "Déjà Vu", "Arkana bak.", "Hikaye", "goz"],
	["son_kalan", "Onlardan Biri", "Aklını kaybet.", "Hikaye", "kafatasi"],
	["son_hepsi", "Bütün Kapılar", "Beş sonun hepsini gör.", "Hikaye", "yildiz"],
	["sayfa1", "İlk Sayfa", "Elif'in günlüğünden bir sayfa bul.", "Keşif", "sayfa"],
	["sayfa9", "Elif'in Hikayesi", "Günlüğün 9 sayfasını da bul.", "Keşif", "sayfa"],
	["dosya5", "Öğretmenler Odası", "5 öğretmen dosyasını da bul.", "Keşif", "sayfa"],
	["belge12", "Arşivci", "12 belgenin hepsini bul.", "Keşif", "sayfa"],
	["guvenli", "Radyo Açık", "Bir güvenli odada dinlen.", "Keşif", "radyo"],
	["telefon", "Yanlış Numara", "Çalan bir telefonu aç.", "Keşif", "telefon"],
	["cekmece50", "Dedektif", "50 çekmece, dolap ya da koli karıştır.", "Keşif", "cekmece", 50, "aranan"],
	["kusursuz", "Kusursuz", "Can sistemi açıkken hiç yakalanmadan bir katmanı geç.", "Hayatta kalma", "kalkan"],
	["kabus", "Kâbus", "Kâbus modunda bir katmanı geç.", "Hayatta kalma", "kafatasi"],
	["sakla", "Görünmez", "Toplam 60 saniye saklan.", "Hayatta kalma", "goz"],
	["nefes", "Nefesini Tut", "Yaratık dolabının önünden geçerken nefesini tut.", "Hayatta kalma", "goz"],
	["cam", "Bak Kuş", "Şişe atarak yaratığı kandır.", "Hayatta kalma", "sise"],
	["pil", "Yedek Enerji", "El feneri için bir pil bul.", "Hayatta kalma", "pil"],
	["badem5", "Badem Sever", "Toplam 5 badem suyu iç.", "Hayatta kalma", "sise", 5, "bottles"],
	["akil", "Kendine Gel", "Akıl sağlığın %15'in altındayken güvenli odaya ulaş.", "Hayatta kalma", "beyin"],
	["yakalan", "Sınıfta Kal", "Bir öğretmene ilk kez yakalan.", "Okul", "zil"],
	["gecer", "Geçer Not", "Bir sınavı geç.", "Okul", "kalem"],
	["tam", "Tam Puan", "Bir sınavdan %100 al.", "Okul", "kalem"],
	["kopya", "Arkadaş Dayanışması", "Hocaya yakalanmadan kopya çekip sınavı geç.", "Okul", "goz"],
	["kopya_yakalan", "Suçüstü", "Kopya çekerken yakalan.", "Okul", "zil"],
	["ptu_kacis", "Teneffüs!", "PTU dersinden bahçeye kaç.", "Okul", "kos"],
	["ptu20", "Telefon Bağımlısı", "PTU dersindeki oyunda 20 puan yap.", "Okul", "telefon"],
	["osuruk25", "Doğal Gaz", "Toplam 25 kez osur.", "Eğlence", "bulut", 25, "farts"],
	["oh", "Oh Be", "İlk kez işe.", "Eğlence", "damla"],
	["emote", "Sessiz İletişim", "Yaratığa el salla.", "Eğlence", "el"],
	["dans", "Son Dans", "Güvenli odada dans et.", "Eğlence", "el"],
]

const TIPS := [
	"İpucu: Ctrl ile eğilerek yürürsen yaratık seni duymaz.",
	"İpucu: Masaların altında seni göremez ve yakalayamazlar.",
	"İpucu: Badem suyu enerjini ve aklını toparlar ama çişini getirir.",
	"İpucu: Işıklar titriyorsa yaratık yakındır.",
	"İpucu: Boş şişe at (Q). Yaratık cam sesine gider.",
	"İpucu: Radyo sesi duyarsan güvenli oda yakındır.",
	"İpucu: Dolapta saklanırken yaratık yaklaşırsa Boşluk ile nefesini tut.",
	"İpucu: B tuşu hareket menüsünü açar.",
	"İpucu: Mankenlere sırtını dönme.",
	"İpucu: Sınavda yanındaki arkadaşının kağıdına bakabilirsin. Hoca bakmıyorsa.",
	"İpucu: Elif'in günlük sayfaları her katmanda bir yerde parlıyor.",
	"İpucu: Zıplamak enerjinin yedide birini harcar ve ses çıkarır.",
	"İpucu: L tuşu el fenerini açar ve kapatır.",
	"İpucu: Yakalanırsan seni yakalayan öğretmenin dersine girersin. %75 yeterli.",
	"İpucu: El fenerinin pili tükenir. Yerde sarı uçlu piller ara.",
	"İpucu: Yer sallanmaya başladıysa PTU öğretmeni yakındır.",
	"İpucu: PTU dersinde öğretmen dönünce telefonla oynamayı bırak.",
	"İpucu: Her öğretmenin dersinden sonra onun dosyasını bulursun.",
]


# ================================================================ v6: genişletilmiş hikaye

## Katman başında Tahir'in iç sesi (birkaç saniye arayla)
const MONOLOG := {
	1: ["Tahir: Telefon çekmiyor. Saat hâlâ 23:41.", "Tahir: Kimse yok. Neden kimsenin olmaması daha kötü?", "Tahir: Kapı kilitli. Biri anahtarı buralarda bırakmış olmalı."],
	2: ["Tahir: Burası depo gibi. Merdiven de var... yukarısı aynı.", "(Yukarıdan bir şey sürükleniyor.)"],
	3: ["Tahir: Borular sıcak. Buhar yüzünden kapı mühürlenmiş.", "Tahir: Vanaları kapatırsam geçebilirim."],
	4: ["Tahir: Bir ofis... Ekranların hepsinde benim adım yazıyor.", "(Topuk sesleri. Düzenli. Teneffüs nöbeti gibi.)", "Tahir: Bunlar canavar değil. Bunlar... öğretmen."],
	5: ["Tahir: Duvar kağıdı ıslak. Boya değil bu.", "Tahir: Üç kilit. Üç anahtar."],
	6: ["Tahir: İlk defa sessiz. İlk defa sıcak.", "Tahir: Biraz otursam... hayır. Elif 'kalma' demişti.", "(Suyun altından kısık bir kaset sesi geliyor.)"],
	7: ["Tahir: Okulun servis garajı bu. Servis plakaları bile aynı.", "(Uzakta bir düdük çaldı.)"],
	8: ["Tahir: Hastane. Yataklarda isimlikler var. Hepsi öğrenci.", "Tahir: Şu mankenler... az önce orada mıydı?"],
	9: ["Tahir: Duvarlar nefes alıyor.", "Tahir: Fenerleri yakarsam yolu görebilirim. O da beni görür."],
}

const KASET_BASLIK := ["Kaset 1: Suyun Sesi", "Kaset 2: Ahmet", "Kaset 3: Tahir'e"]
const KASETLER := [
	"(Cızırtı.)\n\n\"Kayıt bir. Ben Elif. Pil bitmeden konuşmam lazım.\"\n\n\"Havuz odalarında yedi saat oturdum. Ya da yedi gün. Su insanın adını yıkıyor. Adımı üç kere yüksek sesle söyledim, sonra kalktım.\"\n\n\"Eğer burada rahat hissediyorsan, hemen kalk.\"",
	"(Cızırtı. Uzakta damlayan su.)\n\n\"Ahmet'i yine gördüm. Çenesi... artık kapanmıyor. Ama koridorun ucunda durdu ve el salladı. Onun gibi. Teneffüsteki gibi.\"\n\n\"Yaratık dediğimiz şeyler unutulan öğrenciler. Biri adlarını hatırlarsa bir an duruyorlar.\"\n\n\"Ahmet Kaya. 11-B. En sevdiği ders resimdi. Lütfen unutma.\"",
	"(Bu kaset yeni. Etiketinde senin adın var.)\n\n\"Tahir. Seni henüz tanımıyorum ama defterde adın belirdi.\"\n\n\"Kapının tek kişilik olduğunu söyleyecekler. Yalan değil, ama eksik. Kapıyı bir öğrenci tutarsa bir kişi geçer. Onu kuranlar tutarsa... hepsi geçebilir.\"\n\n\"Beş öğretmenin adını öğren. Dosyalarını bul. Adını duyan öğretmen, öğretmen olduğunu hatırlar.\"",
]

const HASTA_BASLIK := ["Dosya: Ahmet K.", "Dosya: Zeynep T.", "Dosya: Numarasız", "Dosya: Elif Y."]
const HASTALAR := [
	"AHMET K. / 11-B\nGeliş: duvardan.\nŞikâyet: yok. Konuşmuyor.\n\n1. hafta: Kollar uzuyor.\n3. hafta: Yüzünü aynada tanımıyor.\n5. hafta: Adını sorduk. Güldü. Çenesi düştü.\n\nNot: Koridorda serbest bırakıldı.",
	"ZEYNEP T. / 9-A\nGeliş: arka merdiven.\n\nHasta sürekli duvara yaslanıp dinliyor. \"Karşı tarafta zil çalıyor\" diyor.\n\nHaklı. Saat 08:30'da biz de duyduk.",
	"İSİM: ................\nNUMARA: 84524897598723\n\nBu hasta kendi dosyasını silmiş. Fotoğrafın yerinde bir gülümseme çizili.\n\nMeslek hanesi: PTU öğretmeni.\nTeşhis: Kapıyı bıraktı.",
	"ELİF Y. / 11-B\nGeliş: arka koridor duvarı.\n\nÜç yıldır buradan her gün geçiyor ve hiç değişmiyor. Çünkü her gün bir şey yazıyor. Yazan unutmuyor.\n\nÖneri: Kapıya yönlendirilsin. Kapı güçlü birine muhtaç.",
]

const BELGE_BASLIK := ["Okul Gazetesi, 1996", "Öğretmenler Kurulu Tutanağı", "Yırtık Karne", "Servis Şoförünün Notu", "Temizlik Görevlisinin Defteri",
	"Kütüphane Fişi", "Müdüre Mektup", "Resim Dersi Ödevi", "Mimari Plan", "Nöbet Çizelgesi", "Bir Annenin Mektubu", "Backrooms Rehberi, s. 4"]
const BELGELER := [
	"LABORATUVARDA GAZ KAÇAĞI\n\nKimya öğretmenimiz Nermin Ö. öğrencileri dışarı çıkardıktan sonra vanayı kapatmak için geri döndü.\n\nLaboratuvar boş bulundu. Sadece duvarda insan boyunda ıslak bir leke vardı.",
	"Gündem 3: Arka koridordaki vızıltı.\nKarar: Elektrik tesisatından kaynaklandığına, konunun bir daha açılmamasına oy birliğiyle...\n\n(Kenara kurşun kalemle: \"Ben oy vermedim. Cemil K.\")",
	"Matematik: 4\nKimya: 5\nDavranış: Pekiyi\nDevamsızlık: 1.095 gün\n\nÖğretmen görüşü: \"Elif çok dikkatli bir öğrencidir. Bir kapıyı açık tutmasını biliriz.\"",
	"Son servise 14 öğrenci bindirdim. İndirirken saydım: 13.\n\nKimse eksik demedi. Listede de 13 isim vardı. Ama ben 14 koltuk ıslağı sildim.",
	"Pazartesi: Koridoru sildim. Duvarda el izi.\nSalı: Sildim. İçeriden çıkıyor.\nÇarşamba: El izinin yanına kendi elimi koydum. Aynı anda çektik.\nPerşembe: İstifa.",
	"Kitap: Sayılar ve Yerler\nAlan: Elif Y.\nVeren: Duru A.\nİade tarihi: ................\n\n(Arkasında: \"Raf arka koridorda. Duvara dikkat et.\")",
	"Sayın Müdürüm,\n\nOkul 1961'de eski bir yapının üstüne kurulmuş. O yapının planını buldum: 84 trilyon oda. Kâğıt bitmiyor.\n\nLütfen arka koridoru kapatın.\n\nHaluk B.",
	"(Pastel boyayla: sarı bir oda. Ortada uzun kollu, gülen bir çocuk. Altında:)\n\nBENİM ODAM\nAhmet K. 11-B\n\nÖğretmen notu: Perspektif çok güzel ama neden kapı çizmedin?",
	"KAT PLANI: ZEMİN\n\nBütün koridorlar doğru ölçülmüş. Bir tanesi hariç. Uzunluğu dışarıdan 12 metre, içeriden her ölçümde farklı.\n\nSon ölçüm: devam ediyor.",
	"NÖBETÇİ ÖĞRETMENLER\nZemin: Nermin Ö.\nBahçe: Cemil K.\n1. kat: Haluk B.\n2. kat: Duru A.\nKapı: ................ (karalanmış, yerine gülen bir yüz)",
	"Elif'im,\n\nOdanı hiç toplamadım. Baban ışığını her gece açık bırakıyor. Komşular kızımız olduğunu hatırlamıyor, okul da öyle.\n\nAma ben senin sesini biliyorum.\n\nAnnen",
	"YARATIK: Sesine gelir. Cam sesi dikkatini dağıtır. Dolabın içini göremez ama nefesini duyar.\n\nÖĞRETMEN: Öldürmez, sınıfa götürür. Kopyayı affetmez.\n\nMANKEN: Bakarken hareket etmez.\n\nGÜVENLİ ODA: Radyo çalıyorsa güvendesin.",
]

const TELEFON := [
	"(Ahizeden kendi sesin geliyor: \"...arkana bakma...\")",
	"(Bir kadın: \"Okul idaresi. Tahir bugün gelmedi. Zaten hiç gelmemiş.\")",
	"(Bir çocuk sayıyor: \"...yirmi iki, yirmi üç... sen kaçıncısın?\")",
	"(Uzun bir sessizlik. Sonra Elif: \"Yaklaştın.\")",
	"(Annenin sesi: \"Oğlum, akşama yemekte ne istersin?\" Hat kesiliyor.)",
	"(Teneffüs gürültüsü. Zil. Sonra tek bir düdük.)",
]

## Sonlar: [kimlik, ad, ipucu]
const SONLAR := [
	["uyanis", "Uyanış", "Kapıdan geç."],
	["nobet", "Nöbet", "Birinin kapıyı tutması gerekiyor."],
	["birlikte", "Son Zil", "Beş öğretmenin adını ve Elif'in bütün sayfalarını bil."],
	["dongu", "Döngü", "Sana ne söylediyse tersini yap."],
	["kalan", "Kalanlar", "Aklını burada bırak."],
]

const SON_KARTLARI := {
	"nobet": ["Tahir kapının kolunu tuttu.", "Elif üç yıl sonra ilk kez bir adım geri çekildi.", "Elif: Emin misin?", "Tahir: Biri senin adını duvardan silmeli.", "Kapı kapandı. İçeriden.",
		"P A Z A R T E S İ", "Elif Y. sabah 08:30'da sınıfa girdi. Üç yıl geç kalmıştı.", "Annesi onu kapıda sesinden tanıdı.", "Duvarda yeni bir afiş vardı.", "KAYIP: Tahir (17)\nEn son arka koridorda görüldü.", "Elif afişin altına bir not iliştirdi:\n\n\"Bekle. Beş öğretmenin adını öğreniyorum.\""],
	"birlikte": ["Tahir beş ismi yüksek sesle okudu.", "Nermin Ö.  Haluk B.  Cemil K.  Duru A.", "Beşincisinin dosyasında isim yoktu. Tahir oraya bir tane yazdı.", "Yer sarsıldı. Sonra durdu.", "Beş gölge koridorun ucunda belirdi. Bu kez koşmuyorlardı.",
		"Nermin Hoca: Maskeyi çıkarabilirim artık.", "Cemil Hoca: Koridorda koşabilirsiniz çocuklar. Bu seferlik.", "Beş öğretmen kapıyı tuttu.", "Tahir ile Elif birlikte geçti. Arkalarından Ahmet. Arkasından Zeynep. Arkasından binlercesi.",
		"P A Z A R T E S İ,  08:30", "Zil çaldı. Okul hiç bu kadar kalabalık olmamıştı.", "Öğretmenler odasının duvarında beş fotoğraf vardı. Hepsinin yüzü vardı.", "Arka koridor 12 metreydi. İçeriden de, dışarıdan da."],
	"dongu": ["Tahir arkasına baktı.", "Koridorun başında biri duruyordu. Kapüşonlu. Sırt çantalı.", "Kendi yüzüydü. Ama çenesi kapanmıyordu.", "Elif: ...Sana söylemiştim.", "Işıklar söndü.", "C U M A,  23:41", "Tahir proje yüzünden okulda kalmıştı.", "Duvardaki afiş yıllardır oradaydı.", "Bu sefer sayıyı fark etti:\n84524897598725", "Yorgundu. Arka duvara yaslandı..."],
	"kalan": ["Tahir bir an için nereye gittiğini unuttu.", "Sonra kim olduğunu.", "Duvar ılıktı. Yaslandı. Bu kez hiçbir şey olmadı.", "Kolları yoruldu. Yere değene kadar uzattı.", "Uzakta bir fener ışığı titredi. Yeni biri gelmişti.", "Tahir ona adını sormak istedi.", "Ağzı bir türlü kapanmadı."],
}
