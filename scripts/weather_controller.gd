extends Node

## Hava durumunu uygular: sis (exponential, ufuk rengiyle aynı), gökyüzü,
## güneş, kar parçacıkları ve kamera far = 3 / fog_density kuralı.

@onready var world_env: WorldEnvironment = $"../WorldEnvironment"
@onready var sun: DirectionalLight3D = $"../Sun"
@onready var snow: GPUParticles3D = $"../Snow"
@onready var player: Node3D = $"../Player"
@onready var camera: Camera3D = $"../Player/CameraPivot/Camera3D"

var current_weather := GameConfig.START_WEATHER
var _snow_amount := 0
var _pansiyon: Node = null
var _inside_cache := false


func _ready() -> void:
	_pansiyon = get_node_or_null("../Pansiyon")
	apply_weather(GameConfig.START_WEATHER)


func _process(_delta: float) -> void:
	# Kar kutusu oyuncuyu takip eder (parçacıklar dünyada kalır, kutu birlikte gider).
	snow.global_position = player.global_position + Vector3(0.0, GameConfig.SNOW_SPAWN_HEIGHT, 0.0)
	# Pansiyonun içinde kar yağmaz ve sis olmaz.
	var inside: bool = _pansiyon != null and _pansiyon.is_inside(player.global_position)
	snow.emitting = _snow_amount > 0 and not inside
	if inside != _inside_cache:
		_inside_cache = inside
		world_env.environment.fog_enabled = not inside


func apply_weather(id: String) -> void:
	var preset: Dictionary = GameConfig.WEATHER[id]
	current_weather = id

	var env := world_env.environment
	var horizon: Color = preset["horizon_color"]
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	sky_mat.sky_top_color = preset["sky_top_color"]
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon
	sky_mat.ground_bottom_color = horizon.darkened(0.12)

	# Sis: exponential, rengi ufuk rengiyle aynı. far = 3 / fog_density.
	var fog_density := 3.0 / float(preset["fog_far"])
	env.fog_enabled = not _inside_cache
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = fog_density
	env.fog_light_color = horizon
	env.fog_light_energy = 1.0
	env.fog_sky_affect = preset["fog_sky_affect"]
	env.fog_sun_scatter = 0.0
	env.ambient_light_energy = preset["ambient_energy"]
	camera.far = 3.0 / fog_density

	sun.light_energy = preset["sun_energy"]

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
