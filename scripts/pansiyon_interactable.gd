class_name PansiyonInteractable
extends Node3D

## Menteşeli kapı kanadı / pencere kanadı. Etkileşim düğmesi toggle() çağırır.
## Kanatlar AnimatableBody3D'dir: görsel ve çarpışma birlikte menteşe
## çevresinde döner. Böylece açıkken çarpışma da hareket eder.

var kind := "door"            # "door" | "window"
var title := ""
var is_open := false
var speed := 4.2              # rad/s (90 derece ~0.4 sn)
var center_local := Vector3.ZERO
## Test için kapı/pencere düzlemine dik ışın ekseni ve yarı uzunluğu.
var ray_axis := "x"
var ray_half := 0.7

var _leaves: Array[AnimatableBody3D] = []
var _open_angles: Array[float] = []
var _closed_angles: Array[float] = []


func add_leaf(pivot: AnimatableBody3D, open_angle: float, closed_angle: float = 0.0) -> void:
	add_child(pivot)
	pivot.sync_to_physics = false
	pivot.rotation.y = closed_angle
	_leaves.append(pivot)
	_open_angles.append(open_angle)
	_closed_angles.append(closed_angle)


func set_open(open: bool) -> void:
	is_open = open


func toggle() -> void:
	set_open(not is_open)


## Test / ışınlama için anında konum (animasyon beklemeden).
func snap(open: bool) -> void:
	set_open(open)
	for i in _leaves.size():
		_leaves[i].rotation.y = _open_angles[i] if open else _closed_angles[i]


func world_center() -> Vector3:
	return to_global(center_local)


func is_settled() -> bool:
	for i in _leaves.size():
		var target := _open_angles[i] if is_open else _closed_angles[i]
		if absf(_leaves[i].rotation.y - target) > 0.01:
			return false
	return true


func _physics_process(delta: float) -> void:
	var step := speed * delta
	for i in _leaves.size():
		var target := _open_angles[i] if is_open else _closed_angles[i]
		var leaf := _leaves[i]
		if not is_equal_approx(leaf.rotation.y, target):
			leaf.rotation.y = move_toward(leaf.rotation.y, target, step)
