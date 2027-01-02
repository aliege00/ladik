# Ladik — Hayatta Kalma Oyunu · Plan

Samsun / Ladik, karlı kış. Godot 4, GDScript, Android (Mobile renderer), hedef 30 FPS.

> Durum: **Aşama 3 kodlandı, arayüz pikselli kar/kış temasıyla yenilendi — telefonda test ve onay bekleniyor.** (Aşama 1 ve Aşama 2 kabul edildi.)
> Godot sürümü: **4.8-stable** (kullanıcının sürümü). API'ler 4.8-stable belgeleri ve motor kaynağından doğrulandı; proje 4.8-stable ile headless çalıştırıldı.
> Ekran yönü: **yatay**. Dağıtım: kod GitHub'da (depolama). Önce telefonda Godot editöründe açıp deneyeceksin; APK gerekirse PC'de Godot ile dışa aktarılacak (`export_presets.cfg` hazır).

---

## 1. Kurallar (her aşamada geçerli)

| Kural | Nasıl uygulanacak |
|---|---|
| Mobile renderer, GDScript, 30 FPS | `rendering_method="mobile"`, `Engine.max_fps = 30`, basit materyaller, gölge yok veya tek yönlü düşük çözünürlük. |
| Godot sürümü | Sürüm kullanıcıdan alınır. Kullanılan her sınıf/metot o sürümün resmî belgelerinden doğrulanır; sürüm farkı olan API kullanılmaz. |
| 3D model çizilmez | Binalar OSM taban izlerinden (footprint) kodla yükseltilir, çatı eklenir. Ağaç/eşya için lisansı uygun hazır paketler (CC0) kullanılır. |
| Harita verisi | OpenStreetMap (© OpenStreetMap katkıcıları) + yükseklik Copernicus DEM. Google Maps verisi yok. Kaynak oyun içinde ve README'de belirtilir. |
| MultiMesh | Her chunk kendi MultiMesh'ini kurar; chunk boşalınca MultiMesh silinir. |
| Chunk mesafeleri | Yükleme ve silme mesafesi farklı (ör. yükle 150 m, sil 200 m). |
| Sis + kamera | `far = 3 / fog_density`. Sis yoğunluğu bu kurala göre seçilir; yükleme mesafesi `far` değerinin altında kalır. |
| Kayıt | Önce geçici dosyaya yaz, sonra yeniden adlandır. Dosyada `version` alanı. Arka plana geçince (`NOTIFICATION_APPLICATION_PAUSED`) ve düzenli aralıklarla kaydet. |
| Dürüstlük | Bu ortamda çalıştırılamayan şey için "çalışıyor" denmez. APK derlenemezse bu açıkça söylenir. |
| Kopyalama yok | Başka oyunun modeli, sesi, arayüzü kullanılmaz. |

## 2. Teknik temel kararları

- **Proje yolu:** `project.godot` (kök dizin). Ana sahne: `res://scenes/main.tscn`.
- **Ekran:** yatay; `canvas_items` ölçekleme, 1280x720 referans, geniş ekranlara uyum.
- **Klasörler:** `scenes/`, `scripts/`, `resources/`, `data/`, `assets/`, `tools/` (harita verisi üreten Python betikleri), `docs/`.
- **Ladik merkez:** yaklaşık 41.083 K, 35.967 D. İlk iş bu koordinatı Nominatim ile doğrulamak.
- **Harita verisi çevrimdışı hazırlanır:** OSM (Overpass) ve Copernicus DEM verileri bu bilgisayarda `tools/` betikleriyle indirilip Godot kaynak dosyalarına (`.res` / `.bin`) dönüştürülür. Telefon oyun sırasında internet istemez.
- **Atıf:** Ana menüde ve README'de "© OpenStreetMap katkıcıları" + "Copernicus DEM" yazısı.
- **Hazır paket adayları (sonraki aşamalarda, lisans kontrol edilerek):**
  - Kenney — Survival Kit, Nature Kit (CC0): eşya, ağaç, çalı.
  - Quaternius — Stylized Nature / Survival (CC0): ağaç, kaya, odun.
  - Poly Haven — kaya, çam ağacı modelleri, gökyüzü HDRI (CC0).
  - ambientCG — kar, ahşap, taş, sıva dokuları (CC0).
  - Ses: Kenney Audio (CC0) veya kendi ürettiğimiz sesler.

## 3. Aşamalar

Her aşama sonunda: değişen dosyalar listesi, PLAN.md güncellemesi, telefonda adım adım test talimatı, onay bekleme.

### Aşama 1 — Düz zemin: yürüme + joystick + kamera + APK
**Durum: tamamlandı (kullanıcı onayı).**
- **Yapılan:** proje iskeleti (`project.godot`, Mobile renderer, 30 FPS, yatay, 1280x720 `canvas_items`/`expand`), 400x400 m karlı düz zemin (ızgara çizgili shader), `CharacterBody3D` birinci şahıs oyuncu (yürüme 3.5 m/s, yerçekimi, yerçekimi zeminle temas), sol yarıda dinamik dokunmatik joystick, sağ yarıda sürükleyerek kamera (çoklu dokunuş: iki parmak ayrı ayrı izlenir), PC'de fare ile test desteği, `export_presets.cfg` (Android, arm64-v8a).
- **Doğrulama (bu ortamda, Godot 4.8-stable headless):** ana sahne hatasız yüklendi; simüle edilmiş dokunuşlarla: joystick yukarı → oyuncu 1 saniyede 3.5 m ileri gitti; sağ yarıda sürükleme → yaw −0.26 rad (sağa dönüş) ve yukarı bakış; parmak kalkınca hareket durdu (0 m kayma); aşağı sürükleme → geri yürüme; fare ile aynı davranış. `Engine.max_fps = 30` doğrulandı.
- **Doğrulanamayanlar:** görüntü (bu ortamda ekran/GPU yok), gerçek telefonda dokunma ve FPS, APK derleme (bu ortamda Godot dışa aktarma şablonları, Java SDK ve Android SDK yok — dışa aktarma ayarları çalışıyor, preset tanınıyor).
- **Çıktı:** APK, PC'de Godot 4.8 ile dışa aktarılacak (adımlar README'de). Telefonda önce Godot Android editöründe açıp deneme.
- **Telefonda test:** projeyi aç → oyun açılır → sol yarıda parmağını bas, yukarı kaydır → yürü → sağ yarıda parmağını sürükle → kamera döner → iki parmağı birlikte dene → sol üstte FPS ~30 mu.
- **Kabul:** joystick parmakla birlikte hareket ediyor, bırakınca yürüme duruyor, kamera takılmıyor, FPS ~30.

### Aşama 2 — Kar, sis, vücut ısısı, soba
**Durum: tamamlandı (kullanıcı onayı).**
- **Yapılan:**
  - **Tek ayar dosyası:** `scripts/game_config.gd` (`GameConfig`) — oyuncu hızı, dokunma hassasiyeti, hava ön ayarları, kar, ısı ve soba değerlerinin hepsi burada.
  - **Kar:** `GPUParticles3D` (`Snow`), oyuncuyu izleyen 20x20 m kutu (oyuncunun 9 m üstünde doğar). Kutu başına tane: **Açık 300, Karlı 424, Tipi 600**. Rüzgâr ve düşüş hızı hava durumuna göre değişir. Parçacıklar dünyada kalır (`local_coords=false`), kutu oyuncuyla birlikte hareket eder.
  - **Sis:** `Environment` fog, `FOG_MODE_EXPONENTIAL`; `fog_light_color` = gökyüzü ufuk rengi (`horizon_color`); `fog_density = 3 / fog_far` ve `camera.far = 3 / fog_density`. Açık: far 220 m, Karlı: 110 m, Tipi: 45 m. Gökyüzü üst rengi, güneş ve ortam ışığı da havaya göre değişir.
  - **Vücut ısısı:** `BodyHeat` düğümü, 0–100 arası, 100'de başlar. Dışarıda saniyede kayıp: Açık 0.25, Karlı 0.6, Tipi 1.5. Pansiyon içinde ısı hiç düşmez; saniyede +1.2 dolar, yanan sobanın 3.2 m yakınında +4 dolar. 0 olunca yalnız dışarıda "Donarak öldün" ekranı ve "Yeniden Başla" düğmesi çıkar; joystick/kamera kapanır.
  - **Soba:** Basit şekillerden (gövde silindir, dört ayak, üst plaka, baca borusu, kapak). Yanarken: turuncu `OmniLight3D` (titreyen ışık, 10 m), alev parçacıkları (`Fire`), kapağın turuncu parıltısı (emission). `StaticBody3D` çarpışması var. Oyuncu 3.2 m yaklaşınca sağ altta "Yak" düğmesi görünür. Her basış 1 odun harcar (başlangıç 3 odun), soba 45 sn yanar; en fazla 135 sn yakıt birikir. Yakıt bitince söner. Ateş/ışık/parıltı kapanır.
  - **Arayüz:** Sol üstte FPS, "Vücut ısısı", "Odun / Soba" (yanıyor + kalan saniye). Sağ üstte hava düğmesi: Açık → Karlı → Tipi → Açık (test için). Ölüm ekranı.
  - **Dokunma:** Godot 4.8, `emulate_mouse_from_touch=false` iken de `InputEventScreenTouch`'u düğmelere (Button) iletiyor; düğmeleri Godot arayüzü işler. `TouchControls` dokunma bir düğmenin üstünde başlarsa joystick/kamera başlatmaz.
- **Doğrulama (Godot 4.8-stable headless, 55 kontrol geçti):** Karlı/Tipi/Açık sis yoğunluğu, `kamera far = 3/fog_density`, sis rengi = ufuk rengi, kar tanesi 300–600 ve aşağı düşüş, kar kutusunun oyuncuyu izlemesi; ısı kaybı (karlı −0.6, tipi −1.5, açık −0.25/sn), yanan soba yanında +4/sn; hava düğmesine dokunarak döngü; sobaya yaklaşınca "Yak" düğmesi, dokununca 1 odun ve 45 sn yanma, ateş/ışık/kapak parıltısı, yakıt bitince sönme, odun bitince düğmenin kapanması; ısı 0 → "Donarak öldün" ekranı, kontrollerin kapanması; "Yeniden Başla" → ısı 100, odun 3, soba sönük, oyuncu başlangıçta, hava Karlı; sonrasında joystick'in hâlâ yürütmesi.
- **Doğrulanamayanlar:** görüntü (ekran/GPU yok): karın, sisin, alevin, ışığın ve soba şekillerinin nasıl göründüğü; telefonda gerçek dokunma; telefonda FPS; APK derleme (bu ortamda dışa aktarma şablonları, JDK, Android SDK yok).
- **Telefonda test:** oyun açılır → kar yağar, hava Karlı, sağ üstte "Hava: Karlı" → "Hava" düğmesine bas: Tipi → sis çok artar, kar hızlanır, ısı hızlı düşer → tekrar bas: Açık → sis açılır, görüş uzar → soba ileride sağda (2, −3.5) → yanına yürü → sağ altta "Yak" çıkar → bas: odun 2 olur, soba yanar, ışık ve alev görünür, ısı artar → sobadan uzaklaş → ısı düşer → 45 sn sonra soba söner → odun bitene kadar Yak → odun 0 olunca Yak pasif → "Hava: Tipi" yapıp ısının 0 olmasını bekle → "Donarak öldün" → "Yeniden Başla" → her şey başa döner → sol üstte FPS ~30 mu.
- **Kabul:** kar ve sis üç hava durumunda da görünür ve tutarlı; ısı dışarıda düşer, tipide daha hızlı düşer, yanan soba yanında yükselir; ısı 0'da ölüm ekranı ve yeniden başlatma çalışır; soba odunla yanar, süresi bitince söner.

### Aşama 3 — 250 x 250 m gerçek Ladik alanı: arazi + OSM binaları
**Durum: kodlandı, headless test geçti (50 kontrol), telefon testi bekliyor.**
- **Seçilen alan:** merkez **40.9135 K, 35.8950 D** (Ladik, Samsun — ilçe merkezi; kaynak: Nominatim, "Ladik, Samsun"). 250 x 250 m kutu: 40.91238–40.91462 K, 35.89351–35.89649 D. Merkezde Ladik Otogarı (OSM 428469707) ve Gaziler Cd. / Anadolu Cd. var. Zemin yüksekliği merkezde **916,3 m** (Copernicus DEM).
- **Veri kaynakları (indirildi, uydurma yok):**
  - OpenStreetMap / Overpass API (2026-12-31): binalar (51 adet, taban izleri), yollar (17 yol parçası: Gaziler Cd., Anadolu Cd., Erdem/Leylak/Zambak/Orkide/Terminal/Yonca Sokak ve isimsiz sokaklar).
  - Copernicus DEM GLO-30, kutu N40 / E035 (`Copernicus_DSM_COG_10_N40_00_E035_00_DEM.tif`): 1" (~23–30 m) yükseklik ızgarası.
  - **OSM'de eksik olanlar:** hiçbir binada `height` veya `building:levels` etiketi yok ve hepsinin türü `building=yes` (ayrıntısız). Bu yüzden tüm binalara varsayılan **6,5 m** yükseklik uygulanır (`GameConfig.BUILDING_DEFAULT_HEIGHT`). 250 m kutuda OSM'de **su yok** (en yakın dere ~290 m doğuda); veri dosyasında `water` boş.
- **Yapılan:**
  - `tools/build_ladik_area.py`: Overpass + Copernicus DEM indirir (veya önbellekten okur) → `data/ladik_area.json` (71 KB): merkez, atıf, 500 x 500 m zemin yükseklik ızgarası (5 m adım, 101x101; oynanabilir alan 250 x 250 m, dıştaki 125 m sadece ufuk için aynı DEM'den), 51 bina taban izi, 17 yol.
  - `scripts/terrain.gd`: DEM'den zemin ağı (`ArrayMesh`, karlı beyaz) + `HeightMapShape3D` çarpışması (5 m ölçek) + `height_at(x, z)`.
  - `scripts/town.gd`: binalar OSM taban izinden kodla yükseltilir; 4 köşeli 42 bina **beşik çatı** (karla kaplı, mahya uzun kenara paralel), diğer 9 bina **düz çatı**; duvarlar 6 renk arasında değişir; her binaya dışbükey prizma çarpışması (`StaticBody3D` + `ConvexPolygonShape3D`); yollar arazi yüksekliğine +0,07 m serilir (genişlik: ikincil 7 m, üçüncül 6 m, sokak 5 m). Binalar tek ağ (2 çizim çağrısı), yollar tek ağ → mobil için az çizim.
  - **Soba** merkeze en yakın binanın (OSM 1166117764) batı duvarının 2,55 m yanına taşındı: **(-15, 2)**, başlangıç noktası **(-18, 6)** (Gaziler Cd. üzerinde). Başlangıçta soba 5 m uzakta (etkileşim menzili 3,2 m), yürüyüp yaklaşınca "Yak" çıkar.
  - **Atıf:** ekranın sol altında her zaman görünen "© OpenStreetMap katkıcıları • Yükseklik: Copernicus DEM" yazısı (`UI/AttributionLabel`, metin veri dosyasından gelir). README'de de var.
  - Kar, sis, hava döngüsü, vücut ısısı, soba, ölüm ve yeniden başlama aynen çalışır (test edildi). Çalışma dalı artık **main** (PR açılmıyor). `asama-2` etiketi Aşama 2 sonu commit'ine (91858cb) kondu.
- **Doğrulama (Godot 4.8-stable headless, 50 kontrol geçti):** merkez/ızgarа; 51 bina, 17 yol; zemin ağı 500x500 m ve eğimli (güney +5,4 m, kuzey −6,8 m); zemin çarpışması `height_at` ile uyumlu (fark 0,000 m); bina duvarına ve çatısına ışın çarpıyor (duvar x=−12,48; çatı y=6,14); bina/yol/çatı ağları; 51 çarpışma gövdesi; oyuncu zeminde duruyor; soba zeminde, bina içinde değil, duvara 2,55 m; atıf yazısı; Tipi sis/far/renk; kar kutusu takibi; tipide ısı −1,5/sn; "Yak" düğmesi, 1 odun, 45 sn yanma, ateş/ışık/parıltı; soba yanında +4/sn; sönme; donma ekranı; "Yeniden Başla" sıfırlama; arazide yürüme (2,62 m / 0,75 sn).
- **Doğrulanamayanlar:** görüntü (bu ortamda ekran/GPU yok): arazinin, binaların, çatıların, yolların nasıl göründüğü; binanın içine yürüyerek girilemediği (yalnız ışın testi var); telefonda gerçek dokunma; telefonda FPS; APK derleme. 4 köşeli olmayan binaların düz çatı triangülasyonu yalnız çarpışma/örnek testleriyle doğrulandı, görsel olarak bakılmadı.
- **Telefonda test:** oyun açılır → başlangıçta bir cadde üzerindesin, sağ önünde bir binanın yanında soba → etrafta binalar, çatılar (karla kaplı), yollar görünür → binaların içinden geçmeye çalış → geçemezsin → zeminde hafif eğim var (kuzeye doğru iner) → bir binanın köşesinde çökme/eğrilik var mı bak → sobanın yanına yürü, "Yak" → ateş/ışık çalışıyor → "Hava" düğmesiyle Karlı/Tipi/Açık → sis, kar, ısı bozulmamış → sol altta atıf yazısı görünür → sol üstte FPS ~30 mu.
- **Kabul:** binalar OSM taban izlerine oturuyor, çatılar var, bina içine girilmiyor, soba bir binanın yanında, atıf yazısı ekranda, kar/sis/ısı/soba çalışıyor, FPS ~30.

### Aşama 4 — Açlık, susuzluk, envanter, kayıt
- **Yapılacak:** açlık ve susuzluk değerleri, eşya toplama (odun, yiyecek, su), envanter arayüzü, soba yakıtı envanterden; kayıt sistemi: `user://ladik_save.json`, geçici dosyaya yaz → yeniden adlandır, `version` alanı, arka plana geçince kaydet, açılışta yükle.
- **Telefonda test:** eşya topla → envanterde gör → uygulamayı arka plana at → geri dön → tekrar aç → oyun kaldığı yerden devam ediyor.
- **Kabul:** kayıt dosyası bozulmadan okunuyor; eski sürüm kaydı reddedilmiyor (sürüm alanı kontrol edilir).

### Aşama 5 — Ana menü, ses, chunk streaming, harita büyütme
- **Yapılacak:** ana menü (Başla / Devam / Ayarlar / Atıf), ses (rüzgâr, kar, ayak sesi, soba; aç/kapat), 50x50 m chunk'lar, her chunk kendi MultiMesh'i (ağaç, kaya, ot), yükleme/silme mesafeleri farklı, 250x250 m alan büyütülür (hedef: Ladik merkez çevresinde en az 750x750 m, veri boyutuna göre).
- **Telefonda test:** menüden başla → etrafta yürü → uzaklaşınca yeni alan yükleniyor → geri dönünce eski alan silinip yeniden yükleniyor → FPS düşmüyor.
- **Kabul:** chunk sınırında takılma yok, bellek şişmiyor, silme mesafesi yükleme mesafesinden büyük.

## 4. Çalışma şekli

1. Her seferinde tek aşama yazılır, sonunda durulur.
2. Test talimatı: telefonda ne yapılacağı + editörde tıklanacak yerler adım adım.
3. Onay gelmeden sonraki aşamaya geçilmez.
4. Değişen dosyalar her aşama sonunda listelenir; bu dosya güncellenir.
5. APK derleme bu ortamda mümkün değilse, aynı aşama için Godot editöründen dışa aktarma adımları yazılır.

## 5. Karar günlüğü

| Tarih | Karar |
|---|---|
| 2026-12-31 | PLAN.md oluşturuldu. Godot sürümü, APK yolu ve ekran yönü soruldu. |
| 2026-12-31 | Cevaplar: Godot **4.8-stable**, ekran **yatay**, APK PC'de editörden dışa aktarılacak; önce telefonda Godot editöründe denenecek; GitHub depolama. |
| 2026-12-31 | Aşama 1 kodlandı. Kamera birinci şahıs. Dokunmatik giriş `InputEventScreenTouch/Drag` ile index bazlı; `emulate_mouse_from_touch` kapatıldı (PC faresini test için ayrıca işliyoruz). Kamera bakışı `screen_relative` ile çözünürlükten bağımsız. |
| 2026-12-31 | Aşama 1 kullanıcı tarafından kabul edildi; Aşama 2'ye geçildi. |
| 2026-12-31 | Aşama 2 kodlandı. Tüm değerler `scripts/game_config.gd` içinde. Hava ön ayarları: Açık (far 220 m, −0.25 ısı/sn, 300 kar), Karlı (far 110 m, −0.6 ısı/sn, 424 kar), Tipi (far 45 m, −1.5 ısı/sn, 600 kar). Sis yoğunluğu `3 / far` ile hesaplanır; sis rengi = ufuk rengi. Vücut ısısı 0–100; başlangıç 100. Soba: 3 odun, odun başına 45 sn, en fazla 135 sn; 3.2 m yakınında "Yak" görünür; yanarken +4 ısı/sn. Düğmeler Godot `Button`; Godot 4.8 dokunmayı `emulate_mouse_from_touch=false` iken de düğmelere ilettiği için `TouchControls` yalnızca düğme üstündeki dokunmayı yok sayar (çift tetiklenmeyi önler). |
| 2026-12-31 | Aşama 2 kabul edildi. PR #1 içeriği doğrudan `main`'e fast-forward push edildi (ff044fa..91858cb); bundan sonra PR açılmadan `main`'e push edilir. `asama-2` etiketi 91858cb'ye kondu. |
| 2026-12-31 | Aşama 3 merkezi **40.9135 K, 35.8950 D** seçildi (Nominatim "Ladik, Samsun"; Overpass ile 250 m kutuda 44–58 bina, 17 yol parçası, otogar ve ana caddeler). 250 m kutuda OSM'de su yok (en yakın dere ~290 m doğuda) → su verisi boş; uydurma su eklenmedi. |
| 2026-12-31 | Arazi ağı görüş için 500 x 500 m (aynı Copernicus DEM, 5 m adım, 101x101); oynanabilir yapı/yol alanı 250 x 250 m. Zemin çarpışması `HeightMapShape3D`; 5 m aralık için düğüm (5,5,5) ölçekli ve veri 5'e bölünmüş (GodotPhysics3D heightmap'te eşit ölçek ister). Çarpışma ışın testiyle `height_at` ile aynı bulundu. |
| 2026-12-31 | OSM'de tüm binalar `building=yes`, `height`/`building:levels` yok → varsayılan 6,5 m yükseklik (`GameConfig.BUILDING_DEFAULT_HEIGHT`). 4 köşeli binalar beşik çatı, diğerleri düz çatı; çatılar karla kaplı beyaz. Soba (-15, 2): merkeze en yakın binanın batı duvarının 2,55 m yanı. Başlangıç (-18, 6), Gaziler Cd. üzerinde. |
| 2026-12-31 | Arayüz yenilendi (Aşama 3 içinde): piksel yazı tipi Pixelify Sans (SIL OFL, `assets/fonts/`), koyu buz mavisi paneller, kalın köşesiz çerçeve ve sert gölge (`scripts/ui_theme.gd`). HUD tek panelde (FPS, 20 parçalı ısı çubuğu `scripts/pixel_bar.gd`, yazılar); ısı 50'nin altına inince ekran kenarında pikselli don çerçevesi (`scripts/frost_frame.gd`); joystick pikselli bloklardan (kar taneli düğme); ölüm ekranı panel içinde. Arayüz sözleşmesi: `UI/HUD/FPSLabel`, `UI/HUD/HeatBar`, `UI/HUD/HeatLabel`, `UI/HUD/StoveLabel`, `UI/WeatherButton`, `UI/UseStoveButton`, `UI/DeathOverlay/DeathPanel/RestartButton`. Tema `main.gd` içinde `UI` altındaki tüm Control'lere uygulanır. |
| 2027-01-01 | Pansiyon 3D modeli (Aşama 4) eklendi: `scripts/pansiyon*.gd` (ayarlar tek dosya `pansiyon_config.gd`), dünya konumu (-48.9, 0.15, 34.0), 180° dönük. Zemin kat: giriş holü (gökyüzü tavan) + solda 6 oda, lavabo (solda ayakkabı dolabı), merdiven + kapalı bodrum merdiveni, yemekhane (24 masa × 8 = 192 sandalye, 2 uzun masa, 2 ekmek ambarı, kapalı otomatik mutfak kapısı). 1. ve 2. kat aynı kodla: 7+7 yatakhane (kat başına 80 yatak, toplam 160), her odada 8 dolap + soyunma kabini + pencere, merdiven yanında 7 etüt salonu (16'şar yer) + 1 mescit, koridorun ucunda karşılıklı banyo ve tuvalet. Görünürlük: yalnız bulunduğun kat + 42 m içindeki bölge; çarpışma kat kat kutu + merdivende eğimli rampa; mobilyalar MultiMesh; ışık yok (parlak yüzey). Doğuş 1. kattaki ilk yatakhane; kar yağmaz. Kroki: `docs/kroki.svg`. |
| 2027-01-01 | Pansiyon bakım/güzelleştirme: ısı içeride hiç düşmez (+1.2/sn dolum, yanan soba yanında +4/sn); dışarıdaki kayıp aynı. Kodla üretilmiş 512x512 dokular (`tools/gen_pansiyon_textures.py` → `assets/textures/pansiyon/*.png`; mipmap + ETC2/ASTC VRAM sıkıştırma): kırmızı/gri karo, bej fayans, boyalı sıva, ahşap, mermer, kumaş, yeşil halı, damalı kaplama, gökyüzü. Yeni detaylar: pencere kasaları ve denizlik, tüm kapılarda kollar (üst kat kasa yüksekliği düzeltildi), 28 oda numarası, 61 kalorifer peteği, 15 bordo koridor dolabı, 36 bölmeli kitaplık + kitaplar, yastık/battaniye, 3 duvar saati, 3 yangın tüpü, 4 çöp kovası, yeni tavan armatürleri, 191 süpürgelik parçası; yemekhanede 4 modüllü servis tezgâhı + cam siperlik, 40 tepsi, 26 sürahi. Yerleşim değişmedi; yeni gerçek ışık yok; tekrarlananlar MultiMesh. Headless test: ısı senaryoları, sayılar, MultiMesh, doku/mipmap, ışık yok, koridor yolu açık (0 hata). |
| 2027-01-01 | Pansiyon telefonda bildirilen hatalar düzeltildi: koridor 3.6 m, yatakhane/etüt 7x7 m (bina 6+merdiven+5 oda dizilimi, dünya (-45.9, 2.2, 43.0)); merdivenler baştan: her katta 2 kol × 10 basamak (0.16×0.30, 1.6 m) + yarım sahanlık, döşeme boşluğu, kesintisiz üçgen yüzey rampa, yan/orta/üst korkuluklar; bodrum 4 basamak + kilitli demir kapı + korkuluk; çalışan dış giriş kapısı ve 8 basamaklı rampa; pencereler duvarda gerçek boşluk + saydam cam (üst üste binmiş boşluklu duvar parçaları düzeltildi); tüm kapılarda kasa; yatakhanede yataklar yan duvarlara dik (3+3, 0.9 m aralık), 8 dolap kapı duvarında 4+4, pencere köşesinde perdeli kabin; içeride sis kapalı, karlı havada fog_density 0.008 / kamera far 375; içeride ısı düşmez. Gerçek CharacterBody3D ile tüm merdiven çıkış/inme, kenar korkulukları, bodrum kapısı, oda kapısı ve çıkış kapısı test edildi (0 hata). |
| 2027-01-02 | Aşama A (pansiyon hataları): Pansiyon alanına binen OSM binası #17 kent üretiminden çıkarıldı (çıkış, giriş ve ek blok artık tıkalı değil); görünürlük içeride bütün katları ve bölgeleri görünür/çarpışmalı tutacak şekilde değiştirildi (merdivende ve üst katta alt/komşu kat kaybolmuyor). Gerçek CharacterBody3D (r0.35, h1.7) ile 77 kapı/geçiş testi, merdiven çıkış/inme, bodrum kilitli kapı, korkuluk/boşluk engelleri ve doğuş odasından dışarı uçtan uca çıkış testi: 80 OK, 0 hata. |
| 2027-01-02 | Aşama B (pansiyon etkileşim, PBR, gerçek detay): 56 kapı ve 109 pencere `AnimatableBody3D` kanat + `PansiyonInteractable` ile menteşeden dönüyor; kapılar kapalı başlar, ekranın sağ altındaki "Kapıyı Aç/Kapat" veya "Pencereyi Aç/Kapat" düğmesiyle açılır/kapanır (çift kapılarda iki kanat birlikte). Görsel ve çarpışma aynı kanatta hareket eder; açık kanatlar geçişi engellemez. Dış cephe tuğla, iç sıva, karo/fayans/ahşap/mermer/damalı/kar yüzeylerine `tools/gen_pansiyon_pbr.py` ile üretilen CC0 512x512 albedo + normal + roughness dokuları eklendi; arazi ve kent çatıları kar PBR kullanır. Gerçek geometri: 109 iç pervaz + denizlik, 8 saçak, süpürgelikler (210 parça; ek blok banyo/tuvalet dahil). Yatak/dolap/kabin düzeni korundu (168/224/28). Headless test: 165 etkileşimin tamamında kapalıyken ışın kendi kanadına çarpıyor, açıkken çarpışma merkezi >0.2 m hareket edip ışın geçiyor; 56 kapının tamamı açıkken gerçek `CharacterBody3D` ile oda kapıları, çift kapılar, giriş, ek blok, merdivenler ve doğuştan dışarı uçtan uca yürüme; UI düğmesi kapı/pencere metinleri; PBR doku boyutu ≤512 ve normal/roughness bağlantısı; 0 hata. |
