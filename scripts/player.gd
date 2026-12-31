extends CharacterBody3D

## Birinci şahıs oyuncu: düz zeminde yürür, kamera sağ/sol (yaw) ve yukarı/aşağı (pitch) döner.

const WALK_SPEED := 3.5
const GRAVITY := 9.8
const PITCH_LIMIT := 1.4835  # yaklaşık 85 derece
const START_PITCH := -0.08

@onready var camera_pivot: Node3D = $CameraPivot

var _move_input := Vector2.ZERO
var _pitch := START_PITCH


func _ready() -> void:
	camera_pivot.rotation.x = _pitch


## Joystick değeri: x = sağ/sol, y = aşağı(+)/yukarı(-), uzunluk 0..1.
func set_move_input(value: Vector2) -> void:
	_move_input = value.limit_length(1.0)


## Radyan cinsinden bakış farkı: x = sağa dönüş, y = aşağı bakış.
func add_look(delta_rad: Vector2) -> void:
	rotate_y(-delta_rad.x)
	_pitch = clampf(_pitch - delta_rad.y, -PITCH_LIMIT, PITCH_LIMIT)
	camera_pivot.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	# Yön, kameranın baktığı yöne göre (oyuncunun kendi sağı/ilerisi).
	var direction := transform.basis * Vector3(_move_input.x, 0.0, _move_input.y)
	direction.y = 0.0
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	move_and_slide()
