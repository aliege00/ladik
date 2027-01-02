extends Node

## Hava durumunu uygular: sis (exponential, ufuk rengiyle aynı), gökyüzü,
## güneş, kar parçacıkları ve kamera far = 3 / fog_density kuralı.

@onready var world_env: WorldEnvironment = $"../WorldEnvironment"
@onready var sun: DirectionalLight3D = $"../Sun"
@onready var snow: GPUParticles3D = $"../Snow"
@onready var player: Node3D = $"../Player"
@onready var camera: Camera3D = $"../Player/CameraPivot/Camera3D"

var current_weather := GameConfig.START_WEATHER
var time_of_day := GameConfig.START_TIME
var _snow_amount := 0
var _pansiyon: Node = null
var _inside_cache := false
## Hikâye sahnesi kapalı bir mekândayken (minibüs içi) kar yağdırmamak için.
var snow_shelter := false


func _ready() -> void:
	_pansiyon = get_node_or_null("../Pansiyon")
	# Güneş/ay gölgesi: tek yönlü ışık, 1024 harita, düşük çözünürlük (mobil 30 FPS).
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = 1.2
	apply_weather(GameConfig.START_WEATHER)


func set_time_of_day(id: String) -> void:
	time_of_day = id
	apply_weather(current_weather)


func _process(_delta: float) -> void:
	# Kar kutusu oyuncuyu takip eder (parçacıklar dünyada kalır, kutu birlikte gider).
	snow.global_position = player.global_position + Vector3(0.0, GameConfig.SNOW_SPAWN_HEIGHT, 0.0)
	# Pansiyonun içinde kar yağmaz ve sis olmaz.
	var inside: bool = _pansiyon != null and _pansiyon.is_inside(player.global_position)
	snow.emitting = _snow_amount > 0 and not inside and not snow_shelter
	if inside != _inside_cache:
		_inside_cache = inside
		world_env.environment.fog_enabled = not inside


func apply_weather(id: String) -> void:
	var preset: Dictionary = GameConfig.WEATHER[id]
	var tp: Dictionary = GameConfig.TIME[time_of_day]
	current_weather = id

	var env := world_env.environment
	# Gökyüzü/ufuk: zaman dilimi ana renk, hava durumu hafifçe tonlar.
	var horizon: Color = (tp["sky_horizon"] as Color).lerp(preset["horizon_color"], 0.22)
	var sky_top: Color = (tp["sky_top"] as Color).lerp(preset["sky_top_color"], 0.18)
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon
	sky_mat.ground_bottom_color = (tp["ground"] as Color).darkened(0.12)

	# Sis: exponential, rengi ufuk rengiyle aynı. far = 3 / fog_density.
	var fog_density := 3.0 / float(preset["fog_far"])
	env.fog_enabled = not _inside_cache
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = fog_density
	env.fog_light_color = horizon
	env.fog_light_energy = 1.0
	env.fog_sky_affect = preset["fog_sky_affect"]
	env.fog_sun_scatter = 0.0
	env.ambient_light_color = tp["ambient_color"]
	env.ambient_light_energy = float(preset["ambient_energy"]) * float(tp["ambient_scale"])
	camera.far = 3.0 / fog_density

	# Güneş (Sabah) veya mavi ay ışığı (Akşam): alçak açı, gölge açık.
	sun.rotation_degrees = tp["sun_rotation"]
	sun.light_color = tp["sun_color"]
	sun.light_energy = float(preset["sun_energy"]) * float(tp["sun_energy_scale"])
	sun.shadow_enabled = true

	# Kar.
	var mat := snow.process_material as ParticleProcessMaterial
	var fall: float = preset["snow_fall_speed"]
	var wind: Vector3 = preset["snow_wind"]
	var lifetime := (GameConfig.SNOW_SPAWN_HEIGHT + 1.0) / fall
	# Sabit hız değil, sabit ivme kullanılır: ortalama hız istenen değere denk gelir.
	mat.gravity = Vector3(
		wind.x * 2.0 / lifetime,
		-2.0 * GameConfig.SNOW_SPAWN_HEIGHT / (lifetime * lifetime),
		wind.z * 2.0 / lifetime
	)
	mat.emission_box_extents = Vector3(GameConfig.SNOW_BOX_HALF, 0.4, GameConfig.SNOW_BOX_HALF)
	mat.scale_min = preset["snow_scale_min"]
	mat.scale_max = preset["snow_scale_max"]
	snow.lifetime = lifetime
	var amount: int = preset["snow_amount"]
	_snow_amount = amount
	snow.amount = amount
	snow.emitting = amount > 0
