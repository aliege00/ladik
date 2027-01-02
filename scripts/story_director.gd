extends Node3D

## Gun 1 sahne yoneticisi. Su an Sahne 0 (Sistemler) kurulu.
## Sahneler test menusunden baslatilir; 1-8 sirayla eklenecek.

signal story_mode_changed(active: bool)
signal phone_opened()

const SCENE_TITLES := {
	0: "GÜN 1 • Sahne 0 — Sistemler",
}
const SCENE0_SPAWN_LOCAL := Vector3(0.0, 0.02, 1.4)
const SCENE0_SPAWN_YAW_LOCAL_DEG := 180.0
const SCENE0_PAD_LOCAL := Vector3(0.0, 0.03, 4.0)
const SCENE0_PEDESTAL_LOCAL := Vector3(0.0, 0.45, 5.0)
const SCENE0_INTERACT_SOUND_LOCAL := Vector3(0.0, 0.95, 5.0)

var active := false
var current_scene := -1
var idle_hint: IdleHint

var _main: Node
var _player: CharacterBody3D
var _pansiyon: Node3D
var _ui: CanvasLayer
var _weather: Node
var _lighting: Node3D
var _touch_controls: Control

var _content: Node3D
var _trigger_test: StoryTrigger
var _interaction_test: StoryInteraction
var _current_interaction: StoryInteraction = null

var _saved_free_roam := false
var _saved_time := "morning"
var _saved_weather := "snowy"
var _saved_lamps := false


func _ready() -> void:
	_main = get_node("..")
	_player = get_node("../Player") as CharacterBody3D
	_pansiyon = get_node("../Pansiyon") as Node3D
	_ui = get_node("../StoryUI") as CanvasLayer
	_weather = get_node("../Weather")
	_lighting = get_node("../Lighting") as Node3D
	_touch_controls = get_node("../UI/TouchControls") as Control
	idle_hint = IdleHint.new()
	idle_hint.name = "IdleHint"
	add_child(idle_hint)
	idle_hint.hint_due.connect(_on_hint_due)
	_ui.start_scene_requested.connect(start_scene)
	_ui.test_action.connect(_on_test_action)
	_ui.modal_changed.connect(_on_modal_changed)
	_ui.interact_pressed.connect(_on_interact_pressed)
	_ui.interact_hold_started.connect(_on_interact_hold_started)
	_ui.interact_hold_stopped.connect(_on_interact_hold_stopped)
	_ui.phone_visibility_changed.connect(_on_phone_visibility_changed)


func start_scene(scene_id: int) -> void:
	if scene_id != 0:
		_ui.set_menu_status("Sahne %d henüz hazır değil (sıradaki sahneler yakında)." % scene_id)
		return
	if not active:
		_capture_free_roam_state()
		active = true
		story_mode_changed.emit(true)
	_ui.close_menu()
	_clear_scene()
	current_scene = scene_id
	GameState.reset_run(scene_id, false)
	_ui.set_story_mode(true)
	_ui.set_scene_header(String(SCENE_TITLES.get(scene_id, "GÜN 1")))
	_ui.set_phone_available(true)
	_ui.close_phone()
	_touch_controls.set_controls_enabled(true)
	_player.set_physics_process(true)
	_main.body_heat.reset()
	if scene_id == 0:
		_setup_scene_0()


func _capture_free_roam_state() -> void:
	_saved_free_roam = true
	_saved_time = String(_weather.time_of_day)
	_saved_weather = String(_weather.current_weather)
	_saved_lamps = _main.lamps_on == true


func _clear_scene() -> void:
	_ui.hide_interaction()
	if _content != null and is_instance_valid(_content):
		remove_child(_content)
		_content.queue_free()
	_content = null
	_trigger_test = null
	_interaction_test = null
	_current_interaction = null
	idle_hint.reset_timer()


func _p_global(local: Vector3) -> Vector3:
	return PansiyonConfig.to_world(local)


# ---------------------------------------------------------------- Sahne 0: Sistemler

func _setup_scene_0() -> void:
	# Gece atmosferi: aksam, hafif kar, lambalar acik.
	_weather.set_time_of_day("evening")
	_weather.apply_weather("snowy")
	_main.lamps_on = true
	_lighting.set_lamps_on(true)
	_main._update_time_buttons()

	_ui.subtitle.clear()
	_ui.phone.clear_messages()
	_ui.phone.clear_gallery()
	_ui.phone.set_network("OKUL AĞI", true)
	_ui.phone.set_battery(78)
	_ui.phone.set_title("MESAJLAR")
	_ui.phone.add_message("Sistem", "Telefon ekranı hazır. Mesajlar sahnelerde gelecek.", "")
	_ui.set_phone_available(true)

	# Oyuncu: Pansiyon zemin kat giris koridoru, test alanina bakar.
	_player.set_spawn(_p_global(SCENE0_SPAWN_LOCAL), PansiyonConfig.world_yaw(SCENE0_SPAWN_YAW_LOCAL_DEG))
	_player.set_move_input(Vector2.ZERO)
	_build_scene_0_props()
	idle_hint.start(_player, "hint")


func _make_material(color: Color, emission_color: Color = Color(0, 0, 0), emission := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_color
		mat.emission_energy_multiplier = emission
	return mat


func _build_scene_0_props() -> void:
	_content = Node3D.new()
	_content.name = "Scene0_Content"
	add_child(_content)

	# Test alani (yesil-mavi isikli paspas; gorev oku degil, sadece test zemini).
	var pad := MeshInstance3D.new()
	pad.name = "TestPad"
	pad.mesh = BoxMesh.new()
	(pad.mesh as BoxMesh).size = Vector3(1.6, 0.04, 1.4)
	(pad.mesh as BoxMesh).material = _make_material(Color(0.10, 0.35, 0.40), Color(0.15, 0.75, 0.85), 0.55)
	pad.position = _p_global(SCENE0_PAD_LOCAL)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_content.add_child(pad)

	# Etkilesim kagidi/ayakligi: gercek carpisma.
	var pedestal := MeshInstance3D.new()
	pedestal.name = "TestPedestal"
	pedestal.mesh = BoxMesh.new()
	(pedestal.mesh as BoxMesh).size = Vector3(0.5, 0.9, 0.5)
	(pedestal.mesh as BoxMesh).material = _make_material(Color(0.16, 0.20, 0.26))
	pedestal.position = _p_global(SCENE0_PEDESTAL_LOCAL)
	_content.add_child(pedestal)

	var button_top := MeshInstance3D.new()
	button_top.name = "TestButtonTop"
	button_top.mesh = BoxMesh.new()
	(button_top.mesh as BoxMesh).size = Vector3(0.34, 0.05, 0.34)
	(button_top.mesh as BoxMesh).material = _make_material(Color(0.95, 0.55, 0.20), Color(1.0, 0.55, 0.15), 1.4)
	button_top.position = _p_global(SCENE0_PEDESTAL_LOCAL + Vector3(0.0, 0.475, 0.0))
	_content.add_child(button_top)

	var body := StaticBody3D.new()
	body.name = "TestPedestalBody"
	body.position = _p_global(SCENE0_PEDESTAL_LOCAL)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 0.9, 0.5)
	cs.shape = shape
	body.add_child(cs)
	_content.add_child(body)

	# Tetik alani: paspasin uzerine girince bir kez calisir.
	_trigger_test = StoryTrigger.new().configure(
		"test_trigger", Vector3(1.8, 2.2, 1.5), _p_global(Vector3(0.0, 1.1, 4.0)), true)
	_trigger_test.activated.connect(_on_scene0_trigger)
	_content.add_child(_trigger_test)

	# Etkilesim noktasi: kagidin cevresindeki alan.
	_interaction_test = StoryInteraction.new().configure(
		"test_button", "Test düğmesi", Vector3(2.2, 2.2, 2.0), _p_global(Vector3(0.0, 1.0, 5.0)), 0.0, true)
	_interaction_test.interacted.connect(_on_scene0_interact)
	_content.add_child(_interaction_test)


func _on_scene0_trigger(trigger_id: String) -> void:
	if not active or current_scene != 0:
		return
	GameState.set_flag("scene0_trigger_ok", true)
	_ui.subtitle.say("Tetik alanı çalışıyor: giriş koridorundasın.", 3.2)
	idle_hint.reset_timer()
	if trigger_id != "test_trigger":
		pass


func _on_scene0_interact(action_id: String) -> void:
	if not active or current_scene != 0:
		return
	if action_id != "test_button":
		return
	GameState.set_flag("scene0_interact_ok", true)
	_ui.subtitle.say("Etkileşim düğmesi çalışıyor. 3D ses: üç vuruş.", 3.2)
	SoundManager.play_3d("knock_three", _p_global(SCENE0_INTERACT_SOUND_LOCAL), -1.0, 1.0, 25.0, 5.0)
	idle_hint.reset_timer()


func _on_hint_due(_hint_id: String) -> void:
	# Ses ipucu SoundManager tarafindan calindi; gorev oku yok.
	pass


# ---------------------------------------------------------------- etkilesim / modal

func _process(_delta: float) -> void:
	if not active or current_scene < 0:
		return
	_update_nearest_interaction()


func _update_nearest_interaction() -> void:
	var best: StoryInteraction = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("story_interaction"):
		if not (node is StoryInteraction):
			continue
		if not is_ancestor_of(node):
			continue
		var it := node as StoryInteraction
		if not it.enabled or not it.player_inside:
			continue
		var d: float = _player.global_position.distance_to(it.global_position)
		if d < best_d:
			best_d = d
			best = it
	if best != _current_interaction:
		_current_interaction = best
		if best != null:
			_ui.show_interaction(best.prompt, best.hold_seconds > 0.0)
		else:
			_ui.hide_interaction()
	if best != null and best.hold_seconds > 0.0:
		_ui.set_interact_progress(best.progress)


func _on_interact_pressed() -> void:
	if not active or _current_interaction == null:
		return
	if _current_interaction.hold_seconds > 0.0:
		return
	_current_interaction.activate_now()


func _on_interact_hold_started() -> void:
	if not active or _current_interaction == null:
		return
	if _current_interaction.hold_seconds > 0.0:
		_current_interaction.begin_hold()


func _on_interact_hold_stopped() -> void:
	if _current_interaction != null:
		_current_interaction.end_hold()


func _on_modal_changed(open: bool) -> void:
	if _player == null:
		return
	if open:
		idle_hint.paused = true
		_player.set_move_input(Vector2.ZERO)
		_touch_controls.set_controls_enabled(false)
	else:
		if _current_interaction != null:
			_current_interaction.cancel_hold()
		idle_hint.paused = false
		idle_hint.reset_timer()
		if active or _main.body_heat.alive:
			_touch_controls.set_controls_enabled(true)


func _on_phone_visibility_changed(open: bool) -> void:
	if open:
		phone_opened.emit()
		idle_hint.reset_timer()


# ---------------------------------------------------------------- test araclari

func _on_test_action(action_id: String) -> void:
	match action_id:
		"subtitle":
			_ui.close_menu()
			_ui.subtitle.say("Altyazı sistemi çalışıyor. Yeşilpınar Fen Lisesi (kurgusal).", 3.5)
			idle_hint.reset_timer()
		"phone":
			if not active or current_scene != 0:
				start_scene(0)
			_ui.close_menu()
			_ui.open_phone()
		"sound3d":
			_ui.close_menu()
			var pos: Vector3 = _player.global_position + (-_player.global_transform.basis.z) * 2.5
			SoundManager.play_3d("knock_three", pos, -1.0, 1.0, 25.0, 5.0)
			_ui.subtitle.say("3D ses çalındı: üç vuruş (sağdan/soldan duyulur).", 3.0)
		"save":
			var ok := GameState.save_game()
			if ok:
				_ui.set_menu_status("Kayıt yapıldı: Sahne %d, %d bayrak." % [GameState.scene_id, GameState.flags.size()])
			else:
				_ui.set_menu_status("Kayıt başarısız.")
		"load":
			if GameState.load_game():
				_ui.set_menu_status("Kayıt yüklendi: Sahne %d, %d bayrak." % [GameState.scene_id, GameState.flags.size()])
			else:
				_ui.set_menu_status("Kayıt bulunamadı.")
		"delete":
			if GameState.delete_save():
				_ui.set_menu_status("Kayıt silindi.")
			else:
				_ui.set_menu_status("Silinecek kayıt yok.")
		"exit_story":
			_ui.close_menu()
			stop_story_scene()


func stop_story_scene() -> void:
	if not active:
		return
	_ui.close_phone()
	_ui.close_menu()
	idle_hint.stop()
	_clear_scene()
	current_scene = -1
	active = false
	_ui.set_story_mode(false)
	story_mode_changed.emit(false)
	if _saved_free_roam:
		_saved_free_roam = false
		_main.lamps_on = _saved_lamps
		_lighting.set_lamps_on(_saved_lamps)
		_weather.time_of_day = _saved_time
		_weather.apply_weather(_saved_weather)
		_main._update_weather_button()
		_main._update_time_buttons()
		_player.set_spawn(_pansiyon.call("spawn_world_position"), _pansiyon.call("spawn_world_yaw"))
		_main.body_heat.reset()
	_player.set_move_input(Vector2.ZERO)
	_touch_controls.set_controls_enabled(_main.body_heat.alive)
