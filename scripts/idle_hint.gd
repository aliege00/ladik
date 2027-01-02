class_name IdleHint
extends Node

## 60 sn takilma ipucu: oyuncu hareketsiz kalirsa ses ipucu verir.
## Gorsel gorev oku yoktur; ipucu yalniz ses ve sahne mantigidir.

signal hint_due(hint_id: String)

const DEFAULT_TIMEOUT := 60.0
const MOVE_EPSILON := 0.12

var timeout := DEFAULT_TIMEOUT
var hint_id := "hint"
var play_own_sound := true
var repeat_hint := true
var active := false
var paused := false
var elapsed := 0.0
var hints_played := 0

var _player: Node3D = null
var _last_pos := Vector3.ZERO


func start(player: Node3D, new_hint_id: String = "hint") -> void:
	_player = player
	hint_id = new_hint_id
	active = true
	paused = false
	hints_played = 0
	reset_timer()


func stop() -> void:
	active = false
	paused = false
	elapsed = 0.0
	_player = null


func reset_timer() -> void:
	elapsed = 0.0
	if _player != null and is_instance_valid(_player):
		_last_pos = _player.global_position


func _process(delta: float) -> void:
	if not active or paused:
		return
	if _player != null and is_instance_valid(_player):
		var pos: Vector3 = _player.global_position
		if pos.distance_to(_last_pos) > MOVE_EPSILON:
			_last_pos = pos
			elapsed = 0.0
			return
	elapsed += delta
	if elapsed < timeout:
		return
	elapsed = 0.0
	hints_played += 1
	if play_own_sound:
		SoundManager.play_2d(hint_id)
	hint_due.emit(hint_id)
	if not repeat_hint:
		active = false
