extends Control

## Dokunmatik kontroller:
## - Sol yarı: parmağını koyduğun yer joystick merkezi olur -> yürüme.
## - Sağ yarı: parmağı sürükle -> kamera döner.
## - Düğmeler (tap_buttons): dokunmayı Godot arayüzü (Button) işler.
##   Dokunma bir düğmenin üstünde başlarsa joystick/kamera başlamaz.
## İki parmak aynı anda çalışır (her parmak kendi index'i ile izlenir).
## PC'de test için: sol fare tuşu = joystick / kamera; düğmeler normal tıklanır.

signal move_changed(value: Vector2)
signal look_changed(delta_rad: Vector2)

const NO_POINTER := -2
const MOUSE_POINTER := -1

const STICK_RADIUS := GameConfig.STICK_RADIUS
const KNOB_RADIUS := GameConfig.KNOB_RADIUS
const STICK_DEAD_ZONE := GameConfig.STICK_DEAD_ZONE
const STICK_MARGIN := GameConfig.STICK_MARGIN
const TOUCH_LOOK_SENS := GameConfig.TOUCH_LOOK_SENS
const MOUSE_LOOK_SENS := GameConfig.MOUSE_LOOK_SENS

## Dokunulabilir düğmeler. Main doldurur. Görünen ve devre dışı olmayan düğmeler tıklanır.
var tap_buttons: Array = []
## false iken joystick ve kamera kapalıdır (ölüm ekranı).
var controls_enabled := true

var _move_pointer := NO_POINTER
var _look_pointer := NO_POINTER
var _stick_center := Vector2.ZERO
var _stick_value := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	# Uygulama arka plana geçince veya odak kaybolunca takılı kalmasın.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_all()


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		_release_all()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		# Düğmeye dokunma: joystick/kamera başlatma; düğmeyi Godot arayüzü kendisi işler.
		if event.pressed and _button_at(event.position) != null:
			return
		if not controls_enabled:
			return
		_pointer_down(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		if not controls_enabled:
			return
		_pointer_drag(event.index, event.position, event.screen_relative * TOUCH_LOOK_SENS)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Fareyle düğmeye tıklamayı Godot arayüzü kendisi işler.
		if event.pressed and _button_at(event.position) != null:
			return
		if not controls_enabled:
			return
		_pointer_down(MOUSE_POINTER, event.position, event.pressed)
	elif event is InputEventMouseMotion:
		if not controls_enabled:
			return
		if _move_pointer == MOUSE_POINTER or _look_pointer == MOUSE_POINTER:
			_pointer_drag(MOUSE_POINTER, event.position, event.relative * MOUSE_LOOK_SENS)


## Ekran koordinatındaki görünen düğmeyi bulur.
func _button_at(pos: Vector2) -> Control:
	for control in tap_buttons:
		if control != null and control.is_visible_in_tree() and control.get_global_rect().has_point(pos):
			return control
	return null


func _pointer_down(id: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var view_size := get_viewport_rect().size
		if _move_pointer == NO_POINTER and pos.x < view_size.x * 0.5:
			_move_pointer = id
			_stick_center = pos
			_update_stick(pos)
		elif _look_pointer == NO_POINTER:
			_look_pointer = id
	else:
		if id == _move_pointer:
			_move_pointer = NO_POINTER
			_stick_value = Vector2.ZERO
			move_changed.emit(_stick_value)
			queue_redraw()
		elif id == _look_pointer:
			_look_pointer = NO_POINTER


func _pointer_drag(id: int, pos: Vector2, look_delta_rad: Vector2) -> void:
	if id == _move_pointer:
		_update_stick(pos)
	elif id == _look_pointer:
		look_changed.emit(look_delta_rad)


func _update_stick(pos: Vector2) -> void:
	var offset := (pos - _stick_center).limit_length(STICK_RADIUS)
	var raw := offset / STICK_RADIUS
	var magnitude := raw.length()
	if magnitude < STICK_DEAD_ZONE:
		_stick_value = Vector2.ZERO
	else:
		_stick_value = raw / magnitude * ((magnitude - STICK_DEAD_ZONE) / (1.0 - STICK_DEAD_ZONE))
	move_changed.emit(_stick_value)
	queue_redraw()


func _release_all() -> void:
	var had_move := _move_pointer != NO_POINTER
	_move_pointer = NO_POINTER
	_look_pointer = NO_POINTER
	_stick_value = Vector2.ZERO
	if had_move:
		move_changed.emit(_stick_value)
	queue_redraw()


func _draw() -> void:
	var view_size := get_viewport_rect().size
	var resting_center := Vector2(STICK_MARGIN + STICK_RADIUS, view_size.y - STICK_MARGIN - STICK_RADIUS)
	if _move_pointer != NO_POINTER:
		_draw_stick(_stick_center, 0.9)
	elif controls_enabled:
		_draw_stick(resting_center, 0.35)


func _draw_stick(center: Vector2, alpha: float) -> void:
	draw_circle(center, STICK_RADIUS, Color(0.05, 0.08, 0.12, 0.28 * alpha))
	draw_arc(center, STICK_RADIUS, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.75 * alpha), 3.0, true)
	var knob := center + _stick_value * STICK_RADIUS
	draw_circle(knob, KNOB_RADIUS, Color(1.0, 1.0, 1.0, 0.8 * alpha))
	draw_arc(knob, KNOB_RADIUS, 0.0, TAU, 32, Color(0.2, 0.3, 0.42, 0.9 * alpha), 3.0, true)
