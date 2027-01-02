# Ladik

Samsun / Ladik'ta karlı kış hayatta kalma oyunu. Godot **4.8-stable**, GDScript, Mobile renderer, hedef 30 FPS, Android (yatay).

- Plan ve aşama durumu: [PLAN.md](PLAN.md)

## Şu anki durum: Aşama C + Gün 1 (Sahne 0–1 — Sistemler + Servis)

**Gün 1 / Yeşilpınar Fen Lisesi (kurgusal)** hikaye sahneleri başladı. Şu an **Sahne 0 — Sistemler** (GameState, tetik alanı, etkileşim düğmesi, altyazı, telefon, ses yöneticisi, 60 sn ipucu, test menüsü), **Sahne 1 — Servis** (karlı akşamda minibüs içi; motor, silecek, kısık radyo; durakta kapı açılır, servis uzaklaşır, arka camda bir figür; telefon: Anne "Vardın mı?" — gönderilemiyor) ve **Sahne 2 — Yürüyüş** (karlı okul yolu; yanan pencereler ve sallanan kapı lambası yön verir; yarı yolda bir pencere söner; arkada ayak sesi, dönünce durur) var. Oyun içinde üst ortadaki **"Test Menüsü"** düğmesiyle Sahne 0, 1 veya 2 başlatılır; Sahne 3-8 sırayla eklenecek. Ayrıntı: `docs/GUN1.md`.


Arayüz pikselli kar/kış temalı: Pixelify Sans yazı tipi (SIL Open Font License, `assets/fonts/OFL.txt`), buz mavisi paneller, ısı çubuğu ve soğukta ekran kenarında don çerçevesi.

**Akpınar Fen Lisesi yerleşkesi** (Ladik merkezine ~2,7 km): 560 x 560 m oynanabilir alanda 46 OSM binası (kalın duvar görünümü, eğimli çatı, baca, saçak, derin pencere/kapı, içi kapalı) ve 13 OSM yolu; 1200 x 1200 m Copernicus DEM arazi, düz karlı çayır ve dağ silüeti; ağaçlı bahçe, giriş yolu + kaldırım, dış lavabolar, lamba direkleri ve çit. **Sabah / Akşam** seçilebilir (akşam mavi ay ışığı); güneş/ay gölgesi pencere boşluklarından içeri girer; tavan ve direk lambaları gerçek ışık verir ve açılıp kapanır. Pansiyon içinde 3 kat, 28 yatakhane, 56 etkileşimli kapı, 109 etkileşimli pencere. Birinci şahıs yürüme, dokunmatik joystick ve kamera; kar, sis (Açık / Karlı / Tipi), vücut ısısı, odunla yanan soba ve "Donarak öldün" ekranı.

Tüm oynanış değerleri tek dosyada: `scripts/game_config.gd`.

## Ladik alanı (Aşama 3)

- **Merkez:** 40.9135 K, 35.8950 D (Ladik, Samsun — ilçe merkezi). Kutu: 250 x 250 m (40.91238–40.91462 K, 35.89351–35.89649 D).
- **Binalar:** 51 (OpenStreetMap). Hepsinin türü `building=yes`, `height` veya `building:levels` etiketi yok → hepsine 6,5 m varsayılan yükseklik. 4 köşeli 42 bina beşik çatılı, diğer 9 bina düz çatılı.
- **Yollar:** 17 parça (Gaziler Cd., Anadolu Cd., Erdem/Leylak/Zambak/Orkide/Terminal/Yonca Sokak + isimsiz sokaklar).
- **Su:** 250 m kutu içinde OSM'de su yok (en yakın dere ~290 m doğuda).
- **Yükseklik:** Copernicus DEM GLO-30 (N40/E035). Merkez 916,3 m; alanda kuzey −6,8 m, güney +5,4 m (merkeze göre). Zemin ağı görüş için 500 x 500 m (aynı DEM), oynanabilir alan 250 x 250 m.
- **Başlangıç / soba:** başlangıç (-18, 6) Gaziler Cd. üzerinde; soba (-15, 2), merkeze en yakın binanın batı duvarının 2,55 m yanında.
- **Veriyi yeniden üretmek (isteğe bağlı):** `pip install --user --break-system-packages numpy tifffile imagecodecs` → `python3 tools/build_ladik_area.py` → `data/ladik_area.json` (OSM Overpass + Copernicus DEM indirir). Oyun internet istemez.

## Akpınar Fen Lisesi alanı (Aşama C)

- **Merkez:** 40.93720 K, 35.90010 D (Akpınar Fen Lisesi; MEB/Wikipedia/Google konumu, Ladik merkezine 2,67 km). OSM'de okul adı etiketli değil; bina taban izleri ve yollar gerçek OSM verisidir (Overpass, 2027-01-02).
- **OSM verisi:** 560 x 560 m alanda 47 bina taban izi (Pansiyonla çakışan 1 tanesi çıkarıldı → 46 bina), 13 yol parçası. Binalarda `height` / `building:levels` etiketi yok → 6,5 m varsayılan yükseklik (uydurma yükseklik yazılmadı).
- **Binalar:** 39 beşik + 7 piramit (hepsi eğimli); 85 baca, 232 saçak kenarı, 727 derin girintili çerçeveli pencere, 46 derin girintili kapı. İçleri kapalıdır (dışbükey prizma çarpışma). Duvar/detay/çatı bina başına ayrı mesh.
- **Yükseklik:** Copernicus DEM GLO-30 (N40/E035). Zemin 1200 x 1200 m (241 x 241 ızgara, 5 m adım). Yerleşke içi (r ≤ 320 m) gerçek DEM; dışı 320–420 m arasında düz karlı çayıra yumuşar (y = 0). r = 500–600 m'de karla kaplı dağ silüeti halkası (en yüksek sırt ~111 m).
- **Çevre:** 216 çam (MultiMesh, 3 çizim çağrısı; yakındaki 16 ağaçta gövde çarpışması), Pansiyon girişinden en yakın OSM yoluna 54 m giriş yolu + iki yanda kaldırım, 2 bank x 4 = 8 dış lavabo (çarpışmalı), 8 lamba direği, giriş yolu boyunca 20 çit parçası (çarpışmalı).
- **Sabah / Akşam:** Sağ üstteki "Sabah/Akşam" düğmesi. Sabah: alçak sıcak güneş; Akşam: alçak mavi ay ışığı, koyu mavi gökyüzü/ortam ışığı, kar ve yollar görülecek kadar aydınlık. Sis kuralı `fog_density = 3 / fog_far`, `kamera far = fog_far` (Açık 800 m, Karlı 650 m, Tipi 55 m; karlı havada dağ silüeti görüş içinde).
- **Işık ve gölge:** Tek yönlü güneş/ay ışığı 1024'lük ortografik gölge haritası, 60 m gölge mesafesi; Pansiyon kabuğu ve kat zeminleri gölge üretir, açık pencereden ışık girer. "Lambalar" düğmesi gerçek ışıkları açar/kapatır (Akşam seçilince kendiliğinden açılır). İçeride 154 tavan lambası, dışarıda 8 direk lambası gerçek ışık kaynağıdır.
- **Mobile ışık sınırı:** Işık havuzu (`scripts/lamp_manager.gd`): aynı anda en fazla 6 Omni + 2 Spot lamba açık (soba Omni'si ile en fazla 7 Omni); gölge yalnız en yakın 2 lambada. Böylece her mesh'te 8 Omni + 8 Spot sınırı aşılmaz. Pansiyon katları kat başına 3 bölge (güney/orta/kuzey) meshine ayrılmıştır (oda oda değil); kent binaları bina başına ayrıdır.
- **Veriyi yeniden üretmek:** `python3 tools/build_akpinar_area.py` → `data/akpinar_area.json` (Overpass + Copernicus DEM indirir; önbellek: `--osm`, `--dem`). Oyun internet istemez. Eski Ladik merkezi verisi `data/ladik_area.json` ve `tools/build_ladik_area.py` duruyor ama yeni sahnede kullanılmıyor.

## Kontroller

## Kontroller

| Girdi | Ne yapar |
|---|---|
| Sol yarıya parmak bas ve sürükle | Joystick: yürü (parmağını koyduğun yer joystick merkezi olur) |
| Sağ yarıya parmak bas ve sürükle | Kamerayı döndür |
| İki parmak aynı anda | Yürü + dön birlikte |
| Sağ üstteki "Hava" düğmesi | Hava durumunu değiştirir: Açık → Karlı → Tipi |
| Sağ üstteki "Sabah/Akşam" düğmesi | Zamanı değiştirir; Akşam mavi ay ışığı ve lambalar açık başlar |
| Sağ üstteki "Lambalar" düğmesi | Gerçek tavan ve direk lambalarını açar/kapatır |
| Üst ortadaki "Test Menüsü" düğmesi | Gün 1 sahnelerini ve sistem testlerini açar (şu an Sahne 0 ve 1 açık) |
| Sahnede "Telefon" düğmesi | Telefon ekranını açar/kapatır |
| Sahnede sağ alttaki etkileşim düğmesi | Yakındaki tetik/etkileşim noktasını kullanır |
| Kapı/pencere yanında "Kapıyı/Pencereyi Aç/Kapat" | Menteşeli kapı/pencere kanadını açar/kapatır (çarpışma da döner) |
| Sobanın yanında "Yak" düğmesi | 1 odun harcar, soba 45 saniye yanar |
| Sol alttaki yazı | Atıf: "© OpenStreetMap katkıcıları • Yükseklik: Copernicus DEM" |
| Ölüm ekranında "Yeniden Başla" | Isı, odun, soba ve konumu başlangıca döndürür |
| PC'de fare | Sol tuş + sürükle: sol yarı joystick, sağ yarı kamera; düğmeler normal tıklanır |

## Oyun kuralları (Aşama 2)

- **Vücut ısısı** 0–100 arası, 100'de başlar. Dışarıda düşer: Açık −0.25/sn, Karlı −0.6/sn, Tipi −1.5/sn.
- Pansiyonun içinde ısı hiç düşmez; yavaşça dolar (+1.2/sn). Yanan sobanın 3.2 m yakınında saniyede 4 artar.
- Isı yalnız dışarıda 0 olunca "Donarak öldün" ekranı çıkar; "Yeniden Başla" ile oyun başa döner. Pansiyon içinde donarak ölüm olmaz.
- **Soba:** başlangıçta 3 odun var. Her "Yak" 1 odun harcar; soba 45 saniye yanar (en fazla 135 saniye yakıt birikir). Soba doğuş yatağhanesinin içindedir.
- **Sis ve kamera:** `fog_density = 3 / fog_far` ve `kamera far = 3 / fog_density`. Açık 800 m, Karlı 650 m, Tipi 55 m görüş. Sis rengi gökyüzünün ufuk rengiyle aynıdır.

## Projeyi açma

1. Godot 4.8-stable'ı aç.
2. **Import** → bu klasördeki `project.godot` dosyasını seç → **Import & Edit**.
3. **F5** (veya sağ üstteki ▶ Oynat) ile çalıştır.

## Android APK (PC'de dışa aktarma)

`export_presets.cfg` içinde "Android" preset'i hazır (arm64-v8a, yatay, internet izni yok). Dışa aktarmadan önce editörde bir kez gerekli:

1. **Editor → Manage Export Templates** → 4.8-stable şablonlarını indir.
2. **Editor → Editor Settings → Export → Android**: Java SDK (JDK 17), Android SDK (platform-tools + build-tools) yollarını gir; Debug Keystore'u oluştur.
3. **Project → Export → Android → Export Project** → `build/ladik.apk`.

## Veri kaynakları ve atıf

- Harita verileri (binalar, yollar, su): **© OpenStreetMap katkıcıları** (Open Database License — ODbL). Ladik merkezi verisi 2026-12-31'de, Akpınar Fen Lisesi verisi 2027-01-02'de Overpass API ile alındı. https://www.openstreetmap.org/copyright
- Yükseklik verileri: **Copernicus DEM GLO-30** (© Copernicus DEM; ESA/Airbus, AWS Open Data üzerinden: https://copernicus-dem-30m.s3.amazonaws.com).
- Atıf oyun içinde sol altta her zaman görünür.
- Google Maps verisi kullanılmaz.

## Pansiyon (3D model)

- Konum: dünya `(-45.9, 0.85, 43.0)`, 180° dönük (Akpınar yerleşkesinde, OSM binalarıyla çakışmayan yer); yerel koordinat: giriş (0, 0, 0), +z ileri, +x sağ.
- Doğuş: 1. kattaki ilk yatakhanede, sobanın yanında.
- Bütün ölçüler ve yerleşim: `scripts/pansiyon_config.gd`. Kurucu: `scripts/pansiyon.gd`; parçalar `pansiyon_parts.gd`, mobilya `pansiyon_furniture.gd`, materyal `pansiyon_materials.gd`, mesh yardımcıları `pansiyon_geometry.gd`.
- 3 katın krokisi: [docs/kroki.svg](docs/kroki.svg).
- Yemekhane kapısı z 38'de (koridorun kuzey ucu); etüt salonları 1. ve 2. katta koridorun doğusunda (z 34.8..67.7, bordo çift kapı); banyo ve tuvalet üst katlarda güney koridorun ucunda karşılıklı.
- Doku ve detaylar: dış cephe tuğla, karo zemin (kırmızı/gri), bej duvar fayansı, boyalı sıva, ahşap (dolap/kapı/masa), mermer merdiven, yatak kumaşı ve yeşil halı; kalorifer petekleri, pencere kasaları, kapı kolları, yatakhane numaraları (101–114, 201–214), bordo koridor dolapları, bölmeli kitaplıklar ve kitaplar, yastık/battaniye, duvar saatleri, yangın tüpleri, çöp kovaları, tavan lambaları, süpürgelikler; yemekhanede servis tezgâhı, tepsiler ve sürahiler.
- Dokular kodla üretilir (`tools/gen_pansiyon_textures.py` ve PBR için `tools/gen_pansiyon_pbr.py` → `assets/textures/pansiyon/*.png`), en fazla 512x512'dir ve CC0'dır; Godot içe aktarımında mipmap ve mobil VRAM sıkıştırması (ETC2/ASTC) açıktır. Yüzeylerde albedo + normal + roughness haritaları kullanılır (karo/fayans derzi, sıva, ahşap, mermer, damalı, tuğla, kar). Tekrarlanan mobilyalar MultiMesh, materyaller ortaktır. Aşama C ile tavan ve direk lambaları gerçek ışık verir (ışık havuzu sınırlı).
- Kapılar (56) ve pencereler (109) etkileşimlidir: menteşeli `AnimatableBody3D` kanatlar `PansiyonInteractable` ile döner, çarpışma da kanatla hareket eder. Kapılar kapalı başlar; yaklaşınca sağ altta çıkan "Kapıyı Aç/Kapat" veya "Pencereyi Aç/Kapat" düğmesiyle açılır/kapanır. Çift kapıların iki kanadı birlikte açılır. İç pervaz + denizlik, saçak ve süpürgelikler gerçek geometridir.
- Telefonda test: oyun açılır → Akşam'a bas → gökyüzü koyu mavi, ay ışığı mavi, lambalar yanar → Lambalar düğmesiyle söndür/aç → Pansiyon'dan çık → giriş yolu, kaldırım, çit, lavabolar, direkler, bahçe ağaçları, uzakta düz karlı çayır ve dağ silüeti görünür → diğer binaların içine girmeye çalış, geçemezsin → Sabah'a bas → güneş ışığı pencereden içeri girer, gölge düşer → sol üstte FPS ~30 mu.
