extends Node

## Ses yoneticisi (autoload: SoundManager).
## 2D arayuz sesleri ve 3D konumlu sesler calar. Tum sesler CC0 1.0'dir
## (tools/gen_gun1_audio.py ile uretildi, assets/audio/gun1/CREDITS.md).
## Ani yuksek sesli korkutma (jumpscare) tum oyunda en fazla 1 kez calar.

const AUDIO_DIR := "res://assets/audio/gun1/"
const LICENSE := "CC0-1.0"
const CATALOG := {
	"clock_tick": {"file": "clock_tick.wav", "loop": false},
	"cutlery": {"file": "cutlery.wav", "loop": false},
	"door_creak": {"file": "door_creak.wav", "loop": false},
	"drip": {"file": "drip.wav", "loop": false},
	"engine_hum": {"file": "engine_hum.wav", "loop": true},
	"footstep_snow": {"file": "footstep_snow.wav", "loop": false},
	"heartbeat": {"file": "heartbeat.wav", "loop": false},
	"hint": {"file": "hint.wav", "loop": false},
	"jumpscare": {"file": "jumpscare.wav", "loop": false},
	"knock_three": {"file": "knock_three.wav", "loop": false},
	"lamp_buzz": {"file": "lamp_buzz.wav", "loop": true},
	"page": {"file": "page.wav", "loop": false},
	"phone_buzz": {"file": "phone_buzz.wav", "loop": false},
	"radio_static": {"file": "radio_static.wav", "loop": true},
	"school_bell": {"file": "school_bell.wav", "loop": false},
	"van_door": {"file": "van_door.wav", "loop": false},
	"wiper": {"file": "wiper.wav", "loop": false},
}

var last_play_2d := ""
var last_play_3d := ""
var play_2d_count := 0
var play_3d_count := 0
var jumpscare_attempts := 0

var _streams: Dictionary = {}
var _active_3d: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_bus("SFX")
	ensure_bus("Ambience")


func ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)


func stream_for(id: String) -> AudioStream:
	if _streams.has(id):
		return _streams[id] as AudioStream
	if not CATALOG.has(id):
		push_warning("SoundManager: bilinmeyen ses '%s'" % id)
		return null
	var path := AUDIO_DIR + String(CATALOG[id]["file"])
	if not ResourceLoader.exists(path):
		push_warning("SoundManager: ses dosyasi yok '%s'" % path)
		return null
	var st: AudioStream = load(path) as AudioStream
	if st != null:
		_streams[id] = st
	return st


func _make_loop(stream: AudioStream) -> AudioStream:
	var copy: AudioStream = stream.duplicate() as AudioStream
	if copy is AudioStreamWAV:
		var wav := copy as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / 2.0)
	return copy


## Konumsuz (arayuz, ipucu, korkutma) ses calar.
func play_2d(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer:
	var st := stream_for(id)
	if st == null:
		return null
	var player := AudioStreamPlayer.new()
	player.name = "Sfx2D_%s" % id
	player.stream = st
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = "SFX"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	last_play_2d = id
	play_2d_count += 1
	return player


## Dunyada konumlu ses calar. loop=true ise dongu sesi dondurur (durdurmak icin stop_loop).
func play_3d(id: String, position: Vector3, volume_db: float = 0.0, pitch: float = 1.0,
		max_distance: float = 25.0, unit_size: float = 6.0, loop: bool = false) -> AudioStreamPlayer3D:
	var st := stream_for(id)
	if st == null:
		return null
	var player := AudioStreamPlayer3D.new()
	player.name = "Sfx3D_%s" % id
	player.stream = _make_loop(st) if loop else st
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.max_distance = max_distance
	player.unit_size = unit_size
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.bus = "SFX"
	player.top_level = true
	add_child(player)
	player.global_position = position
	if not loop:
		player.finished.connect(player.queue_free)
	player.play()
	last_play_3d = id
	play_3d_count += 1
	_active_3d.append(player)
	return player


func stop_loop(player: AudioStreamPlayer3D) -> void:
	if player != null and is_instance_valid(player):
		player.stop()
		player.queue_free()


func active_3d_count() -> int:
	var count := 0
	for p in _active_3d:
		if p != null and is_instance_valid(p) and not p.is_queued_for_deletion():
			count += 1
	return count


func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.queue_free()
	_active_3d.clear()


## Ani yuksek sesli korkutma: tum oyunda en fazla 1 kez. Ikinci cagri false doner.
func try_jumpscare(id: String = "jumpscare", position: Variant = null, volume_db: float = 4.0) -> bool:
	jumpscare_attempts += 1
	if GameState.get_flag("jumpscare_used", false):
		return false
	GameState.set_flag("jumpscare_used", true)
	if position is Vector3:
		play_3d(id, position as Vector3, volume_db, 1.0, 45.0, 14.0)
	else:
		play_2d(id, volume_db)
	return true
