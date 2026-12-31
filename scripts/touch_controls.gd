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


## Pikselli daire: 8 piksel bloklardan oluşan halka veya dolgu.
func _pixel_disc(center: Vector2, radius: float, inner: float, color: Color) -> void:
	var block := 8.0
	var steps := int(ceil(radius / block))
	for gy in range(-steps, steps + 1):
		for gx in range(-steps, steps + 1):
			var p := Vector2(gx * block + block * 0.5, gy * block + block * 0.5)
			var dist := p.length()
			if dist <= radius and dist >= inner:
				draw_rect(Rect2(center + Vector2(gx, gy) * block - Vector2(block, block) * 0.5, Vector2(block, block)), color)


func _draw_stick(center: Vector2, alpha: float) -> void:
	# Kar tanesi renkleri: koyu buz zemini, kalın buz çerçevesi, kar beyazı düğme.
	_pixel_disc(center, STICK_RADIUS, STICK_RADIUS - 10.0, Color(0.03, 0.08, 0.13, 0.45 * alpha))
	_pixel_disc(center, STICK_RADIUS, STICK_RADIUS - 4.0, Color(0.72, 0.92, 1.0, 0.85 * alpha))
	var knob := center + _stick_value * STICK_RADIUS
	_pixel_disc(knob, KNOB_RADIUS, KNOB_RADIUS - 4.0, Color(0.25, 0.50, 0.68, 0.95 * alpha))
	_pixel_disc(knob, KNOB_RADIUS - 3.0, 0.0, Color(0.96, 0.98, 1.0, 0.95 * alpha))
	# Düğme ortasında pikselli kar tanesi (artı işareti).
	var c := knob.floor()
	var flake := Color(0.20, 0.42, 0.60, 0.9 * alpha)
	for i in range(-2, 3):
		var o := float(i) * 8.0
		draw_rect(Rect2(c.x + o - 4.0, c.y - 4.0, 8.0, 8.0), flake)
		draw_rect(Rect2(c.x - 4.0, c.y + o - 4.0, 8.0, 8.0), flake)
