class_name StoryInteraction
extends Area3D

## Hikaye etkilesim noktasi. Oyuncu alanin icindeyken etkilesim dugmesi gorunur.
## hold_seconds > 0 ise dugme basili tutulunca ilerler (Sahne 8 "Zorla").
## Kullanim: configure(...) -> add_child().

signal interacted(action_id: String)
signal hold_progress(progress: float)

@export var action_id := ""
@export var prompt := "Kullan"
@export var enabled := true
@export var hold_seconds := 0.0

var player_inside := false
var holding := false
var progress := 0.0
var _player: Node3D = null


func configure(id: String, prompt_text: String, box_size: Vector3, local_pos: Vector3,
		hold_time: float = 0.0, is_enabled: bool = true) -> StoryInteraction:
	action_id = id
	prompt = prompt_text
	hold_seconds = hold_time
	enabled = is_enabled
	name = "Interaction_%s" % id
	position = local_pos
	var shape := BoxShape3D.new()
	shape.size = box_size
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	cs.shape = shape
	add_child(cs)
	return self


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	add_to_group("story_interaction")


func _process(delta: float) -> void:
	if not holding:
		return
	if not can_interact():
		cancel_hold()
		return
	progress = minf(1.0, progress + delta / hold_seconds)
	hold_progress.emit(progress)
	if progress >= 1.0:
		holding = false
		progress = 0.0
		hold_progress.emit(0.0)
		activate_now()


func _is_player(body: Node) -> bool:
	return body is CharacterBody3D and body.has_method("set_move_input")


func _on_body_entered(body: Node) -> void:
	if not _is_player(body):
		return
	_player = body as Node3D
	player_inside = true


func _on_body_exited(body: Node) -> void:
	if body != _player:
		return
	player_inside = false
	_player = null
	cancel_hold()


func can_interact() -> bool:
	return enabled and player_inside


## Butona tek kisa basma: hold gerekiyorsa basili tutmayi baslatir.
func press() -> void:
	if not can_interact():
		return
	if hold_seconds > 0.0:
		begin_hold()
	else:
		activate_now()


func begin_hold() -> void:
	if not can_interact():
		return
	if hold_seconds <= 0.0:
		activate_now()
		return
	if holding:
		return
	holding = true
	progress = 0.0
	hold_progress.emit(0.0)


func cancel_hold() -> void:
	if not holding and progress <= 0.0:
		return
	holding = false
	progress = 0.0
	hold_progress.emit(0.0)


func end_hold() -> void:
	if holding:
		cancel_hold()


func activate_now() -> void:
	if not enabled:
		return
	interacted.emit(action_id)
