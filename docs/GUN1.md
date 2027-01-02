# GÜN 1 — Yeşilpınar Fen Lisesi (kurgusal)

Kaynak istek (olduğu gibi kaydedildi):

> Bunu docs/GUN1.md dosyasına kaydet. Sahneleri SIRAYLA
> yap; her sahneden sonra main'e push et ve onay bekle.
> Okul adı: Yeşilpınar Fen Lisesi (kurgusal).
>
> SAHNE 0: Sistemler
> - GameState: sahne numarası, bayraklar, kayıt.
> - Tetik alanı, etkileşim düğmesi, altyazı, telefon
>   ekranı, ses yöneticisi (3D sesler, CC0).
>
> SAHNE 1: Servis (2-3 dk)
> - Akşam, hafif kar, minibüsün içi. Motor, silecek,
>   kısık radyo. Oyuncu yalnız etrafa bakabilir.
> - Durakta kapı açılır. İnince servis uzaklaşır; arka
>   camda biri oyuncuya bakar.
> - Telefon: "Anne: Vardın mı?" Gönderilemiyor.
>
> SAHNE 2: Yürüyüş (3 dk)
> - Yanan pencereler ve sallanan kapı lambası yön verir.
> - Yarı yolda bir pencerenin ışığı söner.
> - Arkada ayak sesi; dönünce durur.
>
> SAHNE 3: Giriş (4 dk)
> - Kapı ağır açılır. Ayakkabıyı dolaba koy.
> - Baran'ın ayakkabıları sırılsıklam.
>   Baran: "Ben sabahtan beri içerideyim."
> - Emre: "Servis 18.10'da gelir. Hep 18.10'da."
>   Duvar saati 17.40'ı gösterir.
> - Yusuf: "Yukarıdaki tuvalete sakın..." Zil çalar.
> - Kaymakamlık mesajı: 3 gün dışarı çıkma yasağı.
>   Kapı arkadan kilitlenir.
>
> SAHNE 4: Yemekhane (3 dk)
> - Tepsi al, otur. Masada dört tepsi, üç kişi var.
> - Çatal sesleri bir an tamamen kesilir, sonra döner.
>
> SAHNE 5: Üst kat (3 dk)
> - Kendi odanı ve yatağını bul, dolaba eşya koy.
> - Kilitli tuvaletin kolu denenebilir; açılmaz.
>
> SAHNE 6: Etüt (5 dk)
> - Sıraya otur. Saat sesi, sayfa hışırtısı.
> - Hoca kapıdan iki kez bakar; ikincisinde fazla uzun.
> - Telefonu açarsan hoca alır, sonra geri verir; bayrak:
>   yakalandı.
> - Hocadan tuvalet izni iste.
>
> SAHNE 7: Anomali (3 dk)
> - Damlama sesi. Koridor lambası sırayla söner.
> - Islak ayak izleri kilitli tuvalete gider, dönen iz
>   yok. İsteğe bağlı fotoğraf; galeriye kaydet.
> - Dönüşte Emre'nin sırası boş. Kimse fark etmez.
>
> SAHNE 8: Gece (5 dk)
> - Yat; ekran kararır. 03.10'da uyan.
> - Baran'ın yatağı boş. Yukarıdan üç vuruş sesi.
> - Kilitli tuvalet: "Zorla" veya "Geri dön".
> - Zorlarsan basılı tut; ses yükselir. Kitap ve kan
>   izi; vahşet gösterme. Arkada merdiven gıcırdar.
> - Geri dönersen sabah yastığında yırtık bir sayfa olur.
> - "1. Gün bitti".
>
> KURALLAR
> - Görev oku yok. Takılırsa 60 sn sonra ses ipucu.
> - Ani yüksek sesli korkutmayı en fazla 1 kez kullan.
> - Her sahne test menüsünden başlatılabilsin.

## Uygulama sırası

- [x] Sahne 0 — Sistemler (onaylandı)
- [x] Sahne 1 — Servis (onaylandı)
- [x] Sahne 2 — Yürüyüş (onay bekliyor)
- [ ] Sahne 3 — Giriş
- [ ] Sahne 4 — Yemekhane
- [ ] Sahne 5 — Üst kat
- [ ] Sahne 6 — Etüt
- [ ] Sahne 7 — Anomali
- [ ] Sahne 8 — Gece

Her sahne tamamlanınca `main` dalına push edilir ve onay beklenir.


## Uygulama notları

### Sahne 0 — Sistemler (tamamlandı, onaylandı)
- **GameState** (`scripts/game_state.gd`, autoload): `scene_id`, `day`, `flags`; `set_flag/get_flag/has_flag/clear_flag`; `save_game/load_game/has_save/delete_save` (JSON, `user://gun1_save.json`).
- **Tetik alanı** (`scripts/trigger_area.gd`): `StoryTrigger`, oyuncu içeri girince bir kez `activated(id)` sinyali verir.
- **Etkileşim düğmesi** (`scripts/story_interaction.gd` + `StoryUI`): yakında `StoryInteraction` alanı görünür; tek basma veya `hold_seconds` ile basılı tutma (Sahne 8 için hazır).
- **Altyazı** (`scripts/subtitle_manager.gd`): sıralı, süreli altyazı kuyruğu.
- **Telefon ekranı** (`scripts/phone_ui.gd`): mesajlar (gönderilemiyor durumu), ağ/pil, foto galerisi (Sahne 7 için), aç/kapat.
- **Ses yöneticisi** (`scripts/sound_manager.gd`, autoload): 2D ve 3D konumlu sesler, döngü sesleri, `try_jumpscare` en fazla 1 kez. 17 ses `tools/gen_gun1_audio.py` ile üretildi; lisans CC0 1.0 (`assets/audio/gun1/CREDITS.md`).
- **60 sn ipucu** (`scripts/idle_hint.gd`): oyuncu hareketsiz kalırsa ses ipucu; görev oku yok.
- **Test menüsü** (`scripts/story_ui.gd`): Üst ortadaki "Test Menüsü" düğmesi; Sahne 0 açılabilir, Sahne 1-8 şimdilik "yakında" kilitli. Sistem testleri: altyazı, telefon, 3D ses, kayıt yap/yükle/sil, sahneden çık.
- **Sahne 0 testi**: Pansiyon zemin kat giriş koridoru (Akşam, karlı, lambalar açık). Test paspasına yürüyünce tetik alanı çalışır; ayaklıktaki "Test düğmesi" etkileşimi 3D üç vuruş sesi çalar.
- **Doğrulama**: yeni test 62 kontrol / 0 hata; Aşama C gerileme testi 0 hata. Headless açılış hatasız.
- **Doğrulanamayanlar**: Seslerin kulakla dinlenmesi, telefon/altyazı/test menüsünün telefonda görsel yerleşimi ve dokunma, 30 FPS, APK.


### Sahne 1 — Servis (tamamlandı, onaylandı)
- **Kurulum**: Sahne Pansiyon'dan uzakta, boşlukta (dünya y=140) kurulur: kar kaplı durak zemini, minibüs içi (koltuklar, direksiyon, gösterge, kayan sağ kapı, tavan ışığı), durak tabelası. Akşam + karlı hava; minibüs içinde kar yağmaz (`Weather.snow_shelter`).
- **Yolculuk (12 sn)**: Oyuncu yalnızca etrafa bakar; yürüme kilitli (`player.move_locked`). Sesler: motor üğultusu (3D döngü), kısık radyo cızırtısı (3D döngü), her 1.7 sn silecek sesi. Altyazı: karlı akşam servisi + silecek/radyo.
- **Telefon**: `Anne — Vardın mı?` mesajı, durum `Gönderilemiyor`; ağ `SİNYAL YOK`, pil 41. Durakta telefon titrer (`phone_buzz`).
- **Durak**: Süre bitince motor kısılır, `van_door` sesi çalar, sağ kapı 0.7 sn'de kayarak açılır, altyazı: “Durak. Kapı açılıyor.” + telefon; yürüme açılır.
- **İniş**: Kapıdan çıkıp durak zeminine girince çıkış tetiği (`scene1_exit`) çalışır: servis 4.5 sn'de 46 m ileri gidip uzaklaşır, motor/radyo kısılıp durur; arka camda koyu bir figür (soluk yüz) oyuncuya bakar. Altyazı: “Servis uzaklaşıyor...” + “Arka camda biri sana bakıyor.”
- **Bayraklar**: `scene1_stopped`, `scene1_exited`, `scene1_figure_seen`.
- **Test menüsü**: `AVAILABLE_SCENES = [0, 1]`; Sahne 2-8 hâlâ “yakında” kilitli. Sahne 1'den Sahne 0'a geçişte döngüler, kar kalkanı ve hareket kilidi temizlenir.
- **Doğrulama**: `.godot/test_gun1_s1.gd`: 48 kontrol, 0 hata; Sahne 0 testi ve Aşama C gerileme testi 0 hata; headless açılış temiz.
- **Doğrulanamayanlar**: Minibüs içinin, kapının, figürün ve durağın görsel görünümü; seslerin kulakla dinlenmesi; telefon/dokunma; 30 FPS; APK.

Sonraki adım: Sahne 3 — Giriş.


### Sahne 2 — Yürüyüş (tamamlandı, onay bekliyor)
- **Kurulum**: Sahne Pansiyon'dan uzakta, boşlukta (dünya y=160) kurulur: kar kaplı zemin, sıkıştırılmış kar izi (okul yolu), çit direkleri ve çamlar; 34 m genişliğinde okul binası ön yüzü (12 yanan pencere, karanlık giriş), bahçe kapısı (iki sütun + kiriş) ve kirişe asılı sallanan lamba (gövde + turuncu ışık birlikte sallanır). Akşam + karlı hava; kar yağar (`snow_shelter=false`).
- **Yürüyüş**: Oyuncu yolun başından (dünya z=+8) okul kapısına doğru yürür (yürüme açık, ~58 m). Yanan pencereler ve sallanan kapı lambası yön verir. Altyazı: karlı okul yolu + ayak izleri.
- **Yarı yol**: Yol ortasındaki `scene2_halfway` tetiği geçilince bir pencerenin ışığı söner (kilit pencerenin ışıması kapanır, rengi karartılır; diğer 11 pencere yanmaya devam eder). Bayrak: `scene2_halfway`, `scene2_window_off`. Altyazı: “Yarı yolda bir pencerenin ışığı söndü.” + “Arkanda karda ayak sesleri.”
- **Arkada ayak sesi**: Yarı yoldan sonra her 1.15 sn oyuncunun 4.2 m arkasında `footstep_snow` (3D) çalar. Bayrak: `scene2_steps_started`. Oyuncu geriye (başlangıca, +z yönüne) dönünce ses durur (bayrak `scene2_steps_stopped`); tekrar ileri dönünce 1.2 sn sonra yeniden başlar.
- **Okul kapısı**: `scene2_gate` tetiğine varınca ayak sesi kesilir, bayrak `scene2_reached_gate`; altyazı: “Okul kapısı. Yukarıda lamba sallanıyor. İçeriden kimse görünmüyor.” (Sahne 3 girişi buradan başlayacak.)
- **Telefon**: `Anne — Vardın mı?`, durum `Gönderilemiyor`, ağ `SİNYAL YOK`, pil 39.
- **Test menüsü**: `AVAILABLE_SCENES = [0, 1, 2]`; Sahne 3-8 “yakında” kilitli. Sahne değişince lamba, tetikler ve ayak sesi durumu temizlenir.
- **Doğrulama**: `.godot/test_gun1_s2.gd`: 55 kontrol, 0 hata; Sahne 0 (62), Sahne 1 (48) ve Aşama C (68) gerileme testleri 0 hata; headless açılış temiz.
- **Doğrulanamayanlar**: Yolun, okul ön yüzünün, pencerelerin, kapının ve sallanan lambanın görsel görünümü; ayak sesinin kulakla dinlenmesi; telefon/dokunma; 30 FPS; APK.
