extends Node3D

## Ladik - Aşama 3: gerçek Ladik alanı (arazi, OSM binaları, yollar) +
## kar, sis, vücut ısısı, soba.

@onready var player: CharacterBody3D = $Player
@onready var sun: DirectionalLight3D = $Sun
@onready var terrain: Node3D = $Terrain
@onready var pansiyon: Node3D = $Pansiyon
@onready var town: Node3D = $Town
@onready var campus: Node3D = $Campus
@onready var lighting: Node3D = $Lighting
@onready var weather: Node = $Weather
@onready var stove: Node3D = $Stove
@onready var body_heat: Node = $BodyHeat
@onready var touch_controls: Control = $UI/TouchControls
@onready var frost_frame: Control = $UI/FrostFrame
@onready var fps_label: Label = $UI/HUD/FPSLabel
@onready var heat_bar: Control = $UI/HUD/HeatBar
@onready var heat_label: Label = $UI/HUD/HeatLabel
@onready var stove_label: Label = $UI/HUD/StoveLabel
@onready var weather_button: Button = $UI/WeatherButton
@onready var time_button: Button = $UI/TimeButton
@onready var lamp_button: Button = $UI/LampButton
@onready var use_stove_button: Button = $UI/UseStoveButton
@onready var interact_button: Button = $UI/InteractButton
@onready var hint_label: Label = $UI/HintLabel
@onready var attribution_label: Label = $UI/AttributionLabel
@onready var death_overlay: Control = $UI/DeathOverlay
@onready var restart_button: Button = $UI/DeathOverlay/DeathPanel/RestartButton
@onready var story = $Story
@onready var story_ui = $StoryUI

var wood := GameConfig.STOVE_WOOD_START
var _fps_timer := 0.0
var _hint_time := 10.0
var _near_stove := false
var _near_interact = null
var lamps_on := false
var story_active := false


func _ready() -> void:
	Engine.max_fps = GameConfig.TARGET_FPS
	# Pikselli kar/kış teması tüm arayüz öğelerine uygulanır.
	var ui_theme := PixelTheme.build()
	for child in $UI.get_children():
		if child is Control:
			child.theme = ui_theme
	# Güneş/ay yönü, rengi ve gölgesi Weather (Sabah/Akşam) tarafından ayarlanır.
	touch_controls.move_changed.connect(player.set_move_input)
	touch_controls.look_changed.connect(player.add_look)
	touch_controls.tap_buttons = [weather_button, time_button, lamp_button, use_stove_button, interact_button, restart_button]
	touch_controls.tap_buttons.append_array(story_ui.get_tap_buttons())
	story.story_mode_changed.connect(_on_story_mode_changed)
	weather_button.pressed.connect(_on_weather_pressed)
	time_button.pressed.connect(_on_time_pressed)
	lamp_button.pressed.connect(_on_lamp_pressed)
	use_stove_button.pressed.connect(_on_use_stove_pressed)
	interact_button.pressed.connect(_on_interact_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	body_heat.frozen.connect(_on_frozen)
	death_overlay.visible = false
	use_stove_button.visible = false
	interact_button.visible = false
	var credits: Dictionary = town.data["attribution"]
	attribution_label.text = "%s   •   %s" % [credits["map"], credits["elevation"]]
	# Doğuş: pansiyonun 1. katındaki yatakhane; soba aynı odada.
	player.set_spawn(pansiyon.spawn_world_position(), pansiyon.spawn_world_yaw())
	stove.global_position = pansiyon.stove_world_position()
	pansiyon.update_visibility(player.global_position)
	_update_weather_button()
	# Sabah başlar; lambalar kapalı (Akşam seçilince açılır, düğmeyle de değişir).
	lamps_on = false
	lighting.set_lamps_on(false)
	_update_time_buttons()
	_update_hud()


func _process(delta: float) -> void:
	_fps_timer += delta
	if _fps_timer >= 0.5:
		_fps_timer = 0.0
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if story_active:
		return
	if _hint_time > 0.0:
		_hint_time -= delta
		if _hint_time <= 0.0:
			hint_label.visible = false

	_near_stove = player.global_position.distance_to(stove.global_position) <= GameConfig.STOVE_INTERACT_RANGE
	var inside: bool = pansiyon.is_inside(player.global_position)
	body_heat.update(delta, weather.current_weather, _near_stove and stove.is_burning(), inside)
	pansiyon.update_visibility(player.global_position)
	use_stove_button.visible = body_heat.alive and _near_stove
	use_stove_button.disabled = wood <= 0
	_near_interact = pansiyon.nearest_interactable(player.global_position)
	interact_button.visible = body_heat.alive and _near_interact != null
	if _near_interact != null:
		interact_button.text = _interact_text(_near_interact)
	_update_hud()


func _interact_text(it) -> String:
	var is_window: bool = it.kind == "window"
	if it.is_open:
		return "Pencereyi Kapat" if is_window else "Kapıyı Kapat"
	return "Pencereyi Aç" if is_window else "Kapıyı Aç"


func _on_interact_pressed() -> void:
	if not body_heat.alive or _near_interact == null:
		return
	_near_interact.toggle()
	interact_button.text = _interact_text(_near_interact)


func _update_weather_button() -> void:
	var preset: Dictionary = GameConfig.WEATHER[weather.current_weather]
	weather_button.text = "Hava: %s" % preset["name"]


func _update_hud() -> void:
	heat_bar.set_value(body_heat.value)
	# Isı 50'nin altına inince ekran kenarlarında don çerçevesi belirir.
	frost_frame.set_cold((50.0 - body_heat.value) / 50.0)
	heat_label.text = "Vücut ısısı: %d" % ceili(body_heat.value)
	var stove_text := "Sönük"
	if stove.is_burning():
		stove_text = "Yanıyor (%d sn)" % ceili(stove.fuel_seconds)
	stove_label.text = "Odun: %d   •   Soba: %s" % [wood, stove_text]


func _update_time_buttons() -> void:
	time_button.text = GameConfig.TIME[weather.time_of_day]["name"]
	lamp_button.text = "Lambalar: Açık" if lamps_on else "Lambalar: Kapalı"


func _on_time_pressed() -> void:
	if not body_heat.alive:
		return
	var order: Array = GameConfig.TIME_ORDER
	var index := order.find(weather.time_of_day)
	var next: String = order[(index + 1) % order.size()]
	weather.set_time_of_day(next)
	lamps_on = bool(GameConfig.TIME[next]["lamps_default"])
	lighting.set_lamps_on(lamps_on)
	_update_time_buttons()


func _on_lamp_pressed() -> void:
	if not body_heat.alive:
		return
	lamps_on = not lamps_on
	lighting.set_lamps_on(lamps_on)
	_update_time_buttons()


func _on_weather_pressed() -> void:
	var order: Array = GameConfig.WEATHER_ORDER
	var index := order.find(weather.current_weather)
	index = (index + 1) % order.size()
	weather.apply_weather(order[index])
	_update_weather_button()


func _on_use_stove_pressed() -> void:
	if not body_heat.alive or wood <= 0:
		return
	if stove.add_fuel(GameConfig.STOVE_BURN_SECONDS_PER_WOOD):
		wood -= 1


func _on_story_mode_changed(active: bool) -> void:
	story_active = active
	$UI/HUD.visible = not active
	weather_button.visible = not active
	time_button.visible = not active
	lamp_button.visible = not active
	hint_label.visible = not active
	frost_frame.visible = not active
	use_stove_button.visible = false
	interact_button.visible = false
	if not active:
		frost_frame.set_cold(0.0)
		_update_weather_button()
		_update_time_buttons()
		_update_hud()


func _on_frozen() -> void:
	weather_button.disabled = true
	time_button.disabled = true
	lamp_button.disabled = true
	use_stove_button.visible = false
	interact_button.visible = false
	touch_controls.set_controls_enabled(false)
	player.set_move_input(Vector2.ZERO)
	death_overlay.visible = true


func _on_restart_pressed() -> void:
	wood = GameConfig.STOVE_WOOD_START
	stove.reset()
	body_heat.reset()
	player.reset_pose()
	weather.time_of_day = GameConfig.START_TIME
	weather.apply_weather(GameConfig.START_WEATHER)
	weather_button.disabled = false
	time_button.disabled = false
	lamp_button.disabled = false
	lamps_on = false
	lighting.set_lamps_on(false)
	_update_weather_button()
	_update_time_buttons()
	death_overlay.visible = false
	touch_controls.set_controls_enabled(true)
	_update_hud()
