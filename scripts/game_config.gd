class_name GameConfig
extends RefCounted

## Ladik - oyunun tüm ayarlanabilir değerleri tek bu dosyada.
## Buradaki sayıları değiştirip oyunu yeniden başlatmak yeterli.

# --- Genel ---
const TARGET_FPS := 30

# --- Oyuncu ---
const WALK_SPEED := 3.5          # m/s
const GRAVITY := 9.8
const PITCH_LIMIT := 1.4835      # yaklaşık 85 derece
const START_PITCH := -0.08
# Başlangıç: pansiyonun 1. katındaki yatakhane (PansiyonConfig.SPAWN_* bunu kullanır).
const SPAWN_POSITION := Vector3(-46.1, 3.22, 31.8)

# --- Dokunmatik kontroller ---
const STICK_RADIUS := 96.0        # görüntü alanı koordinatı (1280x720 taban)
const KNOB_RADIUS := 40.0
const STICK_DEAD_ZONE := 0.12
const STICK_MARGIN := 36.0
const TOUCH_LOOK_SENS := 0.0026   # radyan / gerçek ekran pikseli
const MOUSE_LOOK_SENS := 0.003    # radyan / görüntü alanı pikseli

# --- Hava durumu ---
# fog_far: sisin ufku kapattığı mesafe (metre).
# Kural: fog_density = 3 / fog_far ve kamera far = 3 / fog_density (= fog_far).
# fog_light_color her zaman horizon_color (ufuk rengi) olur.
const START_WEATHER := "snowy"
const WEATHER_ORDER := ["clear", "snowy", "blizzard"]
const WEATHER := {
	"clear": {
		"name": "Açık",
		"fog_far": 800.0,
		"fog_sky_affect": 0.6,
		"horizon_color": Color(0.80, 0.85, 0.90),
		"sky_top_color": Color(0.38, 0.50, 0.66),
		"sun_energy": 1.1,
		"ambient_energy": 1.0,
		"snow_amount": 300,
		"snow_scale_min": 0.6,
		"snow_scale_max": 1.1,
		"snow_fall_speed": 1.4,      # ortalama düşüş hızı, m/s
		"snow_wind": Vector3(0.3, 0.0, 0.1),  # ortalama yatay sürüklenme, m/s
		"heat_drain": 0.25,          # saniyede ısı kaybı
	},
	"snowy": {
		"name": "Karlı",
		"fog_far": 650.0,
		"fog_sky_affect": 0.8,
		"horizon_color": Color(0.74, 0.78, 0.83),
		"sky_top_color": Color(0.48, 0.54, 0.62),
		"sun_energy": 0.7,
		"ambient_energy": 0.85,
		"snow_amount": 424,
		"snow_scale_min": 0.7,
		"snow_scale_max": 1.3,
		"snow_fall_speed": 1.8,
		"snow_wind": Vector3(0.8, 0.0, 0.3),
		"heat_drain": 0.6,
	},
	"blizzard": {
		"name": "Tipi",
		"fog_far": 55.0,
		"fog_sky_affect": 1.0,
		"horizon_color": Color(0.60, 0.64, 0.70),
		"sky_top_color": Color(0.42, 0.46, 0.52),
		"sun_energy": 0.45,
		"ambient_energy": 0.75,
		"snow_amount": 600,
		"snow_scale_min": 0.8,
		"snow_scale_max": 1.6,
		"snow_fall_speed": 3.2,
		"snow_wind": Vector3(2.5, 0.0, 1.0),
		"heat_drain": 1.5,
	},
}

# --- Sabah / Akşam (Aşama C) ---
const START_TIME := "morning"
const TIME_ORDER := ["morning", "evening"]
const TIME := {
	"morning": {
		"name": "Sabah",
		"sun_rotation": Vector3(-30.0, 62.0, 0.0),   # alçak sabah güneşi
		"sun_color": Color(1.0, 0.93, 0.82),
		"sun_energy_scale": 1.0,
		"ambient_color": Color(0.76, 0.82, 0.90),
		"ambient_scale": 1.0,
		"sky_top": Color(0.40, 0.53, 0.70),
		"sky_horizon": Color(0.84, 0.86, 0.88),
		"ground": Color(0.72, 0.74, 0.78),
		"lamps_default": false,
	},
	"evening": {
		"name": "Akşam",
		"sun_rotation": Vector3(-24.0, -118.0, 0.0),  # alçak mavi ay ışığı
		"sun_color": Color(0.50, 0.67, 1.0),
		"sun_energy_scale": 0.95,
		"ambient_color": Color(0.30, 0.42, 0.68),
		"ambient_scale": 0.85,
		"sky_top": Color(0.035, 0.065, 0.15),
		"sky_horizon": Color(0.13, 0.21, 0.37),
		"ground": Color(0.08, 0.12, 0.21),
		"lamps_default": true,
	},
}

# --- Kar ---
const SNOW_BOX_HALF := 10.0      # kar kutusunun yarı genişliği (m)
const SNOW_SPAWN_HEIGHT := 9.0   # kutu oyuncunun kaç metre üstünde doğar

# --- Vücut ısısı ---
const HEAT_MAX := 100.0
const HEAT_START := 100.0
const HEAT_GAIN_NEAR_STOVE := 4.0  # yanan soba yanında saniyede kazanç
const INDOOR_HEAT_RECOVERY := 1.2  # pansiyon içinde saniyede yavaş dolum (ısı hiç düşmez)

# --- Kasaba (Aşama 3) ---
const AREA_HALF := 125.0              # 250 x 250 m Ladik alanı (binalar, yollar)
const BUILDING_DEFAULT_HEIGHT := 6.5 # OSM'de height/levels yoksa bina yüksekliği (m)
const BUILDING_BASE_SINK := 0.6      # duvarların zemine gömülen kısmı (m, eğim için)
const ROOF_GABLE_RATIO := 0.3        # beşik çatı yüksekliği = kısa kenar * oran
const ROOF_GABLE_MIN := 0.8
const ROOF_GABLE_MAX := 2.2
const ROAD_OFFSET := 0.07            # yolların zeminin üstüne kaydırılması (m)

# --- Soba ---
# Soba, doğuş yatağhanesinin içindedir (gerçek konum PansiyonConfig.STOVE_LOCAL).
const STOVE_POSITION := Vector3(-45.6, 3.22, 31.15)
const STOVE_INTERACT_RANGE := 3.2    # "Yak" düğmesi bu mesafede görünür (m)
const STOVE_WOOD_START := 3          # başlangıçtaki odun sayısı (Aşama 4'te envanter)
const STOVE_BURN_SECONDS_PER_WOOD := 45.0
const STOVE_MAX_FUEL_SECONDS := 135.0
const STOVE_LIGHT_ENERGY := 2.4
const STOVE_LIGHT_RANGE := 10.0
const STOVE_DOOR_EMISSION := 2.2
