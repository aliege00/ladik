# Ladik — Hayatta Kalma Oyunu · Plan

Samsun / Ladik, karlı kış. Godot 4, GDScript, Android (Mobile renderer), hedef 30 FPS.

> Durum: **Aşama 1 kodlandı — telefonda test ve onay bekleniyor.**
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
**Durum: kodlandı, headless test geçti, telefon testi bekliyor.**
- **Yapılan:** proje iskeleti (`project.godot`, Mobile renderer, 30 FPS, yatay, 1280x720 `canvas_items`/`expand`), 400x400 m karlı düz zemin (ızgara çizgili shader), `CharacterBody3D` birinci şahıs oyuncu (yürüme 3.5 m/s, yerçekimi, yerçekimi zeminle temas), sol yarıda dinamik dokunmatik joystick, sağ yarıda sürükleyerek kamera (çoklu dokunuş: iki parmak ayrı ayrı izlenir), PC'de fare ile test desteği, `export_presets.cfg` (Android, arm64-v8a).
- **Doğrulama (bu ortamda, Godot 4.8-stable headless):** ana sahne hatasız yüklendi; simüle edilmiş dokunuşlarla: joystick yukarı → oyuncu 1 saniyede 3.5 m ileri gitti; sağ yarıda sürükleme → yaw −0.26 rad (sağa dönüş) ve yukarı bakış; parmak kalkınca hareket durdu (0 m kayma); aşağı sürükleme → geri yürüme; fare ile aynı davranış. `Engine.max_fps = 30` doğrulandı.
- **Doğrulanamayanlar:** görüntü (bu ortamda ekran/GPU yok), gerçek telefonda dokunma ve FPS, APK derleme (bu ortamda Godot dışa aktarma şablonları, Java SDK ve Android SDK yok — dışa aktarma ayarları çalışıyor, preset tanınıyor).
- **Çıktı:** APK, PC'de Godot 4.8 ile dışa aktarılacak (adımlar README'de). Telefonda önce Godot Android editöründe açıp deneme.
- **Telefonda test:** projeyi aç → oyun açılır → sol yarıda parmağını bas, yukarı kaydır → yürü → sağ yarıda parmağını sürükle → kamera döner → iki parmağı birlikte dene → sol üstte FPS ~30 mu.
- **Kabul:** joystick parmakla birlikte hareket ediyor, bırakınca yürüme duruyor, kamera takılmıyor, FPS ~30.

### Aşama 2 — Kar, sis, vücut ısısı, soba
- **Yapılacak:** kar parçacıkları (düşük sayıda, GPUParticles3D), sis (`fog_density` ve `far = 3 / fog_density`), vücut ısısı değeri, soba (yakıt + sıcaklık alanı), arayüzde sıcaklık göstergesi.
- **Telefonda test:** kar yağıyor → sobadan uzaklaşınca ısı düşüyor → sobaya yaklaşınca ısı yükseliyor → sis ve ufuk görünümü tutarlı.
- **Kabul:** ısı 0'a inince yavaşlama/uyarı; soba yakıtı bitince ısıtma durur.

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
