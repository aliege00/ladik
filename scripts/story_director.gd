extends Node3D

## Gun 1 sahne yoneticisi. Su an Sahne 0 (Sistemler), Sahne 1 (Servis) ve Sahne 2 (Yuruyus) kurulu.
## Sahneler test menusunden baslatilir; 3-8 sirayla eklenecek.

signal story_mode_changed(active: bool)
signal phone_opened()

const SCENE_TITLES := {
	0: "GÜN 1 • Sahne 0 — Sistemler",
	1: "GÜN 1 • Sahne 1 — Servis",
	2: "GÜN 1 • Sahne 2 — Yürüyüş",
}
const READY_SCENES := [0, 1, 2]
const SCENE0_SPAWN_LOCAL := Vector3(0.0, 0.02, 1.4)
const SCENE0_SPAWN_YAW_LOCAL_DEG := 180.0
const SCENE0_PAD_LOCAL := Vector3(0.0, 0.03, 4.0)
const SCENE0_PEDESTAL_LOCAL := Vector3(0.0, 0.45, 5.0)
const SCENE0_INTERACT_SOUND_LOCAL := Vector3(0.0, 0.95, 5.0)

# Sahne 1: minibus ve durak, dunyanin bos bir noktasinda (yuksekte, uzakta) kurulur.
const SCENE1_ORIGIN := Vector3(0.0, 140.0, 0.0)
const SCENE1_PLAYER_LOCAL := Vector3(0.35, 0.02, 0.9)
const SCENE1_RIDE_SECONDS := 12.0
const SCENE1_WIPER_INTERVAL := 1.7
const SCENE1_DOOR_SLIDE := 1.35
const SCENE1_LEAVE_SECONDS := 4.5
const SCENE1_LEAVE_DISTANCE := 46.0

# Sahne 2: karlı okul yolu; oyuncu duraktan okulun kapısına yürür (boslukta, y=160).
const SCENE2_ORIGIN := Vector3(0.0, 160.0, 0.0)
const SCENE2_PLAYER_LOCAL := Vector3(0.0, 0.02, 8.0)
const SCENE2_HALFWAY_LOCAL := Vector3(0.0, 1.0, -21.0)
const SCENE2_GATE_LOCAL := Vector3(0.0, 1.0, -48.5)
const SCENE2_STEP_INTERVAL := 1.15
const SCENE2_STEP_BEHIND := 4.2
const SCENE2_TURN_DOT := 0.55
const SCENE2_STEP_RESUME_DELAY := 1.2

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

# Sahne 1 durumu.
var _scene1_van: Node3D = null
var _scene1_door: MeshInstance3D = null
var _scene1_figure: Node3D = null
var _scene1_exit_trigger: StoryTrigger = null
var _scene1_engine: AudioStreamPlayer3D = null
var _scene1_radio: AudioStreamPlayer3D = null
var _scene1_phase := "none"
var _scene1_ride_left := 0.0
var _scene1_wiper_timer := 0.0
var _scene1_door_t := 0.0
var _scene1_leave_t := 0.0

# Sahne 2 durumu.
var _scene2_phase := "none"
var _scene2_lamp_pivot: Node3D = null
var _scene2_key_window: MeshInstance3D = null
var _scene2_key_window_mat: StandardMaterial3D = null
var _scene2_windows: Array = []
var _scene2_halfway_trigger: StoryTrigger = null
var _scene2_gate_trigger: StoryTrigger = null
var _scene2_window_lit := true
var _scene2_lamp_time := 0.0
var _scene2_steps_active := false
var _scene2_steps_paused := false
var _scene2_steps_timer := 0.0
var _scene2_steps_count := 0
var _scene2_steps_resume_delay := 0.0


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
	if not READY_SCENES.has(scene_id):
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
	match scene_id:
		0:
			_setup_scene_0()
		1:
			_setup_scene_1()
		2:
			_setup_scene_2()


func _capture_free_roam_state() -> void:
	_saved_free_roam = true
	_saved_time = String(_weather.time_of_day)
	_saved_weather = String(_weather.current_weather)
	_saved_lamps = _main.lamps_on == true


func _clear_scene() -> void:
	if current_scene == 1:
		_cleanup_scene_1()
	if current_scene == 2:
		_cleanup_scene_2()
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


# ---------------------------------------------------------------- Sahne 1: Servis

func _setup_scene_1() -> void:
	# Aksam, hafif kar. Minibus icinde, oyuncu yalniz bakar.
	_weather.set_time_of_day("evening")
	_weather.apply_weather("snowy")
	_main.lamps_on = false
	_lighting.set_lamps_on(false)
	_main._update_time_buttons()

	_ui.subtitle.clear()
	_ui.phone.clear_messages()
	_ui.phone.clear_gallery()
	_ui.phone.set_network("SİNYAL YOK", false)
	_ui.phone.set_battery(41)
	_ui.phone.set_title("MESAJLAR")
	_ui.phone.add_message("Anne", "Vardın mı?", "Gönderilemiyor")
	_ui.set_phone_available(true)

	_player.move_locked = true
	_player.set_move_input(Vector2.ZERO)
	_player.set_spawn(SCENE1_ORIGIN + SCENE1_PLAYER_LOCAL, 0.0)
	_weather.snow_shelter = true

	_scene1_phase = "ride"
	_scene1_ride_left = SCENE1_RIDE_SECONDS
	_scene1_wiper_timer = 0.5
	_scene1_door_t = 0.0
	_scene1_leave_t = 0.0
	_build_scene_1_props()

	# Dongu sesleri: motor ve kisik radyo.
	_scene1_engine = SoundManager.play_3d("engine_hum", SCENE1_ORIGIN + Vector3(0.0, 0.8, -1.8), -8.0, 1.0, 22.0, 4.0, true)
	_scene1_radio = SoundManager.play_3d("radio_static", SCENE1_ORIGIN + Vector3(-0.55, 0.95, -2.0), -18.0, 1.0, 12.0, 2.5, true)

	_ui.subtitle.say("Akşam servisi karlı yolda. Camlar buğulu, motor uğulduyor.", 3.8)
	_ui.subtitle.say("Silecekler camda gidip geliyor. Radyo kısık.", 3.4)
	idle_hint.start(_player, "hint")


func _s1_box(parent: Node3D, box_name: String, size: Vector3, pos: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	mi.mesh = BoxMesh.new()
	(mi.mesh as BoxMesh).size = size
	(mi.mesh as BoxMesh).material = _make_material(color, color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _s1_collider(parent: Node3D, body_name: String, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = pos
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


func _build_scene_1_props() -> void:
	_content = Node3D.new()
	_content.name = "Scene1_Content"
	add_child(_content)

	# Durak zemini (boslukta duz, kar kapli zemin).
	var ground := _s1_box(_content, "StopGround", Vector3(44.0, 0.2, 44.0), SCENE1_ORIGIN + Vector3(0.0, -0.1, 0.0), Color(0.80, 0.84, 0.90))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_s1_collider(_content, "StopGroundBody", Vector3(44.0, 0.2, 44.0), SCENE1_ORIGIN + Vector3(0.0, -0.1, 0.0))

	# Minibus: yerel ileri = -z, kapi sagda (+x).
	_scene1_van = Node3D.new()
	_scene1_van.name = "Minibus"
	_scene1_van.position = SCENE1_ORIGIN
	_content.add_child(_scene1_van)
	var van := _scene1_van
	var shell := Color(0.22, 0.27, 0.33)
	var floor_col := Color(0.12, 0.12, 0.13)
	var seat_col := Color(0.14, 0.20, 0.30)

	# Zemin ve tavan.
	_s1_box(van, "Floor", Vector3(2.3, 0.08, 4.6), Vector3(0.0, -0.04, 0.0), floor_col)
	_s1_box(van, "Roof", Vector3(2.34, 0.10, 4.7), Vector3(0.0, 1.95, 0.0), shell)

	# Sol duvar: alt panel + ust direkler (pencereler acik).
	_s1_box(van, "WallLeftLow", Vector3(0.08, 1.0, 4.6), Vector3(-1.15, 0.5, 0.0), shell)
	for i in 5:
		_s1_box(van, "PillarL%d" % i, Vector3(0.10, 0.95, 0.12), Vector3(-1.13, 1.42, -2.2 + i * 1.1), shell)

	# Sag duvar: kapi boslugu z = 0.2..1.6.
	_s1_box(van, "WallRightLowA", Vector3(0.08, 1.0, 2.5), Vector3(1.15, 0.5, -1.05), shell)
	_s1_box(van, "WallRightLowB", Vector3(0.08, 1.0, 0.7), Vector3(1.15, 0.5, 1.95), shell)
	var rp := 0
	for z in [-2.2, -1.1, 0.0, 1.7]:
		_s1_box(van, "PillarR%d" % rp, Vector3(0.10, 0.95, 0.12), Vector3(1.13, 1.42, z), shell)
		rp += 1

	# On duvar, gosterge ve direksiyon.
	_s1_box(van, "WallFrontLow", Vector3(2.3, 1.0, 0.1), Vector3(0.0, 0.5, -2.3), shell)
	_s1_box(van, "Dashboard", Vector3(2.1, 0.32, 0.55), Vector3(0.0, 0.94, -2.0), Color(0.08, 0.08, 0.09))
	_s1_box(van, "AirPillarL", Vector3(0.12, 0.95, 0.12), Vector3(-1.08, 1.42, -2.25), shell)
	_s1_box(van, "AirPillarR", Vector3(0.12, 0.95, 0.12), Vector3(1.08, 1.42, -2.25), shell)
	var wheel := MeshInstance3D.new()
	wheel.name = "SteeringWheel"
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.19
	wheel_mesh.bottom_radius = 0.19
	wheel_mesh.height = 0.05
	wheel_mesh.material = _make_material(Color(0.05, 0.05, 0.06))
	wheel.mesh = wheel_mesh
	wheel.position = Vector3(-0.55, 1.15, -1.78)
	wheel.rotation_degrees = Vector3(70.0, 0.0, 0.0)
	van.add_child(wheel)

	# Koltuklar.
	_s1_box(van, "DriverSeat", Vector3(0.5, 0.9, 0.45), Vector3(-0.55, 0.45, -1.45), seat_col)
	_s1_box(van, "FrontPassengerSeat", Vector3(0.5, 0.9, 0.45), Vector3(0.55, 0.45, -1.45), seat_col)
	_s1_box(van, "BenchLeftRear", Vector3(0.72, 0.55, 2.2), Vector3(-0.72, 0.42, 0.75), seat_col)
	_s1_box(van, "BenchRightRear", Vector3(0.72, 0.55, 0.9), Vector3(0.72, 0.42, 1.95), seat_col)

	# Arka duvar (arka cam penceresi acik).
	_s1_box(van, "WallRearLow", Vector3(2.3, 1.0, 0.1), Vector3(0.0, 0.5, 2.3), shell)
	_s1_box(van, "RearPillarL", Vector3(0.14, 0.95, 0.12), Vector3(-1.08, 1.42, 2.28), shell)
	_s1_box(van, "RearPillarR", Vector3(0.14, 0.95, 0.12), Vector3(1.08, 1.42, 2.28), shell)

	# Kayan kapi (sagda); acilinca -z yonune kayar.
	_scene1_door = _s1_box(van, "SlidingDoor", Vector3(0.06, 1.9, 1.36), Vector3(1.13, 0.98, 0.9), Color(0.26, 0.32, 0.39))

	# Kabin isigi (sicak, kisik).
	var cabin := OmniLight3D.new()
	cabin.name = "CabinLight"
	cabin.position = Vector3(0.0, 1.78, 0.2)
	cabin.light_color = Color(1.0, 0.82, 0.60)
	cabin.light_energy = 1.1
	cabin.omni_range = 4.2
	van.add_child(cabin)

	# Arka camda figur: baslangicta gizli, servis uzaklasirken gorunur.
	_scene1_figure = Node3D.new()
	_scene1_figure.name = "RearWindowFigure"
	_scene1_figure.position = Vector3(0.15, 0.0, 2.72)
	_scene1_figure.visible = false
	van.add_child(_scene1_figure)
	_s1_box(_scene1_figure, "Body", Vector3(0.62, 1.4, 0.26), Vector3(0.0, 0.9, 0.0), Color(0.03, 0.03, 0.04))
	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head_mesh.material = _make_material(Color(0.05, 0.05, 0.06))
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.72, 0.0)
	_scene1_figure.add_child(head)
	_s1_box(_scene1_figure, "Face", Vector3(0.22, 0.26, 0.03), Vector3(0.0, 1.72, -0.15), Color(0.72, 0.74, 0.70), 0.15)

	# Minibus carpismalari: zemin, duvarlar (kapi boslugu acik), on, arka.
	_s1_collider(van, "ColFloor", Vector3(2.3, 0.1, 4.6), Vector3(0.0, -0.05, 0.0))
	_s1_collider(van, "ColWallLeft", Vector3(0.1, 2.0, 4.6), Vector3(-1.17, 1.0, 0.0))
	_s1_collider(van, "ColWallRightA", Vector3(0.1, 2.0, 2.5), Vector3(1.17, 1.0, -1.05))
	_s1_collider(van, "ColWallRightB", Vector3(0.1, 2.0, 0.7), Vector3(1.17, 1.0, 1.95))
	_s1_collider(van, "ColFront", Vector3(2.3, 2.0, 0.1), Vector3(0.0, 1.0, -2.34))
	_s1_collider(van, "ColRear", Vector3(2.3, 2.0, 0.1), Vector3(0.0, 1.0, 2.34))

	# Durak tabelasi.
	_s1_box(_content, "StopPole", Vector3(0.08, 2.4, 0.08), SCENE1_ORIGIN + Vector3(3.2, 1.2, -1.4), Color(0.35, 0.38, 0.42))
	_s1_box(_content, "StopSign", Vector3(0.66, 0.5, 0.05), SCENE1_ORIGIN + Vector3(3.2, 2.15, -1.4), Color(0.10, 0.35, 0.70), 0.2)

	# Cikis tetigi: kapi disindaki durak zemini.
	_scene1_exit_trigger = StoryTrigger.new().configure(
		"scene1_exit", Vector3(2.6, 2.4, 3.0), SCENE1_ORIGIN + Vector3(3.5, 1.0, 0.9), true)
	_scene1_exit_trigger.activated.connect(_on_scene1_exit)
	_content.add_child(_scene1_exit_trigger)


func _process_scene_1(delta: float) -> void:
	if _scene1_phase == "ride":
		_scene1_wiper_timer -= delta
		if _scene1_wiper_timer <= 0.0:
			_scene1_wiper_timer = SCENE1_WIPER_INTERVAL
			SoundManager.play_3d("wiper", SCENE1_ORIGIN + Vector3(0.0, 1.3, -2.2), -9.0, 1.0, 14.0, 3.0)
		_scene1_ride_left -= delta
		if _scene1_ride_left <= 0.0:
			_scene1_arrive()
	if _scene1_phase == "stopped" or _scene1_phase == "leaving" or _scene1_phase == "gone":
		if _scene1_door_t < 1.0 and _scene1_door != null:
			_scene1_door_t = minf(1.0, _scene1_door_t + delta / 0.7)
			_scene1_door.position.z = 0.9 - SCENE1_DOOR_SLIDE * _scene1_door_t
	if _scene1_phase == "leaving":
		_scene1_leave_t += delta
		var t := clampf(_scene1_leave_t / SCENE1_LEAVE_SECONDS, 0.0, 1.0)
		if _scene1_van != null:
			_scene1_van.position = SCENE1_ORIGIN + Vector3(0.0, 0.0, -SCENE1_LEAVE_DISTANCE * t)
		if _scene1_engine != null and is_instance_valid(_scene1_engine):
			_scene1_engine.volume_db = lerpf(-8.0, -34.0, t)
		if _scene1_radio != null and is_instance_valid(_scene1_radio):
			_scene1_radio.volume_db = lerpf(-18.0, -40.0, t)
		if t >= 1.0:
			_scene1_phase = "gone"
			_stop_scene1_loops()
			if _scene1_van != null:
				_scene1_van.visible = false


func _scene1_arrive() -> void:
	_scene1_phase = "stopped"
	_scene1_door_t = 0.0
	_player.move_locked = false
	if _scene1_engine != null and is_instance_valid(_scene1_engine):
		_scene1_engine.volume_db = -14.0
	GameState.set_flag("scene1_stopped", true)
	SoundManager.play_3d("van_door", SCENE1_ORIGIN + Vector3(1.15, 1.0, 0.9), -4.0, 1.0, 22.0, 5.0)
	SoundManager.play_2d("phone_buzz", -8.0)
	_ui.subtitle.clear()
	_ui.subtitle.say("Durak. Kapı açılıyor.", 3.0)
	_ui.subtitle.say("Telefon titriyor: Anne — “Vardın mı?”", 3.6)
	idle_hint.reset_timer()


func _on_scene1_exit(_trigger_id: String) -> void:
	if not active or current_scene != 1 or _scene1_phase != "stopped":
		return
	_scene1_phase = "leaving"
	_scene1_leave_t = 0.0
	if _scene1_figure != null:
		_scene1_figure.visible = true
	_weather.snow_shelter = false
	GameState.set_flag("scene1_exited", true)
	GameState.set_flag("scene1_figure_seen", true)
	_ui.subtitle.say("Servis uzaklaşıyor...", 2.6)
	_ui.subtitle.say("Arka camda biri sana bakıyor.", 4.0)
	idle_hint.reset_timer()


func _stop_scene1_loops() -> void:
	if _scene1_engine != null:
		SoundManager.stop_loop(_scene1_engine)
	_scene1_engine = null
	if _scene1_radio != null:
		SoundManager.stop_loop(_scene1_radio)
	_scene1_radio = null


func _cleanup_scene_1() -> void:
	_stop_scene1_loops()
	_weather.snow_shelter = false
	_player.move_locked = false
	_scene1_van = null
	_scene1_door = null
	_scene1_figure = null
	_scene1_exit_trigger = null
	_scene1_phase = "none"


# ---------------------------------------------------------------- Sahne 2: Yuruyus

func _setup_scene_2() -> void:
	# Aksam, hafif kar. Karlı okul yolu; yanan pencereler ve sallanan kapı lambası yön verir.
	_weather.set_time_of_day("evening")
	_weather.apply_weather("snowy")
	_main.lamps_on = false
	_lighting.set_lamps_on(false)
	_main._update_time_buttons()

	_ui.subtitle.clear()
	_ui.phone.clear_messages()
	_ui.phone.clear_gallery()
	_ui.phone.set_network("SİNYAL YOK", false)
	_ui.phone.set_battery(39)
	_ui.phone.set_title("MESAJLAR")
	_ui.phone.add_message("Anne", "Vardın mı?", "Gönderilemiyor")
	_ui.set_phone_available(true)

	_weather.snow_shelter = false
	_player.move_locked = false
	_player.set_move_input(Vector2.ZERO)
	_player.set_spawn(SCENE2_ORIGIN + SCENE2_PLAYER_LOCAL, 0.0)

	_scene2_phase = "walk"
	_scene2_window_lit = true
	_scene2_lamp_time = 0.0
	_scene2_steps_active = false
	_scene2_steps_paused = false
	_scene2_steps_timer = 0.0
	_scene2_steps_count = 0
	_scene2_steps_resume_delay = 0.0
	_build_scene_2_props()

	_ui.subtitle.say("Kar altında okula giden yol. Yanan pencereler ve kapıdaki sallanan lamba yön veriyor.", 4.2)
	_ui.subtitle.say("Ayak izlerin karda tek başına uzanıyor.", 3.2)
	idle_hint.start(_player, "hint")


func _s2_window(window_name: String, pos: Vector3, lit: bool, mat: StandardMaterial3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = window_name
	mi.mesh = BoxMesh.new()
	(mi.mesh as BoxMesh).size = Vector3(2.0, 1.7, 0.08)
	if mat == null:
		mat = _make_material(Color(0.06, 0.07, 0.09))
		if lit:
			mat.albedo_color = Color(0.98, 0.86, 0.55)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.82, 0.48)
			mat.emission_energy_multiplier = 1.6
	mi.mesh.material = mat
	mi.position = pos
	_content.add_child(mi)
	return mi


func _build_scene_2_props() -> void:
	_content = Node3D.new()
	_content.name = "Scene2_Content"
	add_child(_content)
	_scene2_windows = []

	# Kar kaplı zemin ve okul yoluna giden sıkıştırılmış kar izi.
	var ground := _s1_box(_content, "PathGround", Vector3(60.0, 0.2, 100.0), SCENE2_ORIGIN + Vector3(0.0, -0.1, -22.0), Color(0.80, 0.84, 0.90))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_s1_collider(_content, "PathGroundBody", Vector3(60.0, 0.2, 100.0), SCENE2_ORIGIN + Vector3(0.0, -0.1, -22.0))
	var track := _s1_box(_content, "SnowTrack", Vector3(3.2, 0.014, 60.0), SCENE2_ORIGIN + Vector3(0.0, 0.007, -19.0), Color(0.70, 0.75, 0.82))
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Okul binası ön yüzü (kapı ve yanan pencereler).
	_s1_box(_content, "SchoolFacade", Vector3(34.0, 8.8, 0.8), SCENE2_ORIGIN + Vector3(0.0, 4.4, -54.4), Color(0.16, 0.17, 0.20))
	_s1_box(_content, "SchoolRoof", Vector3(35.0, 0.5, 2.4), SCENE2_ORIGIN + Vector3(0.0, 9.0, -54.4), Color(0.56, 0.61, 0.69))
	_s1_collider(_content, "SchoolFacadeBody", Vector3(34.0, 8.8, 0.8), SCENE2_ORIGIN + Vector3(0.0, 4.4, -54.4))

	# Pencereler: iki sıra, altısı yanıyor. Kilit pencere yarı yolda söner.
	var wi := 0
	for floor_y in [2.4, 6.2]:
		for sx in [-12.6, -8.4, -4.2, 4.2, 8.4, 12.6]:
			var is_key: bool = is_equal_approx(floor_y, 6.2) and is_equal_approx(sx, -4.2)
			var wpos := SCENE2_ORIGIN + Vector3(sx, floor_y, -53.96)
			var w: MeshInstance3D
			if is_key:
				_scene2_key_window_mat = _make_material(Color(0.98, 0.86, 0.55), Color(1.0, 0.82, 0.48), 1.6)
				w = _s2_window("KeyWindow", wpos, true, _scene2_key_window_mat)
				_scene2_key_window = w
			else:
				w = _s2_window("LitWindow_%d" % wi, wpos, true)
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_scene2_windows.append(w)
			wi += 1

	# Karanlık okul girişi (Sahne 3 için yer).
	_s1_box(_content, "SchoolDoorway", Vector3(2.6, 3.4, 0.1), SCENE2_ORIGIN + Vector3(0.0, 1.7, -53.95), Color(0.03, 0.03, 0.04))

	# Bahçe kapısı: iki sütun ve üstteki kiriş.
	_s1_box(_content, "GatePostL", Vector3(0.45, 3.6, 0.45), SCENE2_ORIGIN + Vector3(-2.3, 1.8, -50.6), Color(0.22, 0.24, 0.28))
	_s1_box(_content, "GatePostR", Vector3(0.45, 3.6, 0.45), SCENE2_ORIGIN + Vector3(2.3, 1.8, -50.6), Color(0.22, 0.24, 0.28))
	_s1_box(_content, "GateBeam", Vector3(5.4, 0.3, 0.4), SCENE2_ORIGIN + Vector3(0.0, 3.6, -50.6), Color(0.22, 0.24, 0.28))
	# Kapı sütunları gerçek engel.
	_s1_collider(_content, "GatePostLBody", Vector3(0.45, 3.6, 0.45), SCENE2_ORIGIN + Vector3(-2.3, 1.8, -50.6))
	_s1_collider(_content, "GatePostRBody", Vector3(0.45, 3.6, 0.45), SCENE2_ORIGIN + Vector3(2.3, 1.8, -50.6))

	# Sallanan kapı lambası: kirişe asılı, ışık ve gövde birlikte sallanır.
	_scene2_lamp_pivot = Node3D.new()
	_scene2_lamp_pivot.name = "GateLampPivot"
	_scene2_lamp_pivot.position = SCENE2_ORIGIN + Vector3(0.0, 3.45, -50.6)
	_content.add_child(_scene2_lamp_pivot)
	_s1_box(_scene2_lamp_pivot, "LampChain", Vector3(0.04, 0.35, 0.04), Vector3(0.0, -0.175, 0.0), Color(0.10, 0.10, 0.11))
	_s1_box(_scene2_lamp_pivot, "LampBody", Vector3(0.34, 0.30, 0.34), Vector3(0.0, -0.55, 0.0), Color(1.0, 0.85, 0.55), 2.4)
	var lamp_light := OmniLight3D.new()
	lamp_light.name = "GateLampLight"
	lamp_light.position = Vector3(0.0, -0.60, 0.0)
	lamp_light.light_color = Color(1.0, 0.82, 0.58)
	lamp_light.light_energy = 2.2
	lamp_light.omni_range = 14.0
	_scene2_lamp_pivot.add_child(lamp_light)

	# Yol kenarı çit direkleri ve çamlar (süs; yürümeyi engellemez).
	var pz := 4.0
	while pz >= -44.0:
		_s1_box(_content, "FenceL_%d" % int(-pz), Vector3(0.14, 1.0, 0.14), SCENE2_ORIGIN + Vector3(-2.6, 0.5, pz), Color(0.24, 0.21, 0.19))
		_s1_box(_content, "FenceR_%d" % int(-pz), Vector3(0.14, 1.0, 0.14), SCENE2_ORIGIN + Vector3(2.6, 0.5, pz), Color(0.24, 0.21, 0.19))
		pz -= 6.0
	var tree_spots := [
		Vector3(-6.0, 0.0, 2.0), Vector3(6.5, 0.0, -3.0), Vector3(-7.0, 0.0, -9.0),
		Vector3(5.8, 0.0, -14.0), Vector3(-5.6, 0.0, -22.0), Vector3(6.8, 0.0, -27.0),
		Vector3(-6.4, 0.0, -34.0), Vector3(5.4, 0.0, -39.0), Vector3(-7.2, 0.0, -45.0),
		Vector3(7.0, 0.0, -47.0),
	]
	var ti := 0
	for spot in tree_spots:
		var pine := MeshInstance3D.new()
		pine.name = "Pine%d" % ti
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 1.15
		cone.height = 3.8
		cone.radial_segments = 8
		cone.rings = 2
		cone.material = _make_material(Color(0.09, 0.20, 0.14))
		pine.mesh = cone
		pine.position = SCENE2_ORIGIN + (spot as Vector3) + Vector3(0.0, 1.9, 0.0)
		_content.add_child(pine)
		ti += 1

	# Tetikler: yarı yol (pencere söner, ayak sesi başlar) ve okul kapısı (sahne sonu).
	_scene2_halfway_trigger = StoryTrigger.new().configure(
		"scene2_halfway", Vector3(6.0, 2.6, 2.0), SCENE2_ORIGIN + SCENE2_HALFWAY_LOCAL, true)
	_scene2_halfway_trigger.activated.connect(_on_scene2_halfway)
	_content.add_child(_scene2_halfway_trigger)
	_scene2_gate_trigger = StoryTrigger.new().configure(
		"scene2_gate", Vector3(7.0, 3.0, 2.4), SCENE2_ORIGIN + SCENE2_GATE_LOCAL, true)
	_scene2_gate_trigger.activated.connect(_on_scene2_gate)
	_content.add_child(_scene2_gate_trigger)


func _process_scene_2(delta: float) -> void:
	# Kapı lambası sallanır (ışık da onunla gider).
	_scene2_lamp_time += delta
	if _scene2_lamp_pivot != null:
		_scene2_lamp_pivot.rotation.z = sin(_scene2_lamp_time * 1.55) * 0.32

	if _scene2_steps_active and not _scene2_steps_paused:
		if _scene2_steps_resume_delay > 0.0:
			_scene2_steps_resume_delay -= delta
		else:
			_scene2_steps_timer -= delta
			if _scene2_steps_timer <= 0.0:
				_scene2_steps_timer = SCENE2_STEP_INTERVAL
				_play_scene2_step()

	# Oyuncu geriye (başlangıca doğru, +z) dönerse ayak sesi durur.
	var fwd: Vector3 = -_player.global_transform.basis.z
	fwd.y = 0.0
	var facing_back: bool = fwd.length() > 0.01 and fwd.normalized().dot(Vector3(0.0, 0.0, 1.0)) > SCENE2_TURN_DOT
	if facing_back != _scene2_steps_paused:
		_scene2_steps_paused = facing_back
		if facing_back:
			_scene2_steps_timer = 0.0
			if _scene2_steps_active:
				GameState.set_flag("scene2_steps_stopped", true)
		else:
			_scene2_steps_resume_delay = SCENE2_STEP_RESUME_DELAY


func _play_scene2_step() -> void:
	_scene2_steps_count += 1
	var behind: Vector3 = _player.global_position + Vector3(0.0, 0.2, SCENE2_STEP_BEHIND)
	SoundManager.play_3d("footstep_snow", behind, -7.0, 1.0, 26.0, 4.5)


func _on_scene2_halfway(_trigger_id: String) -> void:
	if not active or current_scene != 2 or _scene2_phase != "walk":
		return
	GameState.set_flag("scene2_halfway", true)
	# Yarı yolda bir pencerenin ışığı söner.
	_scene2_window_lit = false
	if _scene2_key_window_mat != null:
		_scene2_key_window_mat.emission_enabled = false
		_scene2_key_window_mat.albedo_color = Color(0.04, 0.05, 0.07)
	GameState.set_flag("scene2_window_off", true)
	_ui.subtitle.say("Yarı yolda bir pencerenin ışığı söndü.", 3.6)
	_ui.subtitle.say("Arkanda karda ayak sesleri.", 3.4)
	# Arkada ayak sesi baslar.
	_scene2_steps_active = true
	_scene2_steps_paused = false
	_scene2_steps_resume_delay = 0.0
	_scene2_steps_timer = 0.8
	GameState.set_flag("scene2_steps_started", true)
	idle_hint.reset_timer()


func _on_scene2_gate(_trigger_id: String) -> void:
	if not active or current_scene != 2 or _scene2_phase == "gate":
		return
	_scene2_phase = "gate"
	_scene2_steps_active = false
	GameState.set_flag("scene2_reached_gate", true)
	_ui.subtitle.say("Okul kapısı. Yukarıda lamba sallanıyor. İçeriden kimse görünmüyor.", 4.2)
	idle_hint.reset_timer()


func _cleanup_scene_2() -> void:
	_scene2_phase = "none"
	_scene2_lamp_pivot = null
	_scene2_key_window = null
	_scene2_key_window_mat = null
	_scene2_windows = []
	_scene2_halfway_trigger = null
	_scene2_gate_trigger = null
	_scene2_steps_active = false
	_scene2_steps_paused = false
	_scene2_steps_timer = 0.0
	_scene2_steps_count = 0
	_scene2_steps_resume_delay = 0.0


# ---------------------------------------------------------------- etkilesim / modal

func _process(delta: float) -> void:
	if not active or current_scene < 0:
		return
	_update_nearest_interaction()
	if current_scene == 1:
		_process_scene_1(delta)
	if current_scene == 2:
		_process_scene_2(delta)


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
