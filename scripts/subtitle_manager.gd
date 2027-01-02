class_name SubtitleManager
extends PanelContainer

## Altyazi kutusu: satirlari sirayla, sureli gosterir.

signal line_shown(text: String, duration: float)
signal queue_empty()

const DEFAULT_DURATION := 3.5

var queue: Array = []
var current_text := ""
var _timer := 0.0
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_label = Label.new()
	_label.name = "SubtitleLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 24)
	add_child(_label)


## Altyaziya satir ekler. duration <= 0 ise varsayilan sure kullanilir.
func say(text: String, duration: float = -1.0, speaker: String = "") -> void:
	if text == "":
		return
	var use_duration := DEFAULT_DURATION if duration <= 0.0 else duration
	queue.append({"text": text, "duration": use_duration, "speaker": speaker})
	if _timer <= 0.0:
		_next()


func _next() -> void:
	if queue.is_empty():
		visible = false
		current_text = ""
		_timer = 0.0
		queue_empty.emit()
		return
	var item: Dictionary = queue.pop_front()
	current_text = item["text"]
	var speaker: String = item["speaker"]
	_label.text = ("%s: %s" % [speaker, current_text]) if speaker != "" else current_text
	_timer = float(item["duration"])
	visible = true
	line_shown.emit(_label.text, _timer)


func _process(delta: float) -> void:
	if _timer <= 0.0:
		return
	_timer -= delta
	if _timer <= 0.0:
		_next()


func clear() -> void:
	queue.clear()
	_timer = 0.0
	visible = false
	current_text = ""
	if _label != null:
		_label.text = ""


func is_showing() -> bool:
	return visible and _timer > 0.0


func current() -> String:
	if _label == null or not visible:
		return ""
	return _label.text


func remaining() -> float:
	return maxf(0.0, _timer)
