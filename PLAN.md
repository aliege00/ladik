# Ladik — Hayatta Kalma Oyunu · Plan

Samsun / Ladik, karlı kış. Godot 4, GDScript, Android (Mobile renderer), hedef 30 FPS.

> Durum: **Aşama A, B, C kodlandı. Gün 1 hikaye sahneleri başladı: Sahne 0 (Sistemler) ve Sahne 1 (Servis) onaylandı; Sahne 2 (Yürüyüş) tamamlandı, onay bekliyor; Sahne 3-8 sırada.** (Aşama 1 ve Aşama 2 kabul edildi.)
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

### Aşama C — Çevre ve ışık: Akpınar Fen Lisesi yerleşkesi
**Durum: kodlandı, headless test geçti (68 kontrol), telefonda test bekliyor.**
- **Alan:** Akpınar Mah., Akpınar Fen Lisesi, Ladik. Merkez **40.93720 K, 35.90010 D** (MEB/Wikipedia/Google; Ladik merkezine 2,67 km). OSM'de okul adı etiketli değil; bina taban izleri ve yollar gerçek OSM (Overpass 2027-01-02), yükseklik Copernicus DEM GLO-30 (N40/E035). Veri: `tools/build_akpinar_area.py` → `data/akpinar_area.json`.
- **Veri:** 560 x 560 m oynanabilir alanda 47 OSM bina izi (Pansiyonla çakışan 1 tanesi çıkarıldı → **46 bina**), **13 yol**; binalarda yükseklik etiketi yok → 6,5 m varsayılan. Zemin 1200 x 1200 m (241 x 241, 5 m adım): r ≤ 320 m gerçek DEM, 320–420 m arası düz karlı çayıra yumuşar; r = 500–600 m'de dağ silüeti halkası (en yüksek sırt ~111 m).
- **Diğer binalar:** kalın duvar görünümü (sokel, 0,24 m derin pencere/kapı girintisi, kasa, denizlik), tümü eğimli çatı (39 beşik + 7 piramit), 85 baca, 232 saçak kenarı, 727 pencere, 46 kapı; içleri kapalı (46 dışbükey prizma çarpışma). Duvar/detay/çatı bina başına ayrı mesh.
- **Çevre:** 216 çam (MultiMesh, 3 çizim), giriş yolu 54 m + 2 kaldırım (en yakın OSM yoluna 0,00 m'de bağlanır), 2 x 4 = 8 dış lavabo (çarpışmalı), 8 lamba direği, 20 çit parçası (çarpışmalı).
- **Sabah / Akşam:** `GameConfig.TIME`; sağ üstte "Sabah/Akşam" düğmesi. Sabah alçak sıcak güneş (-30°, 62°); Akşam alçak mavi ay ışığı (-24°, -118°, renk 0.50/0.67/1.0), koyu mavi gökyüzü ve ortam ışığı; kar ve yollar görülecek kadar aydınlık. Sis kuralı `fog_density = 3/fog_far`, `kamera far = fog_far`; Açık 800 m, Karlı 650 m, Tipi 55 m.
- **Işık/gölge:** güneş/ay `DirectionalLight3D`, gölge açık, 1024 ortografik harita, 60 m mesafe; Pansiyon kabuğu ve kat zeminleri gölge üretir (açık pencereden ışık girer, kapalı kanat keser). 154 tavan + 8 direk lambası `LampManager` havuzuyla gerçek ışık verir; "Lambalar" düğmesi açar/kapatır, Akşam'da kendiliğinden açılır.
- **Mobile sınır:** havuzda aynı anda en fazla 6 Omni + 2 Spot lamba (soba ile en fazla 7 Omni), gölge yalnız en yakın 2 lambada. Pansiyon katları kat başına 3 bölge meshine ayrık (oda oda değil); kent binaları bina başına ayrık. Böylece mesh başına 8 Omni + 8 Spot sınırı aşılmaz.
- **Doğrulama (Godot 4.8-stable headless, 68 kontrol geçti, 0 hata):** veri merkezi/mesafe/atıf/47 bina/13 yol/DEM ızgarası; düz çayır (r=450 m'de y=0) ve dağ halkası; 46 bina, tüm çatılar eğimli, 85 baca, 727 pencere, 46 kapı, 232 saçak, bina başına 3 mesh ve kapalı iç çarpışma; 216 ağaç, 54,2 m yol + 2 kaldırım, 8 lavabo, 8 direk, 20 çit; lavabo ve çit gerçek `CharacterBody3D` ile engelledi; giriş yolu boyunca OSM yoluna kadar yürüme; Pansiyon düzeni 168/224/28 ve 56 kapı/109 pencere; başlangıç Sabah, lambalar kapalı; güneş gölgesi açık; kabuk 6 + kat 63 mesh gölge üretiyor; kapalı pencere ışını kesiyor, açık pencere geçiriyor; Akşam düğmesi mavi ay ışığı + koyu ortam + 6 Omni/2 gölge; Lambalar düğmesi aç/kapat; dışarıda 2 Spot + ≤2 Omni + 2 gölge; ışık sayımı ≤8 Omni/≤8 Spot; hava düğmesi Akşam'ı bozmuyor; Sabah'a dönüş; doğuşta oyuncu zeminde. Aşama B gerileme testi (165 etkileşim, 56 kapı, 4 merdiven yönü, uçtan uca çıkış) yeni alanda 0 hata.
- **Doğrulanamayanlar:** görüntü (ekran/GPU yok): sabah/akşam renkleri, ay ışığının yolu aydınlatma düzeyi, güneşin pencere gölgeleri, dağ silüetinin görünümü, ağaç/çit/lavabo/bina detaylarının görsel kalitesi; telefonda gerçek dokunma; telefonda FPS (30 FPS hedefi ölçülmedi); APK derleme. Pansiyon mesh'leri oda oda değil bölge bölge bölündü (ışık havuzu sınırı koruyor).
- **Telefonda test:** oyun açılır → Sabah başlar, sağ üstte "Sabah", "Lambalar: Kapalı" → "Akşam" düğmesine bas → gökyüzü koyu mavi, ay ışığı mavi, yollar ve kar görünür, lambalar yanar → "Lambalar" düğmesiyle söndür/aç → Pansiyon içinde tavan lambaları odayı aydınlatır; dışarıda en yakın direk lambaları yolu aydınlatır → Pansiyon kapı ve pencerelerini aç/kapat (menteşe + çarpışma) → dışarı çık, giriş yolu boyunca OSM yoluna yürü → kaldırım, çit, lavabolar, direkler, ağaçlı bahçe, uzakta düz karlı çayır ve dağ silüeti görünür → diğer binaların içine girmeye çalış, geçemezsin → Sabah'a dön, güneş ışığı pencereden içeri girsin, gölge düşsün → FPS ~30 mu.
- **Kabul:** Akpınar Fen Lisesi çevresi gerçek OSM/DEM verisiyle kurulu; bahçe, giriş yolu, lavabolar, kaldırım, direkler, çit, düz karlı çayır ve dağ silüeti görünür; diğer binalar kalın duvarlı, eğimli çatılı, bacalı, saçaklı, derin pencere/kapılı ve içlerine girilmez; Sabah/Akşam seçilebilir, Akşam mavi ay ışığı ve görünür yol; güneş/ay pencere boşluğundan içeri girer ve gölge düşürür; lambalar gerçek ışık verir ve açılıp kapanır; mesh başına 8 Omni/8 Spot sınırı korunur, lamba gölgesi en fazla 2 en yakın lambada; telefonda en az 30 FPS.

### Gün 1 — Sahne 0: Sistemler
**Durum: kodlandı, headless test geçti (62 kontrol), kullanıcı onayladı.**
- **Hikaye:** Okul adı **Yeşilpınar Fen Lisesi (kurgusal)**. İstek ve sıra: `docs/GUN1.md`. Sahneler sırayla yapılır; her sahneden sonra `main`e push edilir ve onay beklenir.
- **GameState** (`scripts/game_state.gd`, autoload): sahne numarası, gün, bayraklar; `set_flag/get_flag/has_flag/clear_flag`; JSON kayıt (`user://gun1_save.json`) yap/yükle/sil.
- **Tetik alanı** (`scripts/trigger_area.gd`): `StoryTrigger`, oyuncu girince bir kez sinyal verir.
- **Etkileşim** (`scripts/story_interaction.gd`): `StoryInteraction`, alan içindeyken etkileşim düğmesi; tek basma ve `hold_seconds` basılı tutma desteği.
- **Arayüz** (`scripts/story_ui.gd`): test menüsü (Sahne 0 açık, 1-8 "yakında" kilitli; sistem testleri); sahne başlığı, altyazı, telefon, etkileşim düğmesi ve ilerleme çubuğu. Serbest oyun HUD'u hikaye modunda gizlenir.
- **Altyazı** (`scripts/subtitle_manager.gd`): sıralı ve süreli satırlar.
- **Telefon** (`scripts/phone_ui.gd`): mesajlar (gönderilemiyor durumu), ağ/pil, foto galerisi.
- **Ses** (`scripts/sound_manager.gd`, autoload): 2D + 3D konumlu ses, döngü, katalog; 17 ses `tools/gen_gun1_audio.py` ile üretildi, **CC0 1.0** (`assets/audio/gun1/CREDITS.md`). `try_jumpscare` bayrakla en fazla 1 kez.
- **60 sn ipucu** (`scripts/idle_hint.gd`): hareketsizlikte ses ipucu; görev oku yok.
- **Sahne 0** (`scripts/story_director.gd`): Pansiyon giriş koridoru, Akşam + karlı + lambalar açık; test paspası tetiği, ayaklık etkileşimi (3D üç vuruş).
- **Doğrulama:** `.godot/test_gun1_s0.gd`: 62 kontrol, 0 hata (GameState kayıt, ses 2D/3D/döngü/tek korkutma, test menüsü, sahneden başlatma, yürüyerek tetik, etkileşim düğmesi, altyazı kuyruğu, telefon + galeri, kayıt/yükle/sil, 60 sn ipucu, serbest oyuna dönüş). Aşama C gerileme testi: 0 hata. Headless açılış temiz.
- **Doğrulanamayanlar:** seslerin kulakla dinlenmesi; telefon/altyazı/menünün telefonda görsel yerleşimi ve dokunma; 30 FPS; APK.
- **Kabul:** Sahne 0 sistemleri çalışır; test menüsünden başlatılır; 1-8 sıradaki adımlarda açılır.

### Gün 1 — Sahne 1: Servis
**Durum: kodlandı, headless test geçti (48 kontrol), kullanıcı onayladı.**
- **Kurulum** (`scripts/story_director.gd`): Sahne Pansiyon'dan uzakta, boşlukta (dünya y=140) kurulur: kar kaplı durak zemini, minibüs içi (koltuklar, direksiyon, gösterge, kayan sağ kapı, sıcak kabin ışığı, arka camda figür), durak tabelası. Akşam + karlı hava; minibüs içindeyken kar yağmaz (`Weather.snow_shelter`).
- **Yolculuk (12 sn)**: Oyuncu yalnızca etrafa bakar; yürüme kilitli (`player.move_locked = true`), bakış açık. Sesler: motor üğultusu (3D döngü), kısık radyo cızırtısı (3D döngü), her 1.7 sn silecek sesi. Altyazı: karlı akşam servisi + silecek/radyo.
- **Telefon**: `Anne — Vardın mı?`, durum `Gönderilemiyor`; ağ `SİNYAL YOK`, pil 41; durakta `phone_buzz`.
- **Durak**: Süre bitince motor kısılır, `van_door` çalar, sağ kapı 0.7 sn'de kayarak açılır, altyazı “Durak. Kapı açılıyor.” + telefon; yürüme açılır.
- **İniş**: Kapıdan çıkıp durak zeminine girince `scene1_exit` tetiği çalışır: servis 4.5 sn'de 46 m ileri gidip uzaklaşır, motor/radyo kısılıp durur; arka camda koyu bir figür (soluk yüz) oyuncuya bakar. Altyazı: “Servis uzaklaşıyor...” + “Arka camda biri sana bakıyor.”
- **Bayraklar**: `scene1_stopped`, `scene1_exited`, `scene1_figure_seen`. Test menüsünde `AVAILABLE_SCENES = [0, 1]`; Sahne 2-8 “yakında” kilitli. Sahne 1'den Sahne 0'a geçişte döngüler, kar kalkanı ve hareket kilidi temizlenir.
- **Doğrulama:** `.godot/test_gun1_s1.gd`: 48 kontrol, 0 hata (menü, başlatma, telefon mesajı, ses döngüleri, silecek, hareket kilidi + bakış, durakta kapı, yürüyerek çıkış, figür, servisin uzaklaşması, sahne değiştirme ve serbest oyuna dönüş). Sahne 0 testi ve Aşama C gerileme testi: 0 hata. Headless açılış temiz.
- **Doğrulanamayanlar:** Minibüs içinin, kapının, figürün ve durağın görsel görünümü; seslerin kulakla dinlenmesi; telefonda dokunma; 30 FPS; APK.
- **Telefonda test:** Test Menüsü → “Sahne 1 — Servis” → minibüs içindesin, kar yağmıyor → etrafa bak (yürüyemezsin) → motor, silecek, kısık radyo duyulur → sağ üst “Telefon” → Anne: “Vardın mı?” — “Gönderilemiyor” → ~12 sn sonra kapı sesi, kapı açılır → sağa yürüyüp kapıdan çık → servis uzaklaşır, arka camda biri var → altyazılar → Test Menüsü → “Sahneyi bitir” → serbest oyun geri gelir.
- **Kabul:** Sahne 1 test menüsünden başlar; oyuncu servis içinde yalnız bakabilir; motor/silecek/radyo sesleri; durakta kapı açılır; inince servis uzaklaşır ve arka camda figür görünür; telefonda Anne mesajı gönderilemiyor.

### Gün 1 — Sahne 2: Yürüyüş
**Durum: kodlandı, headless test geçti (55 kontrol), onay bekliyor.**
- **Kurulum** (`scripts/story_director.gd`): Pansiyon'dan uzakta, boşlukta (dünya y=160): kar kaplı zemin + sıkıştırılmış kar izi (okul yolu), çit direkleri, çamlar, okul binası ön yüzü (34 m genişlik; 12 yanan pencere, karanlık giriş), bahçe kapısı (iki sütun + kiriş) ve kirişe asılı sallanan lamba (`GateLampPivot`: gövde + `GateLampLight`, `sin(t·1.55)·0.32` salınım). Akşam + karlı; `snow_shelter=false`.
- **Yürüyüş**: Oyuncu yol başından (yerel z=+8) okul kapısına (z≈−50) yürür; yürüme açık. Yanan pencereler ve sallanan kapı lambası yön verir.
- **Yarı yol**: `scene2_halfway` tetiği (yerel z=−21): kilit pencerenin ışığı söner (kendi materyali; emission kapanır, renk karartılır), diğer 11 pencere yanar. Bayraklar `scene2_halfway`, `scene2_window_off`. Altyazı: “Yarı yolda bir pencerenin ışığı söndü.” + “Arkanda karda ayak sesleri.”
- **Arkada ayak sesi**: Yarı yoldan sonra her 1.15 sn oyuncunun 4.2 m arkasında (dünya +z) `footstep_snow` 3D sesi. Bayrak `scene2_steps_started`. Oyuncu geriye dönerse (ileri yönün +z ile nokta çarpımı > 0.55) ses durur (`scene2_steps_stopped`); ileri dönünce 1.2 sn sonra yeniden başlar.
- **Okul kapısı**: `scene2_gate` tetiği (yerel z=−48.5): ayak sesi kesilir, bayrak `scene2_reached_gate`; altyazı: “Okul kapısı. Yukarıda lamba sallanıyor. İçeriden kimse görünmüyor.”
- **Telefon**: Anne “Vardın mı?” — `Gönderilemiyor`; ağ `SİNYAL YOK`, pil 39. Test menüsünde `AVAILABLE_SCENES = [0, 1, 2]`; Sahne 3-8 “yakında” kilitli. Sahne değişince lamba, tetikler ve ayak sesi durumu temizlenir.
- **Doğrulama:** `.godot/test_gun1_s2.gd`: 55 kontrol, 0 hata (menü, başlatma, telefon, sallanan lamba, 12 yanan pencere, yarı yolda pencere sönmesi, arkada ayak sesi, dönünce durması, geri dönünce başlaması, kapı tetiği, sahne değiştirme, serbest oyuna dönüş). Sahne 0 (62), Sahne 1 (48) ve Aşama C (68) gerileme testleri: 0 hata. Headless açılış temiz.
- **Doğrulanamayanlar:** Yolun, okul ön yüzünün, pencerelerin, kapının ve sallanan lambanın görsel görünümü; ayak sesinin kulakla dinlenmesi; telefonda dokunma; 30 FPS; APK.
- **Telefonda test:** Test Menüsü → “Sahne 2 — Yürüyüş” → karlı yoldasın, ileride yanan pencereler ve sallanan kapı lambası → yürü → yarı yolda bir pencere kararır, arkadan karda ayak sesi gelir → geri dön (parmağını sağ yarıda çevir) → ses kesilir → ileri dön → ses yeniden başlar → kapıya yürü → altyazı → Test Menüsü → “Sahneyi bitir” → serbest oyun geri gelir.
- **Kabul:** Sahne 2 test menüsünden başlar; yanan pencereler ve sallanan kapı lambası yön verir; yarı yolda bir pencerenin ışığı söner; arkada ayak sesi duyulur ve dönünce durur.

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
| 2027-01-02 | Aşama C: alan Akpınar Fen Lisesi (40.93720, 35.90010; Ladik merkezine 2,67 km) olarak değiştirildi; OSM 47 bina/13 yol, Copernicus DEM 1200x1200 m; 46 bina (1 çakışan çıkarıldı) kalın duvar/eğimli çatı/baca/saçak/derin pencere-kapı ile bina başına ayrı mesh ve kapalı iç; 216 ağaç, 54 m giriş yolu + kaldırım, 8 lavabo, 8 direk, 20 çit; Sabah/Akşam, mavi ay ışığı, açık gölge, 154+8 lamba için 6 Omni + 2 Spot havuzu (en fazla 2 gölge); headless 68 kontrol + Aşama B 0 hata. Aralık verisi (Pansiyon mesh'leri bölge bölge, oda oda değil) ve görsel/FPS doğrulanamadı. |
| 2027-01-02 | Gün 1 başladı (Yeşilpınar Fen Lisesi, kurgusal): istek `docs/GUN1.md`; Sahne 0 sistemleri (GameState, StoryTrigger, StoryInteraction, SubtitleManager, PhoneUI, SoundManager CC0 + 17 üretilmiş ses, IdleHint 60 sn, StoryUI test menüsü) eklendi; test 62/0, Aşama C 0 hata; görsel/dokunma/ses dinleme/FPS doğrulanamadı. |
| 2027-01-02 | Sahne 0 kullanıcı onayladı. Sahne 1 (Servis): minibüs içi + durak boşlukta (y=140) kuruldu; yolculukta hareket kilidi (`player.move_locked`), motor/radyo döngüleri, silecek sesi, kapı kayması, çıkış tetiği, uzaklaşan servis ve arka cam figürü; telefon Anne mesajı gönderilemiyor. Test 48/0; Sahne 0 ve Aşama C 0 hata; görsel/ses/dokunma/FPS/APK doğrulanamadı. |
| 2027-01-02 | Sahne 1 kullanıcı onayladı. Sahne 2 (Yürüyüş): karlı okul yolu boşlukta (y=160), sallanan kapı lambası (döngü `sin(t·1.55)·0.32`), 12 yanan pencere; yarı yolda tetikle bir pencere söner; arkada `footstep_snow` (oyuncu 4.2 m gerisinde, 1.15 sn arayla); oyuncu +z yönüne dönünce (nokta > 0.55) ses durur, ileri dönünce 1.2 sn sonra başlar; kapı tetiği sahneyi bitirir. Test 55/0; S0 62, S1 48, Aşama C 68, hepsi 0 hata; görsel/ses/dokunma/FPS/APK doğrulanamadı. |
