class_name PhoneUI
extends Control

## Telefon ekrani: mesajlar, ag durumu, pil ve foto galerisi.
## Scene 1 mesajlari, Scene 6 yakalanma, Scene 7 foto icin ortak arayuz.

signal opened()
signal closed()

const MAX_GALLERY := 12

var messages: Array = []
var gallery: Array = []
var _network_label: Label
var _battery_label: Label
var _title_label: Label
var _scroll: ScrollContainer
var _content: VBoxContainer
var _messages_box: VBoxContainer
var _gallery_box: VBoxContainer
var _gallery_label: Label
var _gallery_image: TextureRect
var _gallery_caption: Label
var close_button: Button


func _ready() -> void:
	name = "PhoneUI"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "PhonePanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -245.0
	panel.offset_top = -332.0
	panel.offset_right = 245.0
	panel.offset_bottom = 332.0
	add_child(panel)

	var root := VBoxContainer.new()
	root.name = "Root"
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)

	var status_row := HBoxContainer.new()
	status_row.name = "StatusRow"
	root.add_child(status_row)
	_network_label = Label.new()
	_network_label.name = "NetworkLabel"
	_network_label.text = "SİNYAL: —"
	_network_label.add_theme_font_size_override("font_size", 16)
	_network_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(_network_label)
	_battery_label = Label.new()
	_battery_label.name = "BatteryLabel"
	_battery_label.text = "PİL: %78"
	_battery_label.add_theme_font_size_override("font_size", 16)
	_battery_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_row.add_child(_battery_label)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.text = "MESAJLAR"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	root.add_child(_title_label)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	_scroll.add_child(_content)

	_messages_box = VBoxContainer.new()
	_messages_box.name = "Messages"
	_messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages_box.add_theme_constant_override("separation", 8)
	_content.add_child(_messages_box)

	_gallery_box = VBoxContainer.new()
	_gallery_box.name = "GalleryBox"
	_gallery_box.visible = false
	_gallery_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_box.add_theme_constant_override("separation", 6)
	_content.add_child(_gallery_box)
	_gallery_label = Label.new()
	_gallery_label.name = "GalleryLabel"
	_gallery_label.text = "GALERİ (0)"
	_gallery_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gallery_label.add_theme_font_size_override("font_size", 20)
	_gallery_box.add_child(_gallery_label)
	_gallery_image = TextureRect.new()
	_gallery_image.name = "GalleryImage"
	_gallery_image.custom_minimum_size = Vector2(0.0, 160.0)
	_gallery_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gallery_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gallery_box.add_child(_gallery_image)
	_gallery_caption = Label.new()
	_gallery_caption.name = "GalleryCaption"
	_gallery_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gallery_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gallery_caption.add_theme_font_size_override("font_size", 16)
	_gallery_box.add_child(_gallery_caption)

	close_button = Button.new()
	close_button.name = "PhoneCloseButton"
	close_button.text = "Kapat"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(0.0, 56.0)
	close_button.pressed.connect(close)
	root.add_child(close_button)


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func set_network(text: String, ok: bool = false) -> void:
	if _network_label == null:
		return
	_network_label.text = "SİNYAL: %s" % text
	_network_label.add_theme_color_override("font_color", PixelTheme.ICE if ok else PixelTheme.DANGER)


func set_battery(percent: int) -> void:
	if _battery_label != null:
		_battery_label.text = "PİL: %%%d" % clampi(percent, 0, 100)


func set_title(text: String) -> void:
	if _title_label != null:
		_title_label.text = text


func clear_messages() -> void:
	messages.clear()
	if _messages_box == null:
		return
	for child in _messages_box.get_children():
		_messages_box.remove_child(child)
		child.queue_free()


## Mesaj ekler; durum satiri ornek: "Gönderilemiyor", "İletildi", "".
func add_message(sender: String, text: String, status: String = "") -> int:
	messages.append({"sender": sender, "text": text, "status": status})
	if _messages_box == null:
		return messages.size() - 1
	var bubble := PanelContainer.new()
	bubble.name = "Message_%d" % (messages.size() - 1)
	bubble.add_theme_stylebox_override("panel",
		PixelTheme.panel_box(Color(0.06, 0.13, 0.20, 0.96), PixelTheme.FROST, false))
	_messages_box.add_child(bubble)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	bubble.add_child(box)
	var sender_label := Label.new()
	sender_label.text = sender
	sender_label.add_theme_font_size_override("font_size", 18)
	sender_label.add_theme_color_override("font_color", PixelTheme.ICE)
	box.add_child(sender_label)
	var text_label := Label.new()
	text_label.text = text
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 22)
	box.add_child(text_label)
	if status != "":
		var status_label := Label.new()
		status_label.name = "Status"
		status_label.text = status
		status_label.add_theme_font_size_override("font_size", 16)
		status_label.add_theme_color_override("font_color", PixelTheme.DANGER if status == "Gönderilemiyor" else PixelTheme.MUTED)
		box.add_child(status_label)
	return messages.size() - 1


## Foto galeriye kaydeder (Sahne 7 istege bagli fotograf).
func add_gallery_item(image: Texture2D, caption: String = "") -> int:
	gallery.append({"image": image, "caption": caption})
	if gallery.size() > MAX_GALLERY:
		gallery.pop_front()
	if _gallery_box == null:
		return gallery.size() - 1
	_gallery_box.visible = true
	_gallery_label.text = "GALERİ (%d)" % gallery.size()
	var item: Dictionary = gallery[gallery.size() - 1]
	_gallery_image.texture = item["image"] as Texture2D
	_gallery_caption.text = caption
	return gallery.size() - 1


func gallery_count() -> int:
	return gallery.size()


func clear_gallery() -> void:
	gallery.clear()
	if _gallery_box != null:
		_gallery_box.visible = false
		_gallery_label.text = "GALERİ (0)"
		_gallery_image.texture = null
		_gallery_caption.text = ""
