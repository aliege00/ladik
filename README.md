# Ladik

Samsun / Ladik'ta karlı kış hayatta kalma oyunu. Godot **4.8-stable**, GDScript, Mobile renderer, hedef 30 FPS, Android (yatay).

- Plan ve aşama durumu: [PLAN.md](PLAN.md)

## Şu anki durum: Aşama 1

Düz karlı zemin, birinci şahıs yürüme, dokunmatik joystick (sol yarı), sürükleyerek kamera (sağ yarı).

## Kontroller

| Girdi | Ne yapar |
|---|---|
| Sol yarıya parmak bas ve sürükle | Joystick: yürü (parmağını koyduğun yer joystick merkezi olur) |
| Sağ yarıya parmak bas ve sürükle | Kamerayı döndür |
| İki parmak aynı anda | Yürü + dön birlikte |
| PC'de fare | Sol tuş + sürükle: sol yarı joystick, sağ yarı kamera |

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
