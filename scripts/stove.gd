extends Node3D

## Soba: odunla belirli süre yanar. Yanarken ateş parçacıkları, sıcak ışık
## ve kapak parıltısı açılır. Yakıt bitince söner.

@onready var fire: GPUParticles3D = $Fire
@onready var light: OmniLight3D = $Light
@onready var door: MeshInstance3D = $Door

var fuel_seconds := 0.0
var _time := 0.0


func _ready() -> void:
	light.omni_range = GameConfig.STOVE_LIGHT_RANGE
	reset()


func is_burning() -> bool:
	return fuel_seconds > 0.0


## Odun ekler. Soba zaten doluysa false döner (odun harcanmaz).
func add_fuel(seconds: float) -> bool:
	if fuel_seconds >= GameConfig.STOVE_MAX_FUEL_SECONDS:
		return false
	fuel_seconds = minf(fuel_seconds + seconds, GameConfig.STOVE_MAX_FUEL_SECONDS)
	fire.emitting = true
	light.visible = true
	_set_door_glow(true)
	return true


func reset() -> void:
	fuel_seconds = 0.0
	fire.emitting = false
	light.visible = false
	light.light_energy = 0.0
	_set_door_glow(false)


func _process(delta: float) -> void:
	if fuel_seconds <= 0.0:
		return
	fuel_seconds = maxf(fuel_seconds - delta, 0.0)
	if fuel_seconds <= 0.0:
		fire.emitting = false
		light.visible = false
		_set_door_glow(false)
		return
	_time += delta
	# Ateş titremesi: iki sinüsün toplamı.
	var flicker := 0.82 + 0.12 * sin(_time * 11.0) + 0.06 * sin(_time * 23.0 + 1.3)
	light.light_energy = GameConfig.STOVE_LIGHT_ENERGY * flicker


func _set_door_glow(on: bool) -> void:
	var mat := door.material_override as StandardMaterial3D
	if mat != null:
		mat.emission_energy_multiplier = GameConfig.STOVE_DOOR_EMISSION if on else 0.0
