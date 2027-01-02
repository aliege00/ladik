extends Node

## Gun 1 (Yesilpinar Fen Lisesi) oyun durumu:
## sahne numarasi, bayraklar ve JSON kayit dosyasi. Autoload: GameState.

signal scene_changed(scene_id: int)
signal flags_changed()
signal flag_changed(flag_name: String, value: Variant)
signal saved()
signal loaded()
signal save_failed(reason: String)

const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://gun1_save.json"

var scene_id := 0
var day := 1
var flags: Dictionary = {}
var save_path := DEFAULT_SAVE_PATH


func reset_run(new_scene_id: int = 0, save_now: bool = false) -> void:
	scene_id = new_scene_id
	day = 1
	flags = {}
	scene_changed.emit(scene_id)
	flags_changed.emit()
	if save_now:
		save_game()


func start_scene(new_scene_id: int, save_now: bool = true) -> void:
	scene_id = new_scene_id
	scene_changed.emit(scene_id)
	if save_now:
		save_game()


func set_flag(flag_name: String, value: Variant = true) -> void:
	if flags.has(flag_name) and flags[flag_name] == value:
		return
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)
	flags_changed.emit()


func get_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return flags.get(flag_name, default_value)


func has_flag(flag_name: String) -> bool:
	if not flags.has(flag_name):
		return false
	var value: Variant = flags[flag_name]
	if value is bool:
		return value as bool
	if value == null:
		return false
	if value is String:
		return (value as String) != ""
	if value is int or value is float:
		return float(value) != 0.0
	return true


func clear_flag(flag_name: String) -> void:
	if flags.erase(flag_name):
		flag_changed.emit(flag_name, false)
		flags_changed.emit()


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"scene_id": scene_id,
		"day": day,
		"flags": flags.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	if not data.has("scene_id") or not data.has("flags"):
		return false
	if not (data["flags"] is Dictionary):
		return false
	scene_id = int(data.get("scene_id", 0))
	day = int(data.get("day", 1))
	flags = {}
	for key in data["flags"]:
		flags[String(key)] = data["flags"][key]
	scene_changed.emit(scene_id)
	flags_changed.emit()
	return true


func save_game(path: String = "") -> bool:
	var target := save_path if path == "" else path
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		var reason := "Dosya yazılamadı: %s" % target
		save_failed.emit(reason)
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	saved.emit()
	return true


func load_game(path: String = "") -> bool:
	var target := save_path if path == "" else path
	if not FileAccess.file_exists(target):
		return false
	var text := FileAccess.get_file_as_string(target)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	if not from_dict(parsed as Dictionary):
		return false
	loaded.emit()
	return true


func has_save(path: String = "") -> bool:
	return FileAccess.file_exists(save_path if path == "" else path)


func delete_save(path: String = "") -> bool:
	var target := save_path if path == "" else path
	if not FileAccess.file_exists(target):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(target)) == OK
