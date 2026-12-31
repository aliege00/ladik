extends Node3D

## Ladik - Aşama 1: düz zeminde yürüme, dokunmatik joystick, kamera.

const TARGET_FPS := 30

@onready var player: CharacterBody3D = $Player
@onready var sun: DirectionalLight3D = $Sun
@onready var touch_controls: Control = $UI/TouchControls
@onready var fps_label: Label = $UI/FPSLabel
@onready var hint_label: Label = $UI/HintLabel

var _fps_timer := 0.0
var _hint_time := 8.0


func _ready() -> void:
	Engine.max_fps = TARGET_FPS
	# Kış güneşi: alçak açı, gölge kapalı (mobilde 30 FPS için).
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	touch_controls.move_changed.connect(player.set_move_input)
	touch_controls.look_changed.connect(player.add_look)


func _process(delta: float) -> void:
	_fps_timer += delta
	if _fps_timer >= 0.5:
		_fps_timer = 0.0
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if _hint_time > 0.0:
		_hint_time -= delta
		if _hint_time <= 0.0:
			hint_label.visible = false
