# Ladik — Hayatta Kalma Oyunu · Plan

Samsun / Ladik, karlı kış. Godot 4, GDScript, Android (Mobile renderer), hedef 30 FPS.

> Durum: **Aşama 2 kodlandı — telefonda test ve onay bekleniyor.** (Aşama 1 kabul edildi.)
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
**Durum: kodlandı, headless test geçti, telefon testi bekliyor.**
- **Yapılan:**
  - **Tek ayar dosyası:** `scripts/game_config.gd` (`GameConfig`) — oyuncu hızı, dokunma hassasiyeti, hava ön ayarları, kar, ısı ve soba değerlerinin hepsi burada.
  - **Kar:** `GPUParticles3D` (`Snow`), oyuncuyu izleyen 20x20 m kutu (oyuncunun 9 m üstünde doğar). Kutu başına tane: **Açık 300, Karlı 424, Tipi 600**. Rüzgâr ve düşüş hızı hava durumuna göre değişir. Parçacıklar dünyada kalır (`local_coords=false`), kutu oyuncuyla birlikte hareket eder.
  - **Sis:** `Environment` fog, `FOG_MODE_EXPONENTIAL`; `fog_light_color` = gökyüzü ufuk rengi (`horizon_color`); `fog_density = 3 / fog_far` ve `camera.far = 3 / fog_density`. Açık: far 220 m, Karlı: 110 m, Tipi: 45 m. Gökyüzü üst rengi, güneş ve ortam ışığı da havaya göre değişir.
  - **Vücut ısısı:** `BodyHeat` düğümü, 0–100 arası, 100'de başlar. Saniyede kayıp: Açık 0.25, Karlı 0.6, Tipi 1.5. Yanan sobanın 3.2 m yakınında saniyede +4 (soba havadan bağımsız ısıtır). 0 olunca "Donarak öldün" ekranı ve "Yeniden Başla" düğmesi çıkar; joystick/kamera kapanır.
  - **Soba:** Basit şekillerden (gövde silindir, dört ayak, üst plaka, baca borusu, kapak). Yanarken: turuncu `OmniLight3D` (titreyen ışık, 10 m), alev parçacıkları (`Fire`), kapağın turuncu parıltısı (emission). `StaticBody3D` çarpışması var. Oyuncu 3.2 m yaklaşınca sağ altta "Yak" düğmesi görünür. Her basış 1 odun harcar (başlangıç 3 odun), soba 45 sn yanar; en fazla 135 sn yakıt birikir. Yakıt bitince söner. Ateş/ışık/parıltı kapanır.
  - **Arayüz:** Sol üstte FPS, "Vücut ısısı", "Odun / Soba" (yanıyor + kalan saniye). Sağ üstte hava düğmesi: Açık → Karlı → Tipi → Açık (test için). Ölüm ekranı.
  - **Dokunma:** Godot 4.8, `emulate_mouse_from_touch=false` iken de `InputEventScreenTouch`'u düğmelere (Button) iletiyor; düğmeleri Godot arayüzü işler. `TouchControls` dokunma bir düğmenin üstünde başlarsa joystick/kamera başlatmaz.
- **Doğrulama (Godot 4.8-stable headless, 55 kontrol geçti):** Karlı/Tipi/Açık sis yoğunluğu, `kamera far = 3/fog_density`, sis rengi = ufuk rengi, kar tanesi 300–600 ve aşağı düşüş, kar kutusunun oyuncuyu izlemesi; ısı kaybı (karlı −0.6, tipi −1.5, açık −0.25/sn), yanan soba yanında +4/sn; hava düğmesine dokunarak döngü; sobaya yaklaşınca "Yak" düğmesi, dokununca 1 odun ve 45 sn yanma, ateş/ışık/kapak parıltısı, yakıt bitince sönme, odun bitince düğmenin kapanması; ısı 0 → "Donarak öldün" ekranı, kontrollerin kapanması; "Yeniden Başla" → ısı 100, odun 3, soba sönük, oyuncu başlangıçta, hava Karlı; sonrasında joystick'in hâlâ yürütmesi.
- **Doğrulanamayanlar:** görüntü (ekran/GPU yok): karın, sisin, alevin, ışığın ve soba şekillerinin nasıl göründüğü; telefonda gerçek dokunma; telefonda FPS; APK derleme (bu ortamda dışa aktarma şablonları, JDK, Android SDK yok).
- **Telefonda test:** oyun açılır → kar yağar, hava Karlı, sağ üstte "Hava: Karlı" → "Hava" düğmesine bas: Tipi → sis çok artar, kar hızlanır, ısı hızlı düşer → tekrar bas: Açık → sis açılır, görüş uzar → soba ileride sağda (2, −3.5) → yanına yürü → sağ altta "Yak" çıkar → bas: odun 2 olur, soba yanar, ışık ve alev görünür, ısı artar → sobadan uzaklaş → ısı düşer → 45 sn sonra soba söner → odun bitene kadar Yak → odun 0 olunca Yak pasif → "Hava: Tipi" yapıp ısının 0 olmasını bekle → "Donarak öldün" → "Yeniden Başla" → her şey başa döner → sol üstte FPS ~30 mu.
- **Kabul:** kar ve sis üç hava durumunda da görünür ve tutarlı; ısı dışarıda düşer, tipide daha hızlı düşer, yanan soba yanında yükselir; ısı 0'da ölüm ekranı ve yeniden başlatma çalışır; soba odunla yanar, süresi bitince söner.

### Aşama 3 — 250 x 250 m gerçek Ladik alanı: arazi + OSM binaları
- **Yapılacak:** Ladik merkezinden 250x250 m kutu → Overpass'tan binalar, yollar, su, ağaç noktaları; Copernicus DEM'den yükseklik → arazi ağı; bina taban izleri kodla yükseltilir + çatı (beşik/düz) eklenir; `height` / `building:levels` etiketleri kullanılır, yoksa türüne göre makul yükseklik; yollar ve kar dokusu.
- **Telefonda test:** tanıdık Ladik binaları yerinde mi, arazi eğimi doğru mu, binaların çatısı var mı.
- **Kabul:** 30 FPS civarı, bina içine girilmiyor (çarpışma var), atıf menüde/README'de.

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
