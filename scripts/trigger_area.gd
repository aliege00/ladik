class_name StoryTrigger
extends Area3D

## Hikaye tetik alani: oyuncu iceri girince bir kez sinyal verir.
## Kullanim: configure(...) -> add_child().

signal activated(trigger_id: String)

@export var trigger_id := ""
@export var once := true

var fired := false
var player_inside := false
var _player: Node3D = null


func configure(id: String, box_size: Vector3, local_pos: Vector3, one_shot: bool = true) -> StoryTrigger:
	trigger_id = id
	once = one_shot
	name = "Trigger_%s" % id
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
	add_to_group("story_trigger")


func _is_player(body: Node) -> bool:
	return body is CharacterBody3D and body.has_method("set_move_input")


func _on_body_entered(body: Node) -> void:
	if not _is_player(body):
		return
	_player = body as Node3D
	player_inside = true
	if _can_fire():
		_fire()


func _on_body_exited(body: Node) -> void:
	if body != _player:
		return
	player_inside = false
	_player = null


func _can_fire() -> bool:
	return not fired or not once


func _fire() -> void:
	if not _can_fire():
		return
	fired = true
	activated.emit(trigger_id)


## Test veya sahne yeniden baslatma icin.
func force_fire() -> void:
	fired = false
	_fire()


func reset_trigger() -> void:
	fired = false
	if player_inside:
		call_deferred("_retrigger_if_inside")


func _retrigger_if_inside() -> void:
	if player_inside and _can_fire():
		_fire()
