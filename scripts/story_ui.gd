extends CanvasLayer

## Gun 1 arayuzu: test menusu, sahne basligi, altyazi, telefon, etkilesim dugmesi.
## Main sahnesinde bir CanvasLayer olarak durur. Sahnelerden bagimsizdir.

signal start_scene_requested(scene_id: int)
signal test_action(action_id: String)
signal modal_changed(open: bool)
signal phone_visibility_changed(open: bool)
signal interact_pressed()
signal interact_hold_started()
signal interact_hold_stopped()
signal menu_opened()

const SCENES := [
	{"id": 0, "name": "Sistemler"},
	{"id": 1, "name": "Servis"},
	{"id": 2, "name": "Yürüyüş"},
	{"id": 3, "name": "Giriş"},
	{"id": 4, "name": "Yemekhane"},
	{"id": 5, "name": "Üst kat"},
	{"id": 6, "name": "Etüt"},
	{"id": 7, "name": "Anomali"},
	{"id": 8, "name": "Gece"},
]
const AVAILABLE_SCENES := [0, 1, 2]
const TEST_ACTIONS := [
	{"id": "subtitle", "name": "Altyazı dene"},
	{"id": "phone", "name": "Telefonu aç"},
	{"id": "sound3d", "name": "3D ses çal"},
	{"id": "save", "name": "Kayıt yap"},
	{"id": "load", "name": "Kayıt yükle"},
	{"id": "delete", "name": "Kayıt sil"},
	{"id": "exit_story", "name": "Sahneyi bitir (serbest oyun)"},
]

var story_active := false
var menu_open := false
var root: Control
var test_button: Button
var scene_label: Label
var phone_button: Button
var interact_button: Button
var subtitle: SubtitleManager
var phone: PhoneUI
var menu_root: Control
var menu_status: Label
var close_menu_button: Button
var scene_buttons: Dictionary = {}
var test_buttons: Dictionary = {}

var _interact_bar: Control
var _interact_fill: ColorRect
var _interact_hold := false
var _phone_available := false
var _theme: Theme


func _ready() -> void:
	layer = 10
	_theme = PixelTheme.build()
	root = Control.new()
	root.name = "StoryRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme
	add_child(root)
	_build_hud()
	_build_phone()
	_build_menu()
	set_story_mode(false)


func _build_hud() -> void:
	test_button = Button.new()
	test_button.name = "TestButton"
	test_button.text = "Test Menüsü"
	test_button.focus_mode = Control.FOCUS_NONE
	test_button.anchor_left = 0.5
	test_button.anchor_right = 0.5
	test_button.offset_left = -116.0
	test_button.offset_top = 12.0
	test_button.offset_right = 116.0
	test_button.offset_bottom = 62.0
	test_button.add_theme_font_size_override("font_size", 22)
	test_button.pressed.connect(open_menu)
	root.add_child(test_button)

	scene_label = Label.new()
	scene_label.name = "SceneLabel"
	scene_label.position = Vector2(16.0, 14.0)
	scene_label.size = Vector2(760.0, 44.0)
	scene_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_label.add_theme_font_size_override("font_size", 26)
	scene_label.add_theme_color_override("font_color", PixelTheme.ICE)
	scene_label.visible = false
	root.add_child(scene_label)

	phone_button = Button.new()
	phone_button.name = "PhoneButton"
	phone_button.text = "Telefon"
	phone_button.focus_mode = Control.FOCUS_NONE
	phone_button.anchor_left = 1.0
	phone_button.anchor_right = 1.0
	phone_button.offset_left = -206.0
	phone_button.offset_top = 12.0
	phone_button.offset_right = -12.0
	phone_button.offset_bottom = 62.0
	phone_button.add_theme_font_size_override("font_size", 22)
	phone_button.visible = false
	phone_button.pressed.connect(open_phone)
	root.add_child(phone_button)

	subtitle = SubtitleManager.new()
	subtitle.name = "Subtitle"
	subtitle.anchor_left = 0.16
	subtitle.anchor_right = 0.84
	subtitle.anchor_top = 1.0
	subtitle.anchor_bottom = 1.0
	subtitle.offset_left = 0.0
	subtitle.offset_top = -166.0
	subtitle.offset_right = 0.0
	subtitle.offset_bottom = -76.0
	subtitle.visible = false
	root.add_child(subtitle)

	_interact_bar = Control.new()
	_interact_bar.name = "InteractBar"
	_interact_bar.anchor_left = 1.0
	_interact_bar.anchor_top = 1.0
	_interact_bar.anchor_right = 1.0
	_interact_bar.anchor_bottom = 1.0
	_interact_bar.offset_left = -300.0
	_interact_bar.offset_top = -278.0
	_interact_bar.offset_right = -28.0
	_interact_bar.offset_bottom = -270.0
	_interact_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_bar.visible = false
	root.add_child(_interact_bar)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.06, 0.10, 0.95)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_bar.add_child(bg)
	_interact_fill = ColorRect.new()
	_interact_fill.color = PixelTheme.ICE
	_interact_fill.position = Vector2(2.0, 2.0)
	_interact_fill.size = Vector2(0.0, 6.0)
	_interact_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_bar.add_child(_interact_fill)

	interact_button = Button.new()
	interact_button.name = "StoryInteractButton"
	interact_button.text = "Kullan"
	interact_button.focus_mode = Control.FOCUS_NONE
	interact_button.anchor_left = 1.0
	interact_button.anchor_top = 1.0
	interact_button.anchor_right = 1.0
	interact_button.anchor_bottom = 1.0
	interact_button.offset_left = -310.0
	interact_button.offset_top = -266.0
	interact_button.offset_right = -28.0
	interact_button.offset_bottom = -190.0
	interact_button.add_theme_font_size_override("font_size", 26)
	interact_button.visible = false
	interact_button.button_down.connect(func(): interact_hold_started.emit())
	interact_button.button_up.connect(func(): interact_hold_stopped.emit())
	interact_button.pressed.connect(func(): interact_pressed.emit())
	root.add_child(interact_button)


func _build_phone() -> void:
	phone = PhoneUI.new()
	phone.name = "Phone"
	phone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	phone.opened.connect(_on_phone_opened)
	phone.closed.connect(_on_phone_closed)
	root.add_child(phone)


func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.name = "TestMenu"
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.visible = false
	root.add_child(menu_root)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.04, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "MenuPanel"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -450.0
	panel.offset_top = -300.0
	panel.offset_right = 450.0
	panel.offset_bottom = 300.0
	menu_root.add_child(panel)

	var box := VBoxContainer.new()
	box.name = "MenuContent"
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var title := Label.new()
	title.text = "GÜN 1 — TEST MENÜSÜ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", PixelTheme.ICE)
	box.add_child(title)

	var subtitle_label := Label.new()
	subtitle_label.text = "Yeşilpınar Fen Lisesi (kurgusal) • Sahne seç veya sistemleri dene"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 16)
	subtitle_label.add_theme_color_override("font_color", PixelTheme.MUTED)
	box.add_child(subtitle_label)

	var columns := HBoxContainer.new()
	columns.name = "Columns"
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	box.add_child(columns)

	var left := VBoxContainer.new()
	left.name = "Scenes"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	columns.add_child(left)
	var scene_head := Label.new()
	scene_head.text = "SAHNELER"
	scene_head.add_theme_font_size_override("font_size", 20)
	scene_head.add_theme_color_override("font_color", PixelTheme.MUTED)
	left.add_child(scene_head)
	for scene in SCENES:
		var id: int = int(scene["id"])
		var available: bool = AVAILABLE_SCENES.has(id)
		var btn := Button.new()
		btn.name = "SceneButton_%d" % id
		btn.text = "Sahne %d — %s" % [id, scene["name"]]
		if not available:
			btn.text += " (yakında)"
		btn.disabled = not available
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0.0, 38.0)
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(_on_scene_button_pressed.bind(id))
		left.add_child(btn)
		scene_buttons[id] = btn

	var right := VBoxContainer.new()
	right.name = "Systems"
	right.custom_minimum_size = Vector2(320.0, 0.0)
	right.add_theme_constant_override("separation", 2)
	columns.add_child(right)
	var sys_head := Label.new()
	sys_head.text = "SİSTEM TESTLERİ"
	sys_head.add_theme_font_size_override("font_size", 20)
	sys_head.add_theme_color_override("font_color", PixelTheme.MUTED)
	right.add_child(sys_head)
	for action in TEST_ACTIONS:
		var action_id: String = String(action["id"])
		var btn2 := Button.new()
		btn2.name = "TestAction_%s" % action_id
		btn2.text = action["name"]
		btn2.focus_mode = Control.FOCUS_NONE
		btn2.custom_minimum_size = Vector2(0.0, 38.0)
		btn2.add_theme_font_size_override("font_size", 18)
		btn2.pressed.connect(_on_test_action_pressed.bind(action_id))
		right.add_child(btn2)
		test_buttons[action_id] = btn2
	menu_status = Label.new()
	menu_status.name = "MenuStatus"
	menu_status.text = ""
	menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_status.custom_minimum_size = Vector2(0.0, 58.0)
	menu_status.add_theme_font_size_override("font_size", 16)
	menu_status.add_theme_color_override("font_color", PixelTheme.ICE)
	right.add_child(menu_status)

	close_menu_button = Button.new()
	close_menu_button.name = "CloseMenuButton"
	close_menu_button.text = "Kapat"
	close_menu_button.focus_mode = Control.FOCUS_NONE
	close_menu_button.custom_minimum_size = Vector2(0.0, 46.0)
	close_menu_button.add_theme_font_size_override("font_size", 22)
	close_menu_button.pressed.connect(close_menu)
	box.add_child(close_menu_button)


func get_tap_buttons() -> Array:
	var out: Array = [test_button, phone_button, interact_button, close_menu_button, phone.close_button]
	for id in scene_buttons:
		out.append(scene_buttons[id])
	for action in test_buttons:
		out.append(test_buttons[action])
	return out


func _on_scene_button_pressed(scene_id: int) -> void:
	start_scene_requested.emit(scene_id)


func _on_test_action_pressed(action_id: String) -> void:
	test_action.emit(action_id)


func open_menu() -> void:
	if menu_open:
		return
	if phone != null and phone.is_open():
		phone.close()
	menu_open = true
	menu_root.visible = true
	refresh_save_status()
	menu_opened.emit()
	modal_changed.emit(true)


func close_menu() -> void:
	if not menu_open:
		return
	menu_open = false
	menu_root.visible = false
	modal_changed.emit(is_modal_open())


func is_modal_open() -> bool:
	return menu_open or (phone != null and phone.is_open())


func refresh_save_status() -> void:
	if menu_status == null:
		return
	if GameState.has_save():
		menu_status.text = "Kayıt: var (bellekte: Sahne %d, %d bayrak)" % [GameState.scene_id, GameState.flags.size()]
	else:
		menu_status.text = "Kayıt: yok (bellekte: Sahne %d, %d bayrak)" % [GameState.scene_id, GameState.flags.size()]


func set_menu_status(text: String) -> void:
	if menu_status != null:
		menu_status.text = text


func set_story_mode(active: bool) -> void:
	story_active = active
	if scene_label != null:
		scene_label.visible = active
	if phone_button != null:
		phone_button.visible = active and _phone_available
	if not active:
		hide_interaction()
		if subtitle != null:
			subtitle.clear()
		if phone != null and phone.is_open():
			phone.close()
		if menu_open:
			menu_open = false
			menu_root.visible = false
			modal_changed.emit(false)


func set_scene_header(text: String) -> void:
	if scene_label != null:
		scene_label.text = text


func set_phone_available(available: bool) -> void:
	_phone_available = available
	if phone_button != null:
		phone_button.visible = story_active and available


func open_phone() -> void:
	if not _phone_available or phone == null:
		return
	if menu_open:
		close_menu()
	phone.open()


func close_phone() -> void:
	if phone != null:
		phone.close()


func _on_phone_opened() -> void:
	phone_visibility_changed.emit(true)
	modal_changed.emit(true)


func _on_phone_closed() -> void:
	phone_visibility_changed.emit(false)
	modal_changed.emit(is_modal_open())


func show_interaction(prompt_text: String, is_hold: bool = false) -> void:
	if interact_button == null:
		return
	_interact_hold = is_hold
	interact_button.text = prompt_text
	interact_button.visible = true
	_interact_bar.visible = is_hold
	set_interact_progress(0.0)


func hide_interaction() -> void:
	if interact_button == null:
		return
	interact_button.visible = false
	_interact_bar.visible = false
	_interact_hold = false
	set_interact_progress(0.0)


func set_interact_progress(progress: float) -> void:
	if _interact_bar == null:
		return
	var p := clampf(progress, 0.0, 1.0)
	var width := maxf(0.0, _interact_bar.size.x - 4.0)
	_interact_fill.size = Vector2(width * p, 6.0)
