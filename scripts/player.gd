extends CharacterBody3D

## Birinci şahıs oyuncu: düz zeminde yürür, kamera sağ/sol (yaw) ve yukarı/aşağı (pitch) döner.

@onready var camera_pivot: Node3D = $CameraPivot

var _move_input := Vector2.ZERO
var move_locked := false
var _pitch := GameConfig.START_PITCH
var spawn_position := GameConfig.SPAWN_POSITION
var spawn_yaw := 0.0


func _ready() -> void:
	camera_pivot.rotation.x = _pitch


## Doğuş noktası (pansiyon yatakhanesi) ve bakış yönü.
func set_spawn(pos: Vector3, yaw: float) -> void:
	spawn_position = pos
	spawn_yaw = yaw
	reset_pose()


## Joystick değeri: x = sağ/sol, y = aşağı(+)/yukarı(-), uzunluk 0..1.
func set_move_input(value: Vector2) -> void:
	_move_input = value.limit_length(1.0)


## Radyan cinsinden bakış farkı: x = sağa dönüş, y = aşağı bakış.
func add_look(delta_rad: Vector2) -> void:
	rotate_y(-delta_rad.x)
	_pitch = clampf(_pitch - delta_rad.y, -GameConfig.PITCH_LIMIT, GameConfig.PITCH_LIMIT)
	camera_pivot.rotation.x = _pitch


## Yeniden başlatmada başlangıç konumuna ve bakışına döner.
func reset_pose() -> void:
	global_position = spawn_position
	rotation = Vector3(0.0, spawn_yaw, 0.0)
	velocity = Vector3.ZERO
	_move_input = Vector2.ZERO
	_pitch = GameConfig.START_PITCH
	camera_pivot.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GameConfig.GRAVITY * delta

	# Kilitliyken (servis içi) yalnız bakılır, yürünmez.
	var input := Vector2.ZERO if move_locked else _move_input
	# Yön, kameranın baktığı yöne göre (oyuncunun kendi sağı/ilerisi).
	var direction := transform.basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	velocity.x = direction.x * GameConfig.WALK_SPEED
	velocity.z = direction.z * GameConfig.WALK_SPEED
	move_and_slide()
