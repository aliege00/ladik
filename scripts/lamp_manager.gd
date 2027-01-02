extends Node3D

## Lamba yöneticisi: Pansiyon tavan lambaları + bahçe direk lambaları.
## Gerçek ışık havuzu kullanır: aynı anda en fazla 6 Omni + 2 Spot ışık açıktır
## (soba Omni'si ile toplam 7 Omni). Böylece Mobile renderer'ın "mesh başına en
## fazla 8 omni + 8 spot" sınırı hiçbir mesh'te aşılmaz. Gölge yalnız en yakın
## 2 lambada açıktır.

const POOL_OMNI := 6
const POOL_SPOT := 2
const MAX_SHADOW_LAMPS := 2
const INTERIOR_ENERGY := 1.9
const INTERIOR_RANGE := 7.2
const EXTERIOR_ENERGY := 4.2
const EXTERIOR_RANGE := 22.0
const WARM := Color(1.0, 0.88, 0.68)
const POLE_WARM := Color(1.0, 0.86, 0.62)

var lamps_on := false
var active_omni := 0
var active_spot := 0
var active_shadows := 0
var lamp_count := 0

var _pansiyon: Node = null
var _campus: Node = null
var _player: Node3D = null
var _interior: Array = []     # [{pos: Vector3}]
var _exterior: Array = []     # [{pos: Vector3}]
var _omni_pool: Array[OmniLight3D] = []
var _spot_pool: Array[SpotLight3D] = []
var _active: Array = []


func _ready() -> void:
	_pansiyon = get_node_or_null("../Pansiyon")
	_campus = get_node_or_null("../Campus")
	_player = get_node_or_null("../Player")
	for i in range(POOL_OMNI):
		var l := OmniLight3D.new()
		l.name = "LampOmni_%d" % i
		l.light_color = WARM
		l.omni_range = INTERIOR_RANGE
		l.light_energy = INTERIOR_ENERGY
		l.omni_attenuation = 1.1
		l.light_specular = 0.25
		l.shadow_enabled = false
		l.visible = false
		l.top_level = true
		add_child(l)
		_omni_pool.append(l)
	for i in range(POOL_SPOT):
		var s := SpotLight3D.new()
		s.name = "LampSpot_%d" % i
		s.light_color = POLE_WARM
		s.spot_range = EXTERIOR_RANGE
		s.spot_angle = 58.0
		s.spot_angle_attenuation = 0.9
		s.spot_attenuation = 1.05
		s.light_energy = EXTERIOR_ENERGY
		s.light_specular = 0.2
		s.shadow_enabled = false
		s.visible = false
		s.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		s.top_level = true
		add_child(s)
		_spot_pool.append(s)
	_collect_lamps()
	_update_lights()


func _collect_lamps() -> void:
	_interior.clear()
	_exterior.clear()
	if _pansiyon != null and _pansiyon.has_method("get_lamp_positions"):
		for item in _pansiyon.get_lamp_positions():
			_interior.append({"pos": item["pos"], "range": INTERIOR_RANGE, "energy": INTERIOR_ENERGY, "color": WARM})
	if _campus != null and _campus.has_method("get_lamp_positions"):
		for item in _campus.get_lamp_positions():
			var pos: Vector3 = item["pos"] if item is Dictionary else item
			_exterior.append({"pos": pos, "range": EXTERIOR_RANGE, "energy": EXTERIOR_ENERGY, "color": POLE_WARM})
	lamp_count = _interior.size() + _exterior.size()


func set_lamps_on(on: bool) -> void:
	lamps_on = on
	if _pansiyon != null and _pansiyon.has_method("set_lamp_glow"):
		_pansiyon.set_lamp_glow(on)
	if _campus != null and _campus.has_method("set_lamp_glow"):
		_campus.set_lamp_glow(on)
	_update_lights()


func _process(_delta: float) -> void:
	_update_lights()


func _hide_result() -> void:
	for l in _omni_pool:
		l.visible = false
		l.shadow_enabled = false
	for s in _spot_pool:
		s.visible = false
		s.shadow_enabled = false
	_active.clear()
	active_omni = 0
	active_spot = 0
	active_shadows = 0


func _update_lights() -> void:
	_hide_result()
	if not lamps_on or _player == null:
		return
	var ppos: Vector3 = _player.global_position
	var inside: bool = _pansiyon != null and _pansiyon.is_inside(ppos)
	# İç lambalar: içeride en yakın 6; dışarıda Pansiyon'a 30 m yakınsa en yakın 2.
	var inner_cands: Array = []
	var max_inner := 0
	if inside:
		max_inner = POOL_OMNI
	elif _pansiyon != null and ppos.distance_to(_pansiyon.global_position) < 45.0:
		max_inner = 2
	if max_inner > 0:
		for it in _interior:
			var d: float = ppos.distance_to(it["pos"])
			if d <= float(it["range"]) + 12.0:
				inner_cands.append({"it": it, "d": d})
		inner_cands.sort_custom(func(a, b): return a["d"] < b["d"])
		inner_cands = inner_cands.slice(0, max_inner)
	# Dış direk lambaları: dışarıda en yakın 2 (içeride kapalı).
	var outer_cands: Array = []
	if not inside:
		for it in _exterior:
			var d2: float = ppos.distance_to(it["pos"])
			if d2 <= float(it["range"]) + 14.0:
				outer_cands.append({"it": it, "d": d2})
		outer_cands.sort_custom(func(a, b): return a["d"] < b["d"])
		outer_cands = outer_cands.slice(0, POOL_SPOT)
	for i in range(inner_cands.size()):
		var l: OmniLight3D = _omni_pool[i]
		var it: Dictionary = inner_cands[i]["it"]
		l.global_position = it["pos"]
		l.omni_range = float(it["range"])
		l.light_energy = float(it["energy"])
		l.light_color = it["color"]
		l.visible = true
		_active.append({"light": l, "d": inner_cands[i]["d"]})
		active_omni += 1
	for i in range(outer_cands.size()):
		var s: SpotLight3D = _spot_pool[i]
		var it2: Dictionary = outer_cands[i]["it"]
		s.global_position = (it2["pos"] as Vector3) + Vector3(0.0, 0.35, 0.0)
		s.spot_range = float(it2["range"])
		s.light_energy = float(it2["energy"])
		s.light_color = it2["color"]
		s.visible = true
		_active.append({"light": s, "d": outer_cands[i]["d"]})
		active_spot += 1
	# Gölge yalnız en yakın 2 lambada.
	_active.sort_custom(func(a, b): return a["d"] < b["d"])
	for i in range(mini(MAX_SHADOW_LAMPS, _active.size())):
		_active[i]["light"].shadow_enabled = true
		active_shadows += 1
