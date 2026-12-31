# Ladik

Samsun / Ladik'ta karlı kış hayatta kalma oyunu. Godot **4.8-stable**, GDScript, Mobile renderer, hedef 30 FPS, Android (yatay).

- Plan ve aşama durumu: [PLAN.md](PLAN.md)

## Şu anki durum: Aşama 2

Düz karlı zemin, birinci şahıs yürüme, dokunmatik joystick ve kamera; kar, sis (Açık / Karlı / Tipi), vücut ısısı, odunla yanan soba ve "Donarak öldün" ekranı.

Tüm oynanış değerleri tek dosyada: `scripts/game_config.gd`.

## Kontroller

| Girdi | Ne yapar |
|---|---|
| Sol yarıya parmak bas ve sürükle | Joystick: yürü (parmağını koyduğun yer joystick merkezi olur) |
| Sağ yarıya parmak bas ve sürükle | Kamerayı döndür |
| İki parmak aynı anda | Yürü + dön birlikte |
| Sağ üstteki "Hava" düğmesi | Hava durumunu değiştirir: Açık → Karlı → Tipi |
| Sobanın yanında "Yak" düğmesi | 1 odun harcar, soba 45 saniye yanar |
| Ölüm ekranında "Yeniden Başla" | Isı, odun, soba ve konumu başlangıca döndürür |
| PC'de fare | Sol tuş + sürükle: sol yarı joystick, sağ yarı kamera; düğmeler normal tıklanır |

## Oyun kuralları (Aşama 2)

- **Vücut ısısı** 0–100 arası, 100'de başlar. Dışarıda düşer: Açık −0.25/sn, Karlı −0.6/sn, Tipi −1.5/sn.
- Yanan sobanın 3.2 m yakınında ısı saniyede 4 artar.
- Isı 0 olunca "Donarak öldün" ekranı çıkar; "Yeniden Başla" ile oyun başa döner.
- **Soba:** başlangıçta 3 odun var. Her "Yak" 1 odun harcar; soba 45 saniye yanar (en fazla 135 saniye yakıt birikir). Soba başlangıçta oyuncunun sağ ilerisindedir (2 m sağ, 3.5 m ileri).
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

- Harita: © OpenStreetMap katkıcıları (ODbL) — Aşama 3'te eklenecek.
- Yükseklik: Copernicus DEM — Aşama 3'te eklenecek.
- Google Maps verisi kullanılmaz.
