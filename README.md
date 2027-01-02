# Ladik

Samsun / Ladik'ta karlı kış hayatta kalma oyunu. Godot **4.8-stable**, GDScript, Mobile renderer, hedef 30 FPS, Android (yatay).

- Plan ve aşama durumu: [PLAN.md](PLAN.md)

## Şu anki durum: Aşama 3

Arayüz pikselli kar/kış temalı: Pixelify Sans yazı tipi (SIL Open Font License, `assets/fonts/OFL.txt`), buz mavisi paneller, ısı çubuğu ve soğukta ekran kenarında don çerçevesi.

Ladik merkezinden 250 x 250 m gerçek alan: Copernicus DEM'den eğimli karlı arazi, OpenStreetMap binaları (taban izinden kodla yükseltilmiş, çatılı, çarpışmalı) ve yollar; birinci şahıs yürüme, dokunmatik joystick ve kamera; kar, sis (Açık / Karlı / Tipi), vücut ısısı, odunla yanan soba (bir binanın yanında) ve "Donarak öldün" ekranı.

Tüm oynanış değerleri tek dosyada: `scripts/game_config.gd`.

## Ladik alanı (Aşama 3)

- **Merkez:** 40.9135 K, 35.8950 D (Ladik, Samsun — ilçe merkezi). Kutu: 250 x 250 m (40.91238–40.91462 K, 35.89351–35.89649 D).
- **Binalar:** 51 (OpenStreetMap). Hepsinin türü `building=yes`, `height` veya `building:levels` etiketi yok → hepsine 6,5 m varsayılan yükseklik. 4 köşeli 42 bina beşik çatılı, diğer 9 bina düz çatılı.
- **Yollar:** 17 parça (Gaziler Cd., Anadolu Cd., Erdem/Leylak/Zambak/Orkide/Terminal/Yonca Sokak + isimsiz sokaklar).
- **Su:** 250 m kutu içinde OSM'de su yok (en yakın dere ~290 m doğuda).
- **Yükseklik:** Copernicus DEM GLO-30 (N40/E035). Merkez 916,3 m; alanda kuzey −6,8 m, güney +5,4 m (merkeze göre). Zemin ağı görüş için 500 x 500 m (aynı DEM), oynanabilir alan 250 x 250 m.
- **Başlangıç / soba:** başlangıç (-18, 6) Gaziler Cd. üzerinde; soba (-15, 2), merkeze en yakın binanın batı duvarının 2,55 m yanında.
- **Veriyi yeniden üretmek (isteğe bağlı):** `pip install --user --break-system-packages numpy tifffile imagecodecs` → `python3 tools/build_ladik_area.py` → `data/ladik_area.json` (OSM Overpass + Copernicus DEM indirir). Oyun internet istemez.

## Kontroller

## Kontroller

| Girdi | Ne yapar |
|---|---|
| Sol yarıya parmak bas ve sürükle | Joystick: yürü (parmağını koyduğun yer joystick merkezi olur) |
| Sağ yarıya parmak bas ve sürükle | Kamerayı döndür |
| İki parmak aynı anda | Yürü + dön birlikte |
| Sağ üstteki "Hava" düğmesi | Hava durumunu değiştirir: Açık → Karlı → Tipi |
| Sobanın yanında "Yak" düğmesi | 1 odun harcar, soba 45 saniye yanar |
| Sol alttaki yazı | Atıf: "© OpenStreetMap katkıcıları • Yükseklik: Copernicus DEM" |
| Ölüm ekranında "Yeniden Başla" | Isı, odun, soba ve konumu başlangıca döndürür |
| PC'de fare | Sol tuş + sürükle: sol yarı joystick, sağ yarı kamera; düğmeler normal tıklanır |

## Oyun kuralları (Aşama 2)

- **Vücut ısısı** 0–100 arası, 100'de başlar. Dışarıda düşer: Açık −0.25/sn, Karlı −0.6/sn, Tipi −1.5/sn.
- Pansiyonun içinde ısı hiç düşmez; yavaşça dolar (+1.2/sn). Yanan sobanın 3.2 m yakınında saniyede 4 artar.
- Isı yalnız dışarıda 0 olunca "Donarak öldün" ekranı çıkar; "Yeniden Başla" ile oyun başa döner. Pansiyon içinde donarak ölüm olmaz.
- **Soba:** başlangıçta 3 odun var. Her "Yak" 1 odun harcar; soba 45 saniye yanar (en fazla 135 saniye yakıt birikir). Soba doğuş yatağhanesinin içindedir.
- **Sis ve kamera:** `fog_density = 3 / fog_far` ve `kamera far = 3 / fog_density`. Açık 220 m, Karlı 110 m, Tipi 45 m görüş. Sis rengi gökyüzünün ufuk rengiyle aynıdır.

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

- Harita verileri (binalar, yollar, su): **© OpenStreetMap katkıcıları** (Open Database License — ODbL). Veri Overpass API ile 2026-12-31'de alındı. https://www.openstreetmap.org/copyright
- Yükseklik verileri: **Copernicus DEM GLO-30** (© Copernicus DEM; ESA/Airbus, AWS Open Data üzerinden: https://copernicus-dem-30m.s3.amazonaws.com).
- Atıf oyun içinde sol altta her zaman görünür.
- Google Maps verisi kullanılmaz.

## Pansiyon (3D model)

- Konum: dünya `(-48.9, 0.15, 34.0)`, 180° dönük; yerel koordinat: giriş (0, 0, 0), +z ileri, +x sağ.
- Doğuş: 1. kattaki ilk yatakhanede, sobanın yanında.
- Bütün ölçüler ve yerleşim: `scripts/pansiyon_config.gd`. Kurucu: `scripts/pansiyon.gd`; parçalar `pansiyon_parts.gd`, mobilya `pansiyon_furniture.gd`, materyal `pansiyon_materials.gd`, mesh yardımcıları `pansiyon_geometry.gd`.
- 3 katın krokisi: [docs/kroki.svg](docs/kroki.svg).
- Yemekhane kapısı z 38'de (koridorun kuzey ucu); etüt salonları 1. ve 2. katta koridorun doğusunda (z 34.8..67.7, bordo çift kapı); banyo ve tuvalet üst katlarda güney koridorun ucunda karşılıklı.
- Doku ve detaylar: karo zemin (kırmızı/gri), bej duvar fayansı, boyalı sıva, ahşap (dolap/kapı/masa), mermer merdiven, yatak kumaşı ve yeşil halı; kalorifer petekleri, pencere kasaları, kapı kolları, yatakhane numaraları (101–114, 201–214), bordo koridor dolapları, bölmeli kitaplıklar ve kitaplar, yastık/battaniye, duvar saatleri, yangın tüpleri, çöp kovaları, tavan lambaları, süpürgelikler; yemekhanede servis tezgâhı, tepsiler ve sürahiler.
- Dokular kodla üretilir (`tools/gen_pansiyon_textures.py` ve PBR için `tools/gen_pansiyon_pbr.py` → `assets/textures/pansiyon/*.png`), en fazla 512x512'dir ve CC0'dır; Godot içe aktarımında mipmap ve mobil VRAM sıkıştırması (ETC2/ASTC) açıktır. Yüzeylerde albedo + normal + roughness haritaları kullanılır (karo/fayans derzi, sıva, ahşap, mermer, damalı, tuğla, kar). Tekrarlanan mobilyalar MultiMesh, materyaller ortaktır; yeni gerçek ışık yoktur.
- Kapılar (56) ve pencereler (109) etkileşimlidir: menteşeli `AnimatableBody3D` kanatlar `PansiyonInteractable` ile döner, çarpışma da kanatla hareket eder. Kapılar kapalı başlar; yaklaşınca sağ altta çıkan "Kapıyı Aç/Kapat" veya "Pencereyi Aç/Kapat" düğmesiyle açılır/kapanır. Çift kapıların iki kanadı birlikte açılır. İç pervaz + denizlik, saçak ve süpürgelikler gerçek geometridir.
- Telefonda test: menüden başla → yatakhaneden çık → koridor → merdiven → zemin kat → yemekhane → geri dön → merdivenle 2. kata çık → etüt koridoru → banyo/tuvalet.
