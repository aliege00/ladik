extends Node3D

## Pansiyon: 3 katlı yatakhane binası. Modüler parçalardan (duvar, kapılı duvar,
## pencereli duvar, zemin, tavan, merdiven, mobilya) kodla kurulur. Ölçüler
## PansiyonConfig içinde. Görünmeyen katlar ve uzak bölümler gizlenir.

const C = preload("res://scripts/pansiyon_config.gd")
const Parts = preload("res://scripts/pansiyon_parts.gd")

const ZONES := ["south", "mid", "north"]
const C_SKIRT := Color(0.33, 0.21, 0.12)
const C_PLAQUE := Color(0.91, 0.87, 0.72)
const WOOD_KINDS := ["cabinet", "cubicle", "desk", "chair", "dining_table", "long_table",
	"bread_rack", "bookshelf", "corridor_cabinet"]

var mats := {}
var furn_mesh := {}
var shell_node: Node3D
var shape_counts := {}
var stats := {}

var _floor_nodes: Array = []
var _floor_zones: Array = []
var _floor_geos: Array = []
var _floor_bodies: Array = []
var _slab_cols: Array = []
var _furn := {}
var _sign_parents: Array = []


func _ready() -> void:
	position = C.WORLD_POSITION
	rotation_degrees = Vector3(0.0, C.WORLD_ROTATION_Y_DEG, 0.0)
	mats = PansiyonMaterials.build()
	furn_mesh = PansiyonFurniture.build_meshes()
	stats = {
		"floors": C.STOREY_COUNT, "dorms": 0, "beds": 0, "cabinets": 0, "cubicles": 0,
		"dining_tables": 0, "dining_chairs": 0, "long_tables": 0, "bread_racks": 0,
		"study_halls": 0, "study_places": 0, "mescit": 0, "bookshelves": 0, "radiators": 0,
		"ground_rooms": C.GROUND_LEFT_ROOMS.size(), "signs": 0, "windows": 0,
		"dining_windows": 0, "corridor_lamps": 0, "stoves": 1,
		"corridor_cabinets": 0, "clocks": 0, "fire_extinguishers": 0, "trash_bins": 0,
		"trays": 0, "pitchers": 0, "serving_counters": 0, "room_numbers": 0, "baseboards": 0,
	}
	_build_shell()
	for level in C.STOREY_COUNT:
		_build_floor(level)
	_commit_furniture()
	_update_visibility(Vector3(C.WORLD_POSITION.x, 50.0, C.WORLD_POSITION.z))


# ---------------------------------------------------------------- sorgular

func is_inside(world_pos: Vector3) -> bool:
	var local := to_local(world_pos)
	if not C.is_in_footprint(local.x, local.z):
		return false
	return local.y > -0.55 and local.y < 10.2


func floor_at(world_pos: Vector3) -> int:
	var local := to_local(world_pos)
	return clampi(int(round(local.y / C.FLOOR_HEIGHT)), 0, C.STOREY_COUNT - 1)


func spawn_world_position() -> Vector3:
	var local := Vector3(C.SPAWN_LOCAL.x, C.SPAWN_LEVEL * C.FLOOR_HEIGHT + C.SPAWN_LOCAL.y, C.SPAWN_LOCAL.z)
	return C.to_world(local)


func spawn_world_yaw() -> float:
	return C.world_yaw(C.SPAWN_YAW_DEG)


func stove_world_position() -> Vector3:
	var local := Vector3(C.STOVE_LOCAL.x, C.SPAWN_LEVEL * C.FLOOR_HEIGHT + C.STOVE_LOCAL.y, C.STOVE_LOCAL.z)
	return C.to_world(local)


func local_point(world_pos: Vector3) -> Vector3:
	return to_local(world_pos)


# ---------------------------------------------------------------- görünürlük

func _zone_key(z: float) -> String:
	if z < C.ZONE_SOUTH_END:
		return "south"
	if z < C.ZONE_MID_END:
		return "mid"
	return "north"


static func _zone_center_z(zk: String) -> float:
	if zk == "south":
		return 13.5
	if zk == "mid":
		return 32.5
	return 52.5


func update_visibility(world_pos: Vector3) -> void:
	_update_visibility(world_pos)


func _update_visibility(world_pos: Vector3) -> void:
	var local := to_local(world_pos)
	var inside := is_inside(world_pos)
	var main_level := clampi(int(round(local.y / C.FLOOR_HEIGHT)), 0, C.STOREY_COUNT - 1)
	for level in _floor_nodes.size():
		var base := level * C.FLOOR_HEIGHT
		var vis := false
		if inside:
			if level == main_level or absf(local.y - base) <= 2.0:
				vis = true
		var fnode: Node3D = _floor_nodes[level]
		if fnode.visible != vis:
			fnode.visible = vis
		# Çarpışmalar, merdivenle geçiş için alt/üst kattaki komşu katlarda da açık kalır;
		# görsel olarak yalnız bulunduğun kat (ve merdiven geçişinde komşusu) çizilir.
		var col_on := inside and (level == main_level or absf(local.y - base) <= C.FLOOR_HEIGHT + 1.4)
		_set_collision_enabled(_floor_bodies[level], col_on)
		if vis:
			var pz := _zone_key(local.z)
			for zk in ZONES:
				var zn: Node3D = _floor_zones[level][zk]
				var dist := Vector2(local.x - 0.6, local.z - _zone_center_z(zk)).length()
				zn.visible = (zk == pz) or dist <= C.ZONE_HIDE_DIST


func _set_collision_enabled(body: StaticBody3D, enabled: bool) -> void:
	if body == null:
		return
	for ch in body.get_children():
		if ch is CollisionShape3D:
			ch.set_deferred("disabled", not enabled)


func _process(_delta: float) -> void:
	var player := get_node_or_null("../Player")
	if player != null:
		_update_visibility(player.global_position)


# ---------------------------------------------------------------- yardımcılar

func _new_floor_geo(level: int, z_for_zone: float) -> PansiyonGeometry:
	return _floor_geos[level][_zone_key(z_for_zone)]


func _furn_add(kind: String, level: int, z: float, pos: Vector3, yaw_deg: float = 0.0,
		scale: Vector3 = Vector3.ONE) -> void:
	var zone := _zone_key(z)
	if not _furn.has(kind):
		_furn[kind] = {}
	if not _furn[kind].has(level):
		_furn[kind][level] = {}
	if not _furn[kind][level].has(zone):
		_furn[kind][level][zone] = []
	var b := Basis.from_euler(Vector3(0.0, deg_to_rad(yaw_deg), 0.0)).scaled(scale)
	_furn[kind][level][zone].append(Transform3D(b, pos))


func _slab_col(level: int, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_slab_cols[level].append({
		"pos": Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
		"size": Vector3(x1 - x0, y1 - y0, z1 - z0),
		"rot": Vector3.ZERO,
	})


func _slab_col_rot(level: int, pos: Vector3, size: Vector3, rot: Vector3) -> void:
	_slab_cols[level].append({"pos": pos, "size": size, "rot": rot})


# ---------------------------------------------------------------- süpürgelik

func _gap_segments(a: float, b: float, gaps: Array) -> Array:
	var sorted: Array = gaps.duplicate()
	sorted.sort_custom(func(p, q): return p[0] < q[0])
	var out: Array = []
	var cur := a
	for g in sorted:
		if g[1] <= cur + 0.001:
			continue
		if g[0] > cur + 0.03:
			out.append([cur, minf(g[0], b)])
		cur = maxf(cur, g[1])
		if cur >= b - 0.001:
			break
	if cur < b - 0.03:
		out.append([cur, b])
	return out


## z boyunca duvar dibine süpürgelik; face_dir = +1 ise oda +x tarafında.
func _skirt_z(geo: PansiyonGeometry, x_face: float, face_dir: float, z0: float, z1: float,
		yb: float, gaps: Array = []) -> void:
	var xa := x_face
	var xb := x_face + face_dir * 0.028
	for s in _gap_segments(z0, z1, gaps):
		geo.add_box("wood", minf(xa, xb), maxf(xa, xb), yb, yb + 0.10, s[0], s[1], C_SKIRT)
		stats["baseboards"] += 1


## x boyunca duvar dibine süpürgelik; face_dir = +1 ise oda +z tarafında.
func _skirt_x(geo: PansiyonGeometry, z_face: float, face_dir: float, x0: float, x1: float,
		yb: float, gaps: Array = []) -> void:
	var za := z_face
	var zb := z_face + face_dir * 0.028
	for s in _gap_segments(x0, x1, gaps):
		geo.add_box("wood", s[0], s[1], yb, yb + 0.10, minf(za, zb), maxf(za, zb), C_SKIRT)
		stats["baseboards"] += 1


func _sign(parent: Node3D, text: String, pos: Vector3, yaw_deg: float) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 48
	lbl.pixel_size = 0.0026
	lbl.modulate = Color(0.12, 0.10, 0.08)
	lbl.outline_size = 0
	lbl.double_sided = true
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	lbl.no_depth_test = false
	parent.add_child(lbl)
	stats["signs"] += 1


static func _win(center: float, width: float, sill: float, height: float, base: float) -> Array:
	return [center - width * 0.5, center + width * 0.5, base + sill, base + sill + height]


# ---------------------------------------------------------------- dış kabuk

func _west_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	var ops: Array = []
	if level == 0:
		for r in C.GROUND_LEFT_ROOMS:
			var w: float = r["window_w"]
			ops.append([r["window_z"] - w * 0.5, r["window_z"] + w * 0.5, b + r["sill"], b + r["sill"] + r["window_h"]])
		for zc in C.DINING_WEST_WINDOW_Z:
			ops.append(_win(zc, C.DINING_WINDOW_W, C.DINING_WINDOW_SILL, C.DINING_WINDOW_H, b))
	else:
		for i in C.SOUTH_DORM_COUNT:
			var zc := C.SOUTH_DORM_Z0 + i * (C.SOUTH_DORM_W + C.DORM_PARTITION) + C.SOUTH_DORM_W * 0.5
			ops.append(_win(zc, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		for i in C.NORTH_DORM_COUNT:
			var zc := C.NORTH_DORM_Z0 + i * (C.NORTH_DORM_W + C.DORM_PARTITION) + C.NORTH_DORM_W * 0.5
			ops.append(_win(zc, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
	ops.append([C.STAIR_WINDOW_Z0, C.STAIR_WINDOW_Z1, b + 1.2, b + 2.6])
	return ops


func _east_south_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	var ops: Array = []
	var arr: Array = C.GROUND_CORRIDOR_WINDOW_Z if level == 0 else C.CORRIDOR_WINDOW_Z
	for zc in arr:
		ops.append(_win(zc, 1.4, 0.95, 1.5, b))
	return ops


func _notch_openings(level: int) -> Array:
	return [_win(4.5, 1.6, 0.95, 1.5, level * C.FLOOR_HEIGHT)]


func _east_north_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	var ops: Array = []
	if level == 0:
		for zc in C.DINING_EAST_WINDOW_Z:
			ops.append(_win(zc, C.DINING_WINDOW_W, C.DINING_WINDOW_SILL, C.DINING_WINDOW_H, b))
	else:
		for i in C.ETUT_HALL_COUNT + C.ETUT_MESCIT_COUNT:
			var zc := C.ETUT_Z0 + i * (C.ETUT_ROOM_W + C.DORM_PARTITION) + C.ETUT_ROOM_W * 0.5
			ops.append(_win(zc, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
	return ops


func _north_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	var ops: Array = []
	if level == 0:
		for xc in C.DINING_NORTH_WINDOW_X:
			ops.append(_win(xc, C.DINING_WINDOW_W, C.DINING_WINDOW_SILL, C.DINING_WINDOW_H, b))
	else:
		ops.append(_win(0.6, 1.8, C.WINDOW_SILL, C.WINDOW_H, b))
		ops.append(_win(-4.5, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		ops.append(_win(4.5, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
	return ops


func _south_openings(level: int) -> Array:
	# Eski güney cephe (z = 0): ek blok eklendikten sonra ek ile ana bina arasındaki iç duvar.
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [[-C.ENTRANCE_W * 0.5, C.ENTRANCE_W * 0.5, b, b + C.ENTRANCE_H],
			_win(C.GROUND_SOUTH_WINDOW_X, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b)]
	return [[C.CORRIDOR_X0, C.CORRIDOR_X1, b, b + C.ENTRANCE_H],
		_win(-4.5, 1.4, C.WINDOW_SILL, C.WINDOW_H, b)]


func _annex_south_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [[C.ANNEX_ENTRANCE_X0, C.ANNEX_ENTRANCE_X1, b, b + C.ENTRANCE_H],
			_win(-2.0, 1.2, 0.95, 1.5, b), _win(3.7, 1.6, 0.95, 1.5, b)]
	return [_win(0.6, 1.6, 0.95, 1.5, b), _win(-2.05, 1.0, 1.3, 1.1, b), _win(3.7, 1.2, 1.3, 1.1, b)]


func _annex_west_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [_win(-1.8, 1.2, 0.95, 1.5, b)]
	return [_win(-1.8, 1.0, 1.3, 1.1, b)]


func _annex_east_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [_win(-1.8, 1.6, 0.95, 1.5, b)]
	return [_win(-1.8, 1.0, 1.3, 1.1, b)]


func _annex_north_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [_win(3.9, 1.2, 0.95, 1.5, b)]
	return []


func _collect_exterior_windows(geo: PansiyonGeometry) -> void:
	# Bütün katların dış pencerelerine cam + çerçeve.
	for level in C.STOREY_COUNT:
		for o in _west_openings(level):
			if _is_window_op(o, level):
				Parts.window_z(geo, C.X_WEST, C.X_W_IN, o[0], o[1], o[2], o[3])
				stats["windows"] += 1
		for o in _east_south_openings(level):
			Parts.window_z(geo, C.X_E_S_IN, C.X_EAST_SOUTH, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
		for o in _notch_openings(level):
			Parts.window_x(geo, C.Z_NOTCH, C.Z_NOTCH + C.WALL_EXT, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
		for o in _east_north_openings(level):
			Parts.window_z(geo, C.X_E_N_IN, C.X_EAST_NORTH, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
		for o in _north_openings(level):
			Parts.window_x(geo, C.Z_N_IN, C.Z_NORTH, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
		for o in _south_openings(level):
			if _is_window_op(o, level):
				Parts.window_x(geo, C.Z_SOUTH, C.Z_S_IN, o[0], o[1], o[2], o[3])
				stats["windows"] += 1
	for level in C.STOREY_COUNT:
		for o in _annex_south_openings(level):
			if _is_window_op(o, level):
				Parts.window_x(geo, C.ANNEX_Z0, C.ANNEX_Z_IN0, o[0], o[1], o[2], o[3])
				stats["windows"] += 1
		for o in _annex_west_openings(level):
			Parts.window_z(geo, C.ANNEX_X0, C.ANNEX_X_IN0, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
		for o in _annex_east_openings(level):
			Parts.window_z(geo, C.ANNEX_X_IN1, C.ANNEX_X1, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
		for o in _annex_north_openings(level):
			Parts.window_x(geo, C.Z_SOUTH, C.Z_S_IN, o[0], o[1], o[2], o[3])
			stats["windows"] += 1
	stats["dining_windows"] = C.DINING_WEST_WINDOW_Z.size() + C.DINING_EAST_WINDOW_Z.size() + C.DINING_NORTH_WINDOW_X.size()


func _is_window_op(op: Array, level: int) -> bool:
	var base := level * C.FLOOR_HEIGHT
	return op[2] > base + 0.06


func _build_shell() -> void:
	shell_node = Node3D.new()
	shell_node.name = "Shell"
	add_child(shell_node)
	var geo := PansiyonGeometry.new()
	var top := C.STOREY_COUNT * C.FLOOR_HEIGHT   # 9.6
	var y0 := -C.FOUNDATION_DEPTH

	var west_ops: Array = []
	var east_south_ops: Array = []
	var notch_ops: Array = []
	var east_north_ops: Array = []
	var north_ops: Array = []
	var south_ops: Array = []
	for level in C.STOREY_COUNT:
		west_ops.append_array(_west_openings(level))
		east_south_ops.append_array(_east_south_openings(level))
		notch_ops.append_array(_notch_openings(level))
		east_north_ops.append_array(_east_north_openings(level))
		north_ops.append_array(_north_openings(level))
		south_ops.append_array(_south_openings(level))

	# Dış duvar kabuğu (kalınlığın dış yarısı) + çarpışma.
	Parts.wall_z(geo, "ext", C.EXT_W_OUT0, C.EXT_W_OUT1, C.Z_SOUTH, C.Z_NORTH, y0, top, west_ops)
	Parts.wall_z(geo, "ext", C.EXT_ES_OUT0, C.EXT_ES_OUT1, C.Z_SOUTH, C.Z_NOTCH + C.EXT_OUTER, y0, top, east_south_ops)
	Parts.wall_x(geo, "ext", C.Z_NOTCH, C.EXT_NOTCH_OUT1, C.EXT_ES_OUT0, C.X_EAST_NORTH, y0, top, notch_ops)
	Parts.wall_z(geo, "ext", C.EXT_EN_OUT0, C.EXT_EN_OUT1, C.Z_NOTCH, C.Z_NORTH, y0, top, east_north_ops)
	Parts.wall_x(geo, "ext", C.EXT_N_OUT0, C.EXT_N_OUT1, C.X_WEST, C.X_EAST_NORTH, y0, top, north_ops)
	Parts.wall_x(geo, "ext", C.Z_SOUTH, C.EXT_S_OUT0 + C.EXT_OUTER, C.X_WEST, C.X_EAST_SOUTH, y0, top, south_ops)

	# Güney ek blok (giriş holü + banyo/tuvalet) dış duvarları.
	var a_west: Array = []
	var a_south: Array = []
	var a_east: Array = []
	var a_north: Array = []
	for level in C.STOREY_COUNT:
		a_west.append_array(_annex_west_openings(level))
		a_south.append_array(_annex_south_openings(level))
		a_east.append_array(_annex_east_openings(level))
		a_north.append_array(_annex_north_openings(level))
	var ax0 := C.ANNEX_X0
	var ax1 := C.ANNEX_X1
	Parts.wall_z(geo, "ext", ax0, ax0 + C.EXT_OUTER, C.ANNEX_Z0, C.Z_SOUTH, y0, top, a_west)
	Parts.wall_x(geo, "ext", C.ANNEX_Z0, C.ANNEX_Z0 + C.EXT_OUTER, ax0, ax1, y0, top, a_south)
	Parts.wall_z(geo, "ext", ax1 - C.EXT_OUTER, ax1, C.ANNEX_Z0, C.Z_SOUTH, y0, top, a_east)
	Parts.wall_x(geo, "ext", C.Z_SOUTH, C.EXT_S_OUT0 + C.EXT_OUTER, C.X_EAST_SOUTH, ax1, y0, top, a_north)

	# Pencere çerçeveleri ve camlar.
	_collect_exterior_windows(geo)

	# Giriş kapısı kasası ve açık kanatlar (yeni giriş: ek bloğun güney duvarı).
	Parts.door_frame_x(geo, C.ANNEX_Z0, C.ANNEX_Z_IN0, C.ANNEX_ENTRANCE_X0, C.ANNEX_ENTRANCE_X1, C.ENTRANCE_H, Parts.C_FRAME_WHITE)
	geo.add_box("wood", C.ANNEX_ENTRANCE_X0 - 0.02, C.ANNEX_ENTRANCE_X0 + 0.03, 0.02, C.ENTRANCE_H - 0.05, C.ANNEX_Z_IN0, C.ANNEX_Z_IN0 + 0.85, Parts.C_BORDO)
	geo.add_box("wood", C.ANNEX_ENTRANCE_X1 - 0.03, C.ANNEX_ENTRANCE_X1 + 0.02, 0.02, C.ENTRANCE_H - 0.05, C.ANNEX_Z_IN0, C.ANNEX_Z_IN0 + 0.85, Parts.C_BORDO)
	# giriş kanatlarının kolları (iç ve dış yüz)
	var ehz := C.ANNEX_Z_IN0 + 0.85 - 0.09
	for ex in [C.ANNEX_ENTRANCE_X0 - 0.02, C.ANNEX_ENTRANCE_X1 + 0.02]:
		geo.add_box("flat", ex - 0.07, ex + 0.07, 1.0, 1.05, ehz - 0.045, ehz + 0.045, Parts.C_STEEL)
		geo.add_box("flat", ex - 0.025, ex + 0.025, 0.92, 1.14, ehz - 0.055, ehz - 0.045, Parts.C_STEEL)

	# Çatı döşemesi ve korkuluk (parapet).
	geo.add_box("concrete", ax0, ax1, top - 0.25, top, C.ANNEX_Z0, C.Z_SOUTH)
	geo.add_box("concrete", C.X_WEST, C.X_EAST_SOUTH, top - 0.25, top, C.Z_SOUTH, C.Z_NOTCH + C.WALL_EXT)
	geo.add_box("concrete", C.X_WEST, C.X_EAST_NORTH, top - 0.25, top, C.Z_NOTCH, C.Z_NORTH)
	var ph := 0.5
	var pt := top + ph
	geo.add_box("ext", C.X_WEST, C.X_W_IN, top, pt, C.Z_SOUTH, C.Z_NORTH)
	geo.add_box("ext", C.X_E_S_IN, C.X_EAST_SOUTH, top, pt, C.Z_SOUTH, C.Z_NOTCH)
	geo.add_box("ext", C.X_E_N_IN, C.X_EAST_NORTH, top, pt, C.Z_NOTCH, C.Z_NORTH)
	geo.add_box("ext", C.X_E_S_IN, C.X_EAST_NORTH, top, pt, C.Z_NOTCH, C.Z_NOTCH + C.WALL_EXT)
	geo.add_box("ext", C.X_WEST, C.X_EAST_NORTH, top, pt, C.Z_N_IN, C.Z_NORTH)
	geo.add_box("ext", C.X_WEST, C.X_EAST_SOUTH, top, pt, C.Z_SOUTH, C.Z_S_IN)
	# ek blok parapetleri
	geo.add_box("ext", ax0, ax0 + C.WALL_EXT, top, pt, C.ANNEX_Z0, C.Z_SOUTH)
	geo.add_box("ext", ax1 - C.WALL_EXT, ax1, top, pt, C.ANNEX_Z0, C.Z_SOUTH)
	geo.add_box("ext", ax0, ax1, top, pt, C.ANNEX_Z0, C.ANNEX_Z0 + C.WALL_EXT)
	geo.add_box("ext", C.X_EAST_SOUTH, ax1, top, pt, C.Z_SOUTH, C.Z_S_IN)

	# Giriş basamakları ve saçak (yeni giriş).
	geo.add_box("concrete", -0.6, 1.8, -0.30, -0.15, C.ANNEX_Z0 - 0.45, C.ANNEX_Z0)
	geo.add_box("concrete", -0.6, 1.8, -1.10, -0.30, C.ANNEX_Z0 - 1.0, C.ANNEX_Z0 - 0.45)
	geo.add_collider(-0.6, 1.8, -1.10, -0.15, C.ANNEX_Z0 - 1.0, C.ANNEX_Z0)
	geo.add_box("concrete", -0.8, 2.0, 2.75, 2.95, C.ANNEX_Z0 - 1.5, C.ANNEX_Z0)

	geo.commit(shell_node, mats, "Shell")
	var body := geo.commit_colliders(shell_node, "ShellBody")
	shape_counts["shell"] = body.get_child_count()


# ---------------------------------------------------------------- kat iskeleti

func _build_floor(level: int) -> void:
	var fnode := Node3D.new()
	fnode.name = "Floor_%d" % level
	add_child(fnode)
	_floor_nodes.append(fnode)
	var zones := {}
	for zk in ZONES:
		var zn := Node3D.new()
		zn.name = "Zone_" + zk
		fnode.add_child(zn)
		zones[zk] = zn
	_floor_zones.append(zones)
	var geos := {}
	for zk in ZONES:
		geos[zk] = PansiyonGeometry.new()
	_floor_geos.append(geos)
	_slab_cols.append([])
	var yb := level * C.FLOOR_HEIGHT
	_build_inner_ext(level, yb)
	if level == 0:
		_build_ground(yb)
	else:
		_build_upper(level, yb)
	_build_stairs(level, yb)
	_build_ceilings(level, yb)
	_commit_floor(level, fnode)


func _inner_wall_z(level: int, key: String, x0: float, x1: float, z_start: float, z_end: float,
		y0: float, y1: float, openings: Array) -> void:
	var geo := _new_floor_geo(level, (z_start + z_end) * 0.5)
	Parts.wall_z(geo, key, x0, x1, z_start, z_end, y0, y1, openings, "", 0.0, y0, false)


func _inner_wall_x(level: int, key: String, z0: float, z1: float, x_start: float, x_end: float,
		y0: float, y1: float, openings: Array) -> void:
	var geo := _new_floor_geo(level, (z0 + z1) * 0.5)
	Parts.wall_x(geo, key, z0, z1, x_start, x_end, y0, y1, openings, "", 0.0, y0, false)


func _build_inner_ext(level: int, yb: float) -> void:
	var y0 := yb
	var y1 := yb + C.CLEAR_HEIGHT
	var dorm_key := "orange" if C.DORM_WALL_ORANGE else "white"
	var west_ops := _west_openings(level)
	var es_ops := _east_south_openings(level)
	var notch_ops := _notch_openings(level)
	var en_ops := _east_north_openings(level)
	var north_ops := _north_openings(level)
	var south_ops := _south_openings(level)

	_inner_wall_z(level, "white" if level == 0 else dorm_key, C.EXT_W_IN0, C.EXT_W_IN1, C.EXT_S_OUT0, 27.25, y0, y1, west_ops)
	_inner_wall_z(level, "white", C.EXT_W_IN0, C.EXT_W_IN1, 27.25, 38.0, y0, y1, west_ops)
	_inner_wall_z(level, "beige" if level == 0 else dorm_key, C.EXT_W_IN0, C.EXT_W_IN1, 38.0, C.EXT_N_OUT1, y0, y1, west_ops)

	_inner_wall_z(level, "white" if level == 0 else dorm_key, C.EXT_ES_IN0, C.EXT_ES_IN1, C.EXT_S_OUT0, 27.25, y0, y1, es_ops)
	_inner_wall_z(level, "white" if level == 0 else dorm_key, C.EXT_ES_IN0, C.EXT_ES_IN1, 27.25, C.Z_NOTCH + C.EXT_OUTER, y0, y1, es_ops)

	_inner_wall_x(level, "white" if level == 0 else "cream", C.EXT_NOTCH_IN0, C.EXT_NOTCH_IN1, C.EXT_ES_IN0, C.EXT_EN_OUT0, y0, y1, notch_ops)

	_inner_wall_z(level, "beige" if level == 0 else "cream", C.EXT_EN_IN0, C.EXT_EN_IN1, C.Z_NOTCH, 38.0, y0, y1, en_ops)
	_inner_wall_z(level, "beige" if level == 0 else "cream", C.EXT_EN_IN0, C.EXT_EN_IN1, 38.0, C.EXT_N_OUT1, y0, y1, en_ops)

	_inner_wall_x(level, "beige" if level == 0 else dorm_key, C.EXT_N_IN0, C.EXT_N_IN1, C.EXT_W_OUT1, C.EXT_EN_OUT0, y0, y1, north_ops)
	_inner_wall_x(level, "white" if level == 0 else dorm_key, C.EXT_S_IN0, C.EXT_S_IN1, C.EXT_W_OUT1, C.EXT_ES_OUT0, y0, y1, south_ops)

	# Güney ek bloğun iç duvar kaplamaları
	var a_side_key := "white" if level == 0 else "tile_white"
	_inner_wall_z(level, a_side_key, C.ANNEX_X0 + C.EXT_OUTER, C.ANNEX_X_IN0, C.ANNEX_Z0 + C.EXT_OUTER, C.EXT_S_IN1, y0, y1, _annex_west_openings(level))
	_inner_wall_z(level, a_side_key, C.ANNEX_X_IN1, C.ANNEX_X1 - C.EXT_OUTER, C.ANNEX_Z0 + C.EXT_OUTER, C.EXT_S_IN1, y0, y1, _annex_east_openings(level))
	_inner_wall_x(level, "white", C.ANNEX_Z0 + C.EXT_OUTER, C.ANNEX_Z_IN0, C.ANNEX_X0 + C.EXT_OUTER, C.ANNEX_X1 - C.EXT_OUTER, y0, y1, _annex_south_openings(level))
	_inner_wall_x(level, "white", C.EXT_S_IN0, C.EXT_S_IN1, C.X_EAST_SOUTH, C.ANNEX_X_IN1, y0, y1, _annex_north_openings(level))


func _commit_floor(level: int, fnode: Node3D) -> void:
	for zk in ZONES:
		var geo: PansiyonGeometry = _floor_geos[level][zk]
		if not geo.is_empty():
			geo.commit(_floor_zones[level][zk], mats, "F%d_%s" % [level, zk])
	var body := StaticBody3D.new()
	body.name = "FloorCollision_%d" % level
	fnode.add_child(body)
	for pop in _slab_cols[level]:
		PansiyonGeometry._spawn_shape(body, pop["pos"], pop["size"], pop["rot"])
	for zk in ZONES:
		var geo: PansiyonGeometry = _floor_geos[level][zk]
		for col in geo.colliders:
			PansiyonGeometry._spawn_shape(body, col["pos"], col["size"], col["rot"])
	_floor_bodies.append(body)
	shape_counts["floor_%d" % level] = body.get_child_count()


func _furniture_material(kind: String) -> Material:
	if kind == "bed":
		return mats["fabric"]
	if kind == "ceil_lamp":
		return mats["light"]
	if kind in WOOD_KINDS:
		return mats["wood"]
	return mats["flat"]


func _commit_furniture() -> void:
	for kind in _furn:
		var mesh: ArrayMesh = furn_mesh.get(kind)
		if mesh == null:
			continue
		var fmat: Material = _furniture_material(kind)
		for level in _furn[kind]:
			for zk in _furn[kind][level]:
				var xf: Array = _furn[kind][level][zk]
				if xf.is_empty():
					continue
				var mmi: MultiMeshInstance3D = PansiyonFurniture.make_multimesh(mesh, fmat, xf)
				mmi.name = "MM_%s_%d_%s" % [kind, level, zk]
				_floor_zones[level][zk].add_child(mmi)


# ---------------------------------------------------------------- tavanlar

func _build_ceilings(level: int, yb: float) -> void:
	var yc := yb + C.CLEAR_HEIGHT
	if level < C.STOREY_COUNT - 1:
		_new_floor_geo(level, 1.0).add_ceiling("white", C.EXT_W_OUT1, C.EXT_ES_OUT0, C.EXT_S_OUT0, 27.25, yc)
		_new_floor_geo(level, 30.0).add_ceiling("white", C.CORRIDOR_X0, C.CORRIDOR_X1, 27.25, C.DINING_Z0, yc)
		_new_floor_geo(level, 30.0).add_ceiling("white", C.EXT_W_OUT1, C.WEST_ROOM_X1, 33.89, C.DINING_Z0, yc)
		_new_floor_geo(level, 36.0).add_ceiling("white", C.CORRIDOR_X1, C.EXT_EN_OUT0, C.EXT_NOTCH_IN0, C.DINING_Z0, yc)
		_new_floor_geo(level, 50.0).add_ceiling("white", C.EXT_W_OUT1, C.EXT_EN_OUT0, C.DINING_Z0, C.EXT_N_IN0, yc)
	else:
		var roof_ceil := C.STOREY_COUNT * C.FLOOR_HEIGHT - C.SLAB
		_new_floor_geo(level, 1.0).add_ceiling("white", C.EXT_W_OUT1, C.EXT_ES_OUT0, C.EXT_S_OUT0, C.Z_NOTCH + C.WALL_EXT, roof_ceil)
		_new_floor_geo(level, 50.0).add_ceiling("white", C.EXT_W_OUT1, C.EXT_EN_OUT0, C.Z_NOTCH, C.EXT_N_IN0, roof_ceil)
		_new_floor_geo(level, -1.6).add_ceiling("white", C.ANNEX_X_IN0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_SOUTH, roof_ceil)
	if level == 1:
		_new_floor_geo(level, -1.6).add_ceiling("white", C.ANNEX_X_IN0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_SOUTH, yc)


# ---------------------------------------------------------------- ZEMİN KAT

func _build_ground(yb: float) -> void:
	var gs := _new_floor_geo(0, 1.0)
	var gm := _new_floor_geo(0, 30.0)
	var gn := _new_floor_geo(0, 50.0)

	# --- Sol kanattaki odalar: bölme duvarları, kapılar, tabelalar ---
	var rooms: Array = C.GROUND_LEFT_ROOMS
	var door_ops: Array = []
	for r in rooms:
		var dz: float = r["door_z"]
		door_ops.append([dz - C.DOOR_W * 0.5, dz + C.DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gs, "white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.Z_S_IN, C.STAIR_Z0 - C.WALL_INT, yb, yb + C.CLEAR_HEIGHT,
		door_ops, "tile_white", C.WAINSCOT_H, yb)
	for r in rooms:
		var dz: float = r["door_z"]
		Parts.door_frame_z(gs, C.WEST_ROOM_X1, C.CORRIDOR_X0, dz - C.DOOR_W * 0.5, dz + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD)
		Parts.open_leaf_z(gs, C.WEST_ROOM_X1, -1.0, dz - C.DOOR_W * 0.5, 0.85, C.DOOR_H - 0.06, Parts.C_DARK_WOOD)
		# Tabela (koridor tarafı, +x'e bakar)
		gs.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, dz - 0.62, dz + 0.62, Color(0.91, 0.87, 0.72))
		_sign(_floor_zones[0]["south"], r["name"], Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, dz), 90.0)
	for i in range(1, rooms.size()):
		var zb: float = float(rooms[i]["z0"]) - C.WALL_INT
		gs.add_box("white", C.EXT_W_IN0, C.WEST_ROOM_X1, yb, yb + C.CLEAR_HEIGHT, zb, zb + C.WALL_INT)
		gs.add_collider(C.EXT_W_IN0, C.WEST_ROOM_X1, yb, yb + C.CLEAR_HEIGHT, zb, zb + C.WALL_INT)
	# Depo ile merdiven arasındaki bölme
	var zb_last := C.STAIR_Z0 - C.WALL_INT
	gs.add_box("white", C.EXT_W_IN0, C.WEST_ROOM_X1, yb, yb + C.CLEAR_HEIGHT, zb_last, C.STAIR_Z0)
	gs.add_collider(C.EXT_W_IN0, C.WEST_ROOM_X1, yb, yb + C.CLEAR_HEIGHT, zb_last, C.STAIR_Z0)

	# --- Merdiven kapısı (zeminden merdivene) ---
	Parts.wall_z(gm, "white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_Z0, C.STAIR_Z1, yb, yb + C.CLEAR_HEIGHT,
		[[C.STAIR_DOOR_Z, C.STAIR_DOOR_Z + C.DOOR_W, yb, yb + C.DOOR_H]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gm, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_DOOR_Z, C.STAIR_DOOR_Z + C.DOOR_W, C.DOOR_H, Parts.C_DARK_WOOD)
	Parts.open_leaf_z(gm, C.WEST_ROOM_X1, -1.0, C.STAIR_DOOR_Z, 0.85, C.DOOR_H - 0.06, Parts.C_DARK_WOOD)

	# --- Yemekhane güney duvarı + giriş ---
	Parts.wall_x(gm, "beige", C.DINING_WALL_Z0, C.DINING_Z0, C.EXT_W_IN0, C.EXT_EN_OUT0, yb, yb + C.CLEAR_HEIGHT,
		[[C.DINING_DOOR_X0, C.DINING_DOOR_X1, yb, yb + C.DINING_DOOR_H]])
	Parts.door_frame_x(gm, C.DINING_WALL_Z0, C.DINING_Z0, C.DINING_DOOR_X0, C.DINING_DOOR_X1, C.DINING_DOOR_H, Parts.C_DARK_WOOD)
	# açık çift kanat (yemekhane içine, +z) + kollar
	gm.add_box("wood", C.DINING_DOOR_X0 - 0.03, C.DINING_DOOR_X0 + 0.02, yb + 0.02, yb + C.DINING_DOOR_H - 0.06, C.DINING_Z0, C.DINING_Z0 + 0.86, Parts.C_DARK_WOOD)
	gm.add_box("wood", C.DINING_DOOR_X1 - 0.02, C.DINING_DOOR_X1 + 0.03, yb + 0.02, yb + C.DINING_DOOR_H - 0.06, C.DINING_Z0, C.DINING_Z0 + 0.86, Parts.C_DARK_WOOD)
	for dx in [C.DINING_DOOR_X0 + 0.02, C.DINING_DOOR_X1 - 0.02]:
		gm.add_box("flat", dx - 0.07, dx + 0.07, yb + 1.0, yb + 1.05, C.DINING_Z0 + 0.72, C.DINING_Z0 + 0.81, Parts.C_STEEL)
	gm.add_box("flat", 0.02, 1.18, yb + 2.46, yb + 2.76, C.DINING_WALL_Z0 - 0.025, C.DINING_WALL_Z0, C_PLAQUE)
	_sign(_floor_zones[0]["mid"], C.DINING_STAIR_SIGN, Vector3(0.6, yb + 2.61, C.DINING_WALL_Z0 - 0.03), 180.0)

	# --- Zeminler ---
	gs.add_floor("tile_red", C.CORRIDOR_X0, C.CORRIDOR_X1, C.Z_S_IN, C.STAIR_Z0, yb)
	gm.add_floor("tile_red", C.CORRIDOR_X0, C.CORRIDOR_X1, C.STAIR_Z0, C.DINING_WALL_Z0, yb)
	gm.add_floor("tile_red", C.CORRIDOR_X1, C.EXT_EN_IN0, C.EXT_NOTCH_IN1, C.DINING_WALL_Z0, yb)
	for r in rooms:
		var fk := "tile_white" if r["id"] == "wc" else "tile_beige"
		gs.add_floor(fk, C.EXT_W_IN1, C.WEST_ROOM_X1, r["z0"], r["z1"], yb)
	gn.add_floor("tile_beige", C.DINING_X0, C.DINING_X1, C.DINING_Z0, C.DINING_Z1, yb)
	# lavabo yeşil halı
	gs.add_floor("carpet", C.CORRIDOR_X0, C.CORRIDOR_X1, C.LAVABO_Z0, C.LAVABO_Z1, yb + 0.006)
	# giriş koridoru duvarları: damalı kaplama (fotoğraf 1)
	gs.add_box("checker", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.03, yb, yb + C.CLEAR_HEIGHT, C.Z_S_IN, C.Z_S_IN + 2.2)
	gs.add_box("checker", C.CORRIDOR_X1 - 0.03, C.CORRIDOR_X1, yb, yb + C.CLEAR_HEIGHT, C.Z_S_IN, C.Z_S_IN + 2.2)
	# merdiven alt sahanlık zeminleri
	gm.add_floor("concrete", C.EXT_W_IN1, C.WEST_ROOM_X1, C.STAIR_Z0, C.STAIR_FLIGHT_Z0, yb)
	gm.add_floor("concrete", -4.0, C.WEST_ROOM_X1, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1, yb)
	gm.add_floor("concrete", C.STAIR_RAIL_X - 0.05, C.STAIR_UP_X0, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1, yb)
	gm.add_floor("concrete", C.EXT_W_IN1, C.WEST_ROOM_X1, C.STAIR_FLIGHT_Z1, C.STAIR_Z1, yb)

	# --- Zemin kat döşeme çarpışmaları (merdiven boşlukları hariç) ---
	_slab_col(0, C.X_WEST, C.X_EAST_SOUTH, -0.3, yb, C.Z_SOUTH, C.STAIR_Z0)
	_slab_col(0, C.X_WEST, C.CORRIDOR_X0, -0.3, yb, C.STAIR_Z0, C.STAIR_FLIGHT_Z0)
	_slab_col(0, C.CORRIDOR_X0, C.X_EAST_SOUTH, -0.3, yb, C.STAIR_Z0, C.STAIR_FLIGHT_Z0)
	_slab_col(0, -4.0, C.X_EAST_SOUTH, -0.3, yb, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1)
	_slab_col(0, C.STAIR_RAIL_X - 0.05, C.STAIR_UP_X0, -0.3, yb, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1)
	_slab_col(0, C.X_WEST, C.X_EAST_NORTH, -0.3, yb, C.STAIR_FLIGHT_Z1, C.Z_NORTH)

	# --- Giriş gökyüzü tavanı + güney ek blok (giriş holü; geniş hol) ---
	gs.add_ceiling("sky", C.CORRIDOR_X0, C.CORRIDOR_X1, C.Z_S_IN, C.ENTRANCE_SKY_CEILING_Z1, yb + C.CLEAR_HEIGHT)
	gs.add_floor("tile_red", C.ANNEX_X_IN0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_SOUTH, yb)
	gs.add_ceiling("sky", C.ANNEX_X_IN0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_SOUTH, yb + C.CLEAR_HEIGHT)
	_furn_add("ceil_lamp", 0, -1.6, Vector3(-1.9, yb + C.CLEAR_HEIGHT - 0.01, -1.6), 0.0)
	_furn_add("ceil_lamp", 0, -1.6, Vector3(3.3, yb + C.CLEAR_HEIGHT - 0.01, -1.6), 0.0)
	_slab_col(0, C.ANNEX_X0, C.ANNEX_X1, -0.3, yb, C.ANNEX_Z0, C.Z_SOUTH)

	# --- Lavabo: ayakkabı dolapları (solda), lavabolar + ayna (sağda) ---
	for i in C.LAVABO_CABINETS:
		var zc := C.LAVABO_Z0 + 0.10 + 0.225 + i * 0.45
		_furn_add("cabinet", 0, zc, Vector3(C.CORRIDOR_X0, yb, zc), 0.0, Vector3(0.9, 1.0, 1.0))
	gs.add_box("flat", C.CORRIDOR_X1 - 0.5, C.CORRIDOR_X1, yb, yb + 0.78, C.LAVABO_Z0 + 0.1, C.LAVABO_Z1 - 0.05, Color(0.86, 0.86, 0.84))
	for i in C.LAVABO_BASINS:
		var zc := C.LAVABO_Z0 + 0.30 + i * 0.5
		_furn_add("counter_basin", 0, zc, Vector3(C.CORRIDOR_X1 - 0.27, yb + 0.78, zc), 0.0, Vector3(1.0, 0.25, 1.0))
	gs.add_box("mirror", C.CORRIDOR_X1 - 0.015, C.CORRIDOR_X1, yb + 1.15, yb + 2.15, C.LAVABO_Z0 + 0.15, C.LAVABO_Z1 - 0.1)
	gs.add_box("flat", C.CORRIDOR_X0 + 0.02, C.CORRIDOR_X0 + 0.045, yb + 2.30, yb + 2.56, C.LAVABO_Z0 - 0.65, C.LAVABO_Z1 + 0.55, Color(0.91, 0.87, 0.72))

	# --- Süpürgelikler (koridor, odalar, giriş holü) ---
	var room_gaps: Array = []
	for r in rooms:
		room_gaps.append([float(r["door_z"]) - 0.57, float(r["door_z"]) + 0.57])
	_skirt_z(gs, C.CORRIDOR_X0, 1.0, C.Z_S_IN, C.STAIR_Z0 - C.WALL_INT, yb, room_gaps)
	_skirt_z(gm, C.CORRIDOR_X0, 1.0, C.STAIR_Z0, C.STAIR_Z1, yb,
		[[C.STAIR_DOOR_Z - 0.07, C.STAIR_DOOR_Z + C.DOOR_W + 0.07]])
	_skirt_z(gs, C.CORRIDOR_X1, -1.0, C.Z_S_IN, C.STAIR_Z0 - C.WALL_INT, yb)
	_skirt_z(gm, C.CORRIDOR_X1, -1.0, C.STAIR_Z0 - C.WALL_INT, C.EXT_NOTCH_IN1, yb)
	for r in rooms:
		var rz0: float = r["z0"]
		var rz1: float = r["z1"]
		_skirt_z(gs, C.EXT_W_IN1, 1.0, rz0, rz1, yb)
		_skirt_z(gs, C.WEST_ROOM_X1, -1.0, rz0, rz1, yb,
			[[float(r["door_z"]) - 0.57, float(r["door_z"]) + 0.57]])
	_skirt_x(gs, C.ANNEX_Z_IN0, 1.0, C.ANNEX_X_IN0, C.ANNEX_X_IN1, yb,
		[[C.ANNEX_ENTRANCE_X0 - 0.10, C.ANNEX_ENTRANCE_X1 + 0.10]])
	_skirt_z(gs, C.ANNEX_X_IN0, 1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	_skirt_z(gs, C.ANNEX_X_IN1, -1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb)

	# --- Odaların mobilyaları ---
	_furnish_ground_rooms(yb)

	# --- Yemekhane mobilyaları ---
	_furnish_dining(yb)

	# --- Koridor ortak eşyaları: bordo dolaplar, saat, yangın tüpü, çöp kovası ---
	_furnish_corridor_common(0, yb, [4.8, 8.2, 13.2, 20.0, 27.25], 9.6)

	# --- Koridor lambaları (görsel) ---
	var lz := 2.5
	while lz < C.DINING_WALL_Z0:
		_furn_add("ceil_lamp", 0, lz, Vector3(0.6, yb + C.CLEAR_HEIGHT - 0.01, lz), 0.0)
		stats["corridor_lamps"] += 1
		lz += 4.5


func _furnish_ground_rooms(yb: float) -> void:
	var gs := _new_floor_geo(0, 1.0)
	for r in C.GROUND_LEFT_ROOMS:
		var z0: float = r["z0"]
		var z1: float = r["z1"]
		var zc := (z0 + z1) * 0.5
		var id: String = r["id"]
		# Pencere altı kalorifer peteği (batı duvarı)
		_furn_add("radiator", 0, zc, Vector3(C.EXT_W_IN1 + 0.07, yb + 0.22, r["window_z"]), 0.0)
		stats["radiators"] += 1
		_furn_add("ceil_lamp", 0, zc, Vector3(-4.5, yb + C.CLEAR_HEIGHT - 0.01, zc), 0.0)
		match id:
			"teachers":
				for i in 4:
					var z := z0 + 1.2 + i * 1.25
					_furn_add("desk", 0, z, Vector3(-4.8, yb, z), 0.0)
					_furn_add("chair", 0, z, Vector3(-5.4, yb, z), 0.0)
					_furn_add("chair", 0, z, Vector3(-4.1, yb, z), 180.0)
				for i in 3:
					_furn_add("cabinet", 0, z0 + 0.5, Vector3(C.EXT_W_IN1, yb, z0 + 0.5 + i * 0.5), 0.0)
			"infirmary":
				_furn_add("bed", 0, z0 + 1.2, Vector3(-6.2, yb, z0 + 1.2), 0.0)
				_furn_add("bed", 0, z0 + 2.1, Vector3(-6.2, yb, z0 + 2.1), 0.0)
				_furn_add("desk", 0, zc, Vector3(-3.0, yb, zc), 0.0)
				_furn_add("chair", 0, zc, Vector3(-3.6, yb, zc), 0.0)
				_furn_add("cabinet", 0, z0 + 0.5, Vector3(C.EXT_W_IN1, yb, z0 + 0.5), 0.0)
			"computer":
				for row in 2:
					for col in 3:
						var x := -6.2 + row * 1.9
						var z := z0 + 1.0 + col * 1.25
						_furn_add("desk", 0, z, Vector3(x, yb, z), 0.0)
						_furn_add("chair", 0, z, Vector3(x - 0.6, yb, z), 0.0)
						gs.add_box("flat", x - 0.06, x + 0.06, yb + 0.76, yb + 1.16, z - 0.24, z + 0.24, Color(0.16, 0.17, 0.2))
			"vice_principal":
				_furn_add("desk", 0, zc, Vector3(-4.6, yb, zc), 0.0)
				_furn_add("chair", 0, zc, Vector3(-5.2, yb, zc), 0.0)
				_furn_add("chair", 0, zc, Vector3(-3.9, yb, zc), 180.0)
				_furn_add("cabinet", 0, z0 + 0.5, Vector3(C.EXT_W_IN1, yb, z0 + 0.5), 0.0)
				_furn_add("cabinet", 0, z0 + 0.5, Vector3(C.EXT_W_IN1, yb, z0 + 1.0), 0.0)
			"wc":
				for i in 2:
					var z := z0 + 0.45 + i * 1.15
					gs.add_box("flat", -6.9, -5.7, yb, yb + 1.9, z + 0.55, z + 0.60, Color(0.62, 0.66, 0.68))
					gs.add_box("flat", -6.9, -5.7, yb, yb + 0.42, z, z + 0.55, Color(0.93, 0.93, 0.91))
					gs.add_collider(-6.9, -5.7, yb, yb + 1.9, z + 0.55, z + 0.60)
				_furn_add("counter_basin", 0, z0 + 1.1, Vector3(C.EXT_W_IN1 + 0.27, yb, z0 + 1.1), 0.0)
			"storage":
				for i in 4:
					var z := z0 + 0.5 + i * 0.55
					_furn_add("bookshelf", 0, z, Vector3(C.EXT_W_IN1 + 0.15, yb, z), 0.0)
					stats["bookshelves"] += 1


func _furnish_dining(yb: float) -> void:
	var gn := _new_floor_geo(0, 50.0)
	var gm := _new_floor_geo(0, 36.0)
	# Düzenli masalar: 4 sütun x 6 sıra = 24 masa, her masa 8 sandalye = 192 sandalye.
	for cx in C.DINING_TABLE_COL_X:
		for row in C.DINING_TABLE_ROWS:
			var z: float = C.DINING_TABLE_ROW_Z0 + row * C.DINING_TABLE_ROW_STEP
			_furn_add("dining_table", 0, z, Vector3(cx, yb, z), 0.0)
			stats["dining_tables"] += 1
			gn.add_collider(cx - 0.4, cx + 0.4, yb, yb + 0.75, z - 1.0, z + 1.0)
			for dz in C.DINING_CHAIR_OFFSETS_Z:
				_furn_add("chair", 0, z, Vector3(cx - 0.64, yb, z + dz), 0.0)
				_furn_add("chair", 0, z, Vector3(cx + 0.64, yb, z + dz), 180.0)
				stats["dining_chairs"] += 2
			# her masada sürahi
			_furn_add("pitcher", 0, z, Vector3(cx, yb + C.DINING_TABLE_SIZE.y, z + 0.55), 0.0)
			stats["pitchers"] += 1
	# Girişin solunda 2 uzun masa + yanlarında ekmek ambarı.
	for zc in C.DINING_LONG_TABLE_Z:
		_furn_add("long_table", 0, zc, Vector3(C.DINING_LONG_TABLE_X, yb, zc), 0.0)
		stats["long_tables"] += 1
		gn.add_collider(C.DINING_LONG_TABLE_X - 0.45, C.DINING_LONG_TABLE_X + 0.45, yb, yb + 0.8, zc - 1.5, zc + 1.5)
		_furn_add("pitcher", 0, zc, Vector3(C.DINING_LONG_TABLE_X, yb + C.DINING_LONG_TABLE_SIZE.y, zc - 0.75), 0.0)
		stats["pitchers"] += 1
		_furn_add("tray", 0, zc, Vector3(C.DINING_LONG_TABLE_X, yb + C.DINING_LONG_TABLE_SIZE.y, zc + 0.85), 0.0)
		stats["trays"] += 4
	for zc in C.BREAD_RACK_Z:
		_furn_add("bread_rack", 0, zc, Vector3(C.BREAD_RACK_X, yb, zc), 0.0)
		stats["bread_racks"] += 1
		gn.add_collider(C.BREAD_RACK_X - 0.25, C.BREAD_RACK_X + 0.25, yb, yb + 1.8, zc - 1.2, zc + 1.2)
	# Aşçı bölümü otomatik kapısı (doğu duvarı; KAPALI, girilmez).
	var dx := C.DINING_X1
	var z0 := C.KITCHEN_DOOR_Z0
	var z1 := C.KITCHEN_DOOR_Z1
	var kh := C.KITCHEN_DOOR_H
	gn.add_box("flat", dx - 0.05, dx, yb, yb + kh, z0 - 0.10, z0, Parts.C_STEEL)
	gn.add_box("flat", dx - 0.05, dx, yb, yb + kh, z1, z1 + 0.10, Parts.C_STEEL)
	gn.add_box("flat", dx - 0.05, dx, yb + kh, yb + kh + 0.12, z0 - 0.10, z1 + 0.10, Parts.C_STEEL)
	gn.add_box("flat", dx - 0.04, dx - 0.01, yb + 0.02, yb + kh - 0.02, z0 + 0.04, (z0 + z1) * 0.5 - 0.025, Parts.C_STEEL)
	gn.add_box("flat", dx - 0.04, dx - 0.01, yb + 0.02, yb + kh - 0.02, (z0 + z1) * 0.5 + 0.025, z1 - 0.04, Parts.C_STEEL)
	gn.add_box("mirror", dx - 0.05, dx - 0.045, yb + 1.15, yb + 1.95, z0 + 0.25, z1 - 0.25)
	gn.add_box("flat", dx - 0.03, dx, yb + kh + 0.18, yb + kh + 0.52, (z0 + z1) * 0.5 - 1.25, (z0 + z1) * 0.5 + 1.25, C_PLAQUE)
	# otomatik kapı kolları (kapalı)
	gn.add_box("flat", dx - 0.075, dx - 0.04, yb + 0.95, yb + 1.45, (z0 + z1) * 0.5 - 0.08, (z0 + z1) * 0.5 - 0.045, Parts.C_STEEL)
	gn.add_box("flat", dx - 0.075, dx - 0.04, yb + 0.95, yb + 1.45, (z0 + z1) * 0.5 + 0.045, (z0 + z1) * 0.5 + 0.08, Parts.C_STEEL)
	_sign(_floor_zones[0]["north"], C.KITCHEN_SIGN, Vector3(dx - 0.04, yb + kh + 0.35, (z0 + z1) * 0.5), -90.0)

	# --- Servis tezgâhı (doğu duvarı, mutfağın kuzeyi) + cam siperlik ---
	var sc_x := C.DINING_X1
	var sc_centers := [56.7, 58.95, 61.2, 63.45]
	for zc in sc_centers:
		_furn_add("serving_counter", 0, zc, Vector3(sc_x, yb, zc), 180.0)
		stats["serving_counters"] += 1
		gn.add_collider(sc_x - 0.68, sc_x, yb, yb + 0.95, zc - 1.1, zc + 1.1)
	var gz0 := 55.56
	var gz1 := 64.60
	gn.add_box("glass", sc_x - 0.52, sc_x - 0.50, yb + 1.02, yb + 1.38, gz0 + 0.04, gz1 - 0.04)
	gn.add_box("flat", sc_x - 0.55, sc_x - 0.47, yb + 1.40, yb + 1.45, gz0, gz1, Parts.C_STEEL)
	for i in 5:
		var pz := lerpf(gz0, gz1, float(i) / 4.0)
		gn.add_box("flat", sc_x - 0.55, sc_x - 0.47, yb + 0.95, yb + 1.42, pz - 0.025, pz + 0.025, Parts.C_STEEL)
	# tezgâhta tepsi yığınları
	for tz in [56.2, 57.2, 58.55, 59.55, 60.8, 61.8, 63.05, 64.05]:
		_furn_add("tray", 0, tz, Vector3(6.80, yb + 0.95, tz), 0.0)
		stats["trays"] += 4
	# yemekhane çöp kovası (kuzeydoğu köşesi)
	_furn_add("trash_bin", 0, 66.4, Vector3(6.72, yb, 66.4), 0.0)
	stats["trash_bins"] += 1
	gn.add_collider(6.55, 6.90, yb, yb + 0.43, 66.23, 66.57)

	# --- Kalorifer petekleri (batı ve kuzey pencere altları) ---
	for zc in C.DINING_WEST_WINDOW_Z:
		_furn_add("radiator", 0, zc, Vector3(C.EXT_W_IN1 + 0.07, yb + 0.22, zc), 0.0)
		stats["radiators"] += 1
	for xc in C.DINING_NORTH_WINDOW_X:
		_furn_add("radiator", 0, xc, Vector3(xc, yb + 0.22, C.Z_N_IN - 0.07), 90.0)
		stats["radiators"] += 1

	# --- Yemekhane süpürgelikleri ---
	_skirt_x(gn, C.DINING_Z0, 1.0, C.DINING_X0, C.DINING_X1, yb,
		[[C.DINING_DOOR_X0 - 0.10, C.DINING_DOOR_X1 + 0.10]])
	_skirt_z(gn, C.EXT_W_IN1, 1.0, C.DINING_Z0, C.Z_N_IN, yb)
	_skirt_z(gn, C.DINING_X1, -1.0, C.DINING_Z0, C.Z_N_IN, yb,
		[[C.KITCHEN_DOOR_Z0 - 0.10, C.KITCHEN_DOOR_Z1 + 0.10]])
	_skirt_x(gn, C.Z_N_IN, -1.0, C.DINING_X0, C.DINING_X1, yb)

	# Tavan lambaları (yemekhane aydınlık).
	for ix in 4:
		for iz in 6:
			var lx := -5.4 + ix * 3.4
			var lz := 40.5 + iz * 4.7
			_furn_add("ceil_lamp", 0, lz, Vector3(lx, yb + C.CLEAR_HEIGHT - 0.01, lz), 0.0)
	# Geniş hol lambası (yemekhane önü)
	_furn_add("ceil_lamp", 0, 36.3, Vector3(4.5, yb + C.CLEAR_HEIGHT - 0.01, 36.3), 0.0)


# ---------------------------------------------------------------- ÜST KATLAR

func _south_dorm_z0(i: int) -> float:
	return C.SOUTH_DORM_Z0 + i * (C.SOUTH_DORM_W + C.DORM_PARTITION)


func _north_dorm_z0(i: int) -> float:
	return C.NORTH_DORM_Z0 + i * (C.NORTH_DORM_W + C.DORM_PARTITION)


func _etut_z0(i: int) -> float:
	return C.ETUT_Z0 + i * (C.ETUT_ROOM_W + C.DORM_PARTITION)


func _build_upper(level: int, yb: float) -> void:
	var gs := _new_floor_geo(level, 1.0)
	var gm := _new_floor_geo(level, 30.0)
	var gn := _new_floor_geo(level, 50.0)
	var dorm_key := "orange" if C.DORM_WALL_ORANGE else "white"
	var y1 := yb + C.CLEAR_HEIGHT

	# --- Güney koridoru ve 7 yatakhane ---
	var south_doors: Array = []
	for i in C.SOUTH_DORM_COUNT:
		var z0 := _south_dorm_z0(i)
		var zc := z0 + C.SOUTH_DORM_W * 0.5
		south_doors.append([zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gs, dorm_key, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.Z_S_IN, C.STAIR_Z0 - C.WALL_INT, yb, y1,
		south_doors, "tile_white", C.WAINSCOT_H, yb)
	for i in C.SOUTH_DORM_COUNT:
		var z0 := _south_dorm_z0(i)
		var zc := z0 + C.SOUTH_DORM_W * 0.5
		Parts.door_frame_z(gs, C.WEST_ROOM_X1, C.CORRIDOR_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
		Parts.open_leaf_z(gs, C.WEST_ROOM_X1, -1.0, zc - C.DOOR_W * 0.5, 0.85, C.DOOR_H - 0.06, Parts.C_DARK_WOOD, yb)
		# oda numarası (koridor tarafı)
		gs.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, zc - 0.30, zc + 0.30, C_PLAQUE)
		_sign(_floor_zones[level][_zone_key(zc)], str(level * 100 + i + 1), Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, zc), 90.0)
		stats["room_numbers"] += 1
		# süpürgelik (oda içi)
		_skirt_z(gs, C.EXT_W_IN1, 1.0, z0, z0 + C.SOUTH_DORM_W, yb)
		_skirt_z(gs, C.WEST_ROOM_X1, -1.0, z0, z0 + C.SOUTH_DORM_W, yb, [[zc - 0.57, zc + 0.57]])
		if i > 0:
			var zb := z0 - C.DORM_PARTITION
			gs.add_box(dorm_key, C.EXT_W_IN0, C.WEST_ROOM_X1, yb, y1, zb, z0)
			gs.add_collider(C.EXT_W_IN0, C.WEST_ROOM_X1, yb, y1, zb, z0)
		gs.add_floor("tile_beige", C.EXT_W_IN1, C.WEST_ROOM_X1, z0, z0 + C.SOUTH_DORM_W, yb)
		_furnish_dorm(level, yb, z0, C.SOUTH_DORM_W, C.SOUTH_DORM_BEDS[i])
	# son yatakhane ile merdiven arası bölme
	var zb_s := C.STAIR_Z0 - C.WALL_INT
	gs.add_box(dorm_key, C.EXT_W_IN0, C.WEST_ROOM_X1, yb, y1, zb_s, C.STAIR_Z0)
	gs.add_collider(C.EXT_W_IN0, C.WEST_ROOM_X1, yb, y1, zb_s, C.STAIR_Z0)

	# --- Merdiven boşluğu / sahanlık duvarı (üst kat açıklığı ile) ---
	Parts.wall_z(gm, "white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_Z0, C.STAIR_Z1, yb, y1,
		[[C.STAIR_OPEN_Z0, C.STAIR_OPEN_Z1, yb, yb + C.DOOR_H]], "", 0.0, yb)
	Parts.door_frame_z(gm, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_OPEN_Z0, C.STAIR_OPEN_Z1, C.DOOR_H, Parts.C_FRAME_WHITE, yb)

	# --- Kuzey koridoru ve 7 yatakhane ---
	gm.add_box(dorm_key, C.EXT_W_IN0, C.CORRIDOR_X0, yb, y1, C.STAIR_Z1, C.DINING_Z0)
	gm.add_collider(C.EXT_W_IN0, C.CORRIDOR_X0, yb, y1, C.STAIR_Z1, C.DINING_Z0)
	var north_doors: Array = []
	for i in C.NORTH_DORM_COUNT:
		var z0 := _north_dorm_z0(i)
		var zc := z0 + C.NORTH_DORM_W * 0.5
		north_doors.append([zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gn, dorm_key, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.DINING_Z0, C.Z_N_IN, yb, y1,
		north_doors, "tile_white", C.WAINSCOT_H, yb)
	for i in C.NORTH_DORM_COUNT:
		var z0 := _north_dorm_z0(i)
		var zc := z0 + C.NORTH_DORM_W * 0.5
		Parts.door_frame_z(gn, C.WEST_ROOM_X1, C.CORRIDOR_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
		Parts.open_leaf_z(gn, C.WEST_ROOM_X1, -1.0, zc - C.DOOR_W * 0.5, 0.85, C.DOOR_H - 0.06, Parts.C_DARK_WOOD, yb)
		# oda numarası (kuzey sıra)
		gn.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, zc - 0.30, zc + 0.30, C_PLAQUE)
		_sign(_floor_zones[level][_zone_key(zc)], str(level * 100 + C.SOUTH_DORM_COUNT + i + 1), Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, zc), 90.0)
		stats["room_numbers"] += 1
		_skirt_z(gn, C.EXT_W_IN1, 1.0, z0, z0 + C.NORTH_DORM_W, yb)
		_skirt_z(gn, C.WEST_ROOM_X1, -1.0, z0, z0 + C.NORTH_DORM_W, yb, [[zc - 0.57, zc + 0.57]])
		if i > 0:
			var zb := z0 - C.DORM_PARTITION
			gn.add_box(dorm_key, C.EXT_W_IN0, C.WEST_ROOM_X1, yb, y1, zb, z0)
			gn.add_collider(C.EXT_W_IN0, C.WEST_ROOM_X1, yb, y1, zb, z0)
		gn.add_floor("tile_beige", C.EXT_W_IN1, C.WEST_ROOM_X1, z0, z0 + C.NORTH_DORM_W, yb)
		_furnish_dorm(level, yb, z0, C.NORTH_DORM_W, C.NORTH_DORM_BEDS[i])

	# --- Etüt bölümü: koridor duvarı + 7 etüt salonu + 1 mescit ---
	var etut_doors: Array = []
	var room_count := C.ETUT_HALL_COUNT + C.ETUT_MESCIT_COUNT
	for i in room_count:
		var z0 := _etut_z0(i)
		var zc := z0 + C.ETUT_ROOM_W * 0.5
		etut_doors.append([zc - C.DOUBLE_DOOR_W * 0.5, zc + C.DOUBLE_DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gm, "cream", C.CORRIDOR_X1, C.ETUT_X0, C.ETUT_Z0, C.DINING_Z0, yb, y1, etut_doors)
	Parts.wall_z(gn, "cream", C.CORRIDOR_X1, C.ETUT_X0, C.DINING_Z0, C.Z_N_IN, yb, y1, etut_doors)
	for i in room_count:
		var z0 := _etut_z0(i)
		var zc := z0 + C.ETUT_ROOM_W * 0.5
		var zone: String = _zone_key(zc)
		var g := _new_floor_geo(level, zc)
		var u0 := zc - C.DOUBLE_DOOR_W * 0.5
		var u1 := zc + C.DOUBLE_DOOR_W * 0.5
		Parts.door_frame_z(g, C.CORRIDOR_X1, C.ETUT_X0, u0, u1, C.DOOR_H, Parts.C_BORDO, yb)
		Parts.open_leaf_z(g, C.ETUT_X0, 1.0, u0, 0.86, C.DOOR_H - 0.06, Parts.C_BORDO, yb)
		Parts.open_leaf_z(g, C.ETUT_X0, 1.0, u1, 0.86, C.DOOR_H - 0.06, Parts.C_BORDO, yb)
		if i > 0:
			var zb := z0 - C.DORM_PARTITION
			g.add_box("cream", C.ETUT_X0, C.EXT_EN_IN0, yb, y1, zb, z0)
			g.add_collider(C.ETUT_X0, C.EXT_EN_IN0, yb, y1, zb, z0)
		var is_mescit := i >= C.ETUT_HALL_COUNT
		g.add_floor("carpet" if is_mescit else "tile_gray", C.ETUT_X0, C.EXT_EN_IN0, z0, z0 + C.ETUT_ROOM_W, yb)
		# Tabela (koridor tarafı, batıya bakar)
		var sign_text: String = C.MESCIT_SIGN if is_mescit else "%s%d" % [C.ETUT_SIGN_PREFIX, i + 1]
		g.add_box("flat", C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, yb + 2.30, yb + 2.56, zc - 0.72, zc + 0.72, C_PLAQUE)
		_sign(_floor_zones[level][zone], sign_text, Vector3(C.CORRIDOR_X1 - 0.03, yb + 2.43, zc), -90.0)
		if is_mescit:
			stats["mescit"] += 1
			_furnish_mescit(level, yb, z0)
		else:
			stats["study_halls"] += 1
			_furnish_etut_hall(level, yb, z0)

	# --- Güney ek blok: koridorun ucunda banyo (sol) + tuvalet (sağ), karşılıklı ---
	var bz := C.ANNEX_DOOR_Z
	gs.add_floor("tile_beige", C.CORRIDOR_X0, C.CORRIDOR_X1, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	gs.add_floor("tile_gray", C.ANNEX_X_IN0, C.WEST_ROOM_X1, C.ANNEX_Z_IN0, C.Z_SOUTH, yb)
	gs.add_floor("tile_gray", C.ETUT_X0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_SOUTH, yb)
	Parts.wall_z(gs, "tile_white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, y1,
		[[bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, yb, yb + C.DOOR_H]])
	Parts.door_frame_z(gs, C.WEST_ROOM_X1, C.CORRIDOR_X0, bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
	Parts.open_leaf_z(gs, C.WEST_ROOM_X1, -1.0, bz - C.DOOR_W * 0.5, 0.85, C.DOOR_H - 0.06, Parts.C_DARK_WOOD, yb)
	gs.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, bz - 0.62, bz + 0.62, C_PLAQUE)
	_sign(_floor_zones[level]["south"], C.ANNEX_SIGN_BATH, Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, bz), 90.0)
	Parts.wall_z(gs, "tile_white", C.CORRIDOR_X1, C.ETUT_X0, C.ANNEX_Z_IN0, C.Z_SOUTH, yb, y1,
		[[bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, yb, yb + C.DOOR_H]])
	Parts.door_frame_z(gs, C.CORRIDOR_X1, C.ETUT_X0, bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
	Parts.open_leaf_z(gs, C.ETUT_X0, 1.0, bz - C.DOOR_W * 0.5, 0.85, C.DOOR_H - 0.06, Parts.C_DARK_WOOD, yb)
	gs.add_box("flat", C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, yb + 2.30, yb + 2.56, bz - 0.62, bz + 0.62, C_PLAQUE)
	_sign(_floor_zones[level]["south"], C.ANNEX_SIGN_WC, Vector3(C.CORRIDOR_X1 - 0.03, yb + 2.43, bz), -90.0)
	# banyo: 2 lavabo + 2 duş kabini
	_furn_add("counter_basin", level, -0.85, Vector3(C.ANNEX_X_IN0 + 0.27, yb, -0.85), 0.0)
	_furn_add("counter_basin", level, -0.3, Vector3(C.ANNEX_X_IN0 + 0.27, yb, -0.3), 0.0)
	for px in [-2.35, -1.55]:
		gs.add_box("flat", px - 0.025, px + 0.025, yb, yb + 1.9, C.ANNEX_Z_IN0 + 0.05, C.ANNEX_Z_IN0 + 0.95, Color(0.80, 0.86, 0.88))
		gs.add_collider(px - 0.025, px + 0.025, yb, yb + 1.9, C.ANNEX_Z_IN0 + 0.05, C.ANNEX_Z_IN0 + 0.95)
	_furn_add("ceil_lamp", level, bz, Vector3(-2.1, yb + C.CLEAR_HEIGHT - 0.01, -2.6), 0.0)
	_furn_add("ceil_lamp", level, bz, Vector3(-2.1, yb + C.CLEAR_HEIGHT - 0.01, -0.8), 0.0)
	# tuvalet: 3 kabin + 1 lavabo
	for i in 3:
		var wx := 2.7 + i * 0.75
		gs.add_box("flat", wx, wx + 0.4, yb, yb + 0.42, C.ANNEX_Z_IN0 + 0.05, C.ANNEX_Z_IN0 + 0.60, Color(0.93, 0.93, 0.91))
		gs.add_box("flat", wx - 0.05, wx + 0.5, yb, yb + 1.9, C.ANNEX_Z_IN0 + 0.95, C.ANNEX_Z_IN0 + 1.0, Color(0.80, 0.86, 0.88))
		gs.add_collider(wx - 0.05, wx + 0.5, yb, yb + 1.9, C.ANNEX_Z_IN0 + 0.95, C.ANNEX_Z_IN0 + 1.0)
	_furn_add("counter_basin", level, -0.6, Vector3(C.ANNEX_X_IN1 - 0.27, yb, -0.6), 180.0)
	_furn_add("ceil_lamp", level, bz, Vector3(3.8, yb + C.CLEAR_HEIGHT - 0.01, -1.7), 0.0)
	_slab_col(level, C.ANNEX_X0, C.ANNEX_X1, yb - 0.3, yb, C.ANNEX_Z0, C.Z_SOUTH)

	# --- Koridor zeminleri ---
	gs.add_floor("tile_beige", C.CORRIDOR_X0, C.CORRIDOR_X1, C.Z_S_IN, C.STAIR_Z0, yb)
	gm.add_floor("tile_beige", C.CORRIDOR_X0, C.CORRIDOR_X1, C.STAIR_Z0, C.ETUT_FLOOR_SWITCH_Z, yb)
	gm.add_floor("tile_gray", C.CORRIDOR_X0, C.CORRIDOR_X1, C.ETUT_FLOOR_SWITCH_Z, C.DINING_Z0, yb)
	gn.add_floor("tile_gray", C.CORRIDOR_X0, C.CORRIDOR_X1, C.DINING_Z0, C.Z_N_IN, yb)

	# --- Merdiven boşluğu zeminleri (sahanlık + yan yürüyüş) ---
	if level == 1:
		gm.add_floor("concrete", C.EXT_W_IN1, C.WEST_ROOM_X1, C.STAIR_Z0, C.STAIR_FLIGHT_Z0, yb)
		gm.add_floor("concrete", -4.0, C.WEST_ROOM_X1, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1, yb)
	gm.add_floor("concrete", C.EXT_W_IN1, C.WEST_ROOM_X1, C.STAIR_FLIGHT_Z1, C.STAIR_Z1, yb)

	# --- Döşeme çarpışmaları ---
	_slab_col(level, C.X_WEST, C.X_EAST_SOUTH, yb - 0.3, yb, C.Z_SOUTH, C.STAIR_Z0)
	if level == 1:
		_slab_col(level, C.X_WEST, C.CORRIDOR_X0, yb - 0.3, yb, C.STAIR_Z0, C.STAIR_FLIGHT_Z0)
		_slab_col(level, -4.0, C.CORRIDOR_X0, yb - 0.3, yb, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1)
		_slab_col(level, C.CORRIDOR_X0, C.X_EAST_SOUTH, yb - 0.3, yb, C.STAIR_Z0, C.STAIR_FLIGHT_Z1)
	_slab_col(level, C.X_WEST, C.X_EAST_NORTH, yb - 0.3, yb, C.STAIR_FLIGHT_Z1, C.Z_NORTH)
	if level == 2:
		_slab_col(level, C.CORRIDOR_X0, C.X_EAST_SOUTH, yb - 0.3, yb, C.STAIR_Z0, C.STAIR_FLIGHT_Z1)
		_slab_col(level, C.X_WEST, C.CORRIDOR_X0, yb - 0.3, yb, C.STAIR_FLIGHT_Z1, C.STAIR_Z1)

	# --- Süpürgelikler (koridor duvarları, banyo/tuvalet önü) ---
	var south_gaps: Array = []
	for i in C.SOUTH_DORM_COUNT:
		var zc := _south_dorm_z0(i) + C.SOUTH_DORM_W * 0.5
		south_gaps.append([zc - 0.57, zc + 0.57])
	_skirt_z(gs, C.CORRIDOR_X0, 1.0, C.Z_S_IN, C.STAIR_Z0 - C.WALL_INT, yb, south_gaps)
	_skirt_z(gm, C.CORRIDOR_X0, 1.0, C.STAIR_Z0, C.STAIR_Z1, yb,
		[[C.STAIR_OPEN_Z0 - 0.07, C.STAIR_OPEN_Z1 + 0.07]])
	var north_gaps: Array = []
	for i in C.NORTH_DORM_COUNT:
		var zc := _north_dorm_z0(i) + C.NORTH_DORM_W * 0.5
		north_gaps.append([zc - 0.57, zc + 0.57])
	_skirt_z(gn, C.CORRIDOR_X0, 1.0, C.DINING_Z0, C.Z_N_IN, yb, north_gaps)
	_skirt_z(gs, C.CORRIDOR_X1, -1.0, C.Z_S_IN, C.STAIR_Z0 - C.WALL_INT, yb)
	_skirt_z(gm, C.CORRIDOR_X1, -1.0, C.STAIR_Z0 - C.WALL_INT, C.ETUT_Z0, yb)
	var etut_gaps: Array = []
	for i in room_count:
		var zc := _etut_z0(i) + C.ETUT_ROOM_W * 0.5
		etut_gaps.append([zc - C.DOUBLE_DOOR_W * 0.5 - 0.07, zc + C.DOUBLE_DOOR_W * 0.5 + 0.07])
	_skirt_z(gm, C.CORRIDOR_X1, -1.0, C.ETUT_Z0, C.DINING_Z0, yb, etut_gaps)
	_skirt_z(gn, C.CORRIDOR_X1, -1.0, C.DINING_Z0, C.Z_N_IN, yb, etut_gaps)
	_skirt_z(gs, C.CORRIDOR_X0, 1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, [[bz - 0.57, bz + 0.57]])
	_skirt_z(gs, C.CORRIDOR_X1, -1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, [[bz - 0.57, bz + 0.57]])

	# --- Koridor ortak eşyaları ---
	_furnish_corridor_common(level, yb, [3.8, 10.6, 17.6, 24.5, 31.2], 7.2)

	# --- Koridor lambaları ---
	var lz := 2.5
	while lz < C.Z_N_IN:
		_furn_add("ceil_lamp", level, lz, Vector3(0.6, yb + C.CLEAR_HEIGHT - 0.01, lz), 0.0)
		stats["corridor_lamps"] += 1
		lz += 4.5


## Her katta koridorun doğu duvarına bordo dolaplar, saat, yangın tüpü ve çöp kovası.
func _furnish_corridor_common(level: int, yb: float, cabinet_zs: Array, trash_z: float) -> void:
	for zc in cabinet_zs:
		_furn_add("corridor_cabinet", level, float(zc), Vector3(1.955, yb, float(zc)), 180.0)
		stats["corridor_cabinets"] += 1
		_slab_col(level, 1.52, 1.955, yb, yb + 1.12, float(zc) - 0.52, float(zc) + 0.52)
	# duvar saati (koridor girişi, üstte)
	_furn_add("wall_clock", level, 0.75, Vector3(1.975, yb + 2.62, 0.75), 180.0)
	stats["clocks"] += 1
	# yangın tüpü (duvara asılı)
	_furn_add("fire_extinguisher", level, 0.75, Vector3(1.955, yb, 0.75), 180.0)
	stats["fire_extinguishers"] += 1
	_slab_col(level, 1.63, 1.955, yb, yb + 0.64, 0.65, 0.85)
	# çöp kovası
	_furn_add("trash_bin", level, trash_z, Vector3(1.75, yb, trash_z), 0.0)
	stats["trash_bins"] += 1
	_slab_col(level, 1.58, 1.92, yb, yb + 0.43, trash_z - 0.17, trash_z + 0.17)


func _furnish_dorm(level: int, yb: float, z0: float, w: float, beds: int) -> void:
	var zc := z0 + w * 0.5
	# Yataklar: 2 sütun (x -8.4..-6.4 ve -6.0..-4.0); 3 veya 2 sıra.
	var rows := 3 if beds >= 6 else 2
	for col_x in [-7.4, -5.0]:
		for i in rows:
			var z := z0 + 0.6 + i * 0.9
			_furn_add("bed", level, z, Vector3(col_x, yb, z), 0.0)
			stats["beds"] += 1
	# 8 dolap: 3 güney duvarı, 3 kuzey duvarı, 2 doğu duvarı (kapının güneyi).
	for px in [-3.6, -3.1, -2.6]:
		_furn_add("cabinet", level, z0 + 0.3, Vector3(px, yb, z0 + 0.02), -90.0)
		stats["cabinets"] += 1
	for px in [-3.6, -3.1, -2.6]:
		_furn_add("cabinet", level, z0 + w - 0.3, Vector3(px, yb, z0 + w - 0.02), 90.0)
		stats["cabinets"] += 1
	_furn_add("cabinet", level, z0 + 0.3, Vector3(C.WEST_ROOM_X1 - 0.01, yb, z0 + 0.3), 180.0)
	_furn_add("cabinet", level, z0 + 0.78, Vector3(C.WEST_ROOM_X1 - 0.01, yb, z0 + 0.78), 180.0)
	stats["cabinets"] += 2
	# Soyunma kabini (kuzey-doğu köşesi)
	_furn_add("cubicle", level, z0 + w - 0.55, Vector3(-1.6, yb, z0 + w - 0.55), 0.0)
	stats["cubicles"] += 1
	# Kalorifer peteği (pencere altı, batı duvarı) + tavan lambası
	_furn_add("radiator", level, zc, Vector3(C.EXT_W_IN1 + 0.07, yb + 0.22, zc), 0.0)
	stats["radiators"] += 1
	_furn_add("ceil_lamp", level, zc, Vector3(-4.5, yb + C.CLEAR_HEIGHT - 0.01, zc), 0.0)
	stats["dorms"] += 1


func _furnish_etut_hall(level: int, yb: float, z0: float) -> void:
	var w := C.ETUT_ROOM_W
	var zc := z0 + w * 0.5
	# 4 x 4 = 16 çalışma yeri
	for col in C.ETUT_GRID:
		var z := z0 + 0.5 + col * 0.9
		for row in C.ETUT_GRID:
			var x := 3.1 + row * 0.9
			_furn_add("desk", level, z, Vector3(x, yb, z), 0.0)
			_furn_add("chair", level, z, Vector3(x - 0.56, yb, z), 0.0)
			stats["study_places"] += 1
	# 2 ahşap kitaplık (doğu duvarı köşeleri, pencere yanları)
	for dz in [0.55, w - 0.55]:
		_furn_add("bookshelf", level, z0 + dz, Vector3(C.EXT_EN_IN0 - 0.15, yb, z0 + dz), 180.0)
		stats["bookshelves"] += 1
	_furn_add("radiator", level, zc, Vector3(C.EXT_EN_IN0 - 0.07, yb + 0.25, zc), 180.0)
	stats["radiators"] += 1
	_furn_add("ceil_lamp", level, z0 + 0.95, Vector3(4.6, yb + C.CLEAR_HEIGHT - 0.01, z0 + 0.95), 0.0)
	_furn_add("ceil_lamp", level, z0 + 2.95, Vector3(4.6, yb + C.CLEAR_HEIGHT - 0.01, z0 + 2.95), 0.0)


func _furnish_mescit(level: int, yb: float, z0: float) -> void:
	var w := C.ETUT_ROOM_W
	var zc := z0 + w * 0.5
	for dz in [0.55, w - 0.55]:
		_furn_add("bookshelf", level, z0 + dz, Vector3(C.EXT_EN_IN0 - 0.15, yb, z0 + dz), 180.0)
		stats["bookshelves"] += 1
	_furn_add("radiator", level, zc, Vector3(C.EXT_EN_IN0 - 0.07, yb + 0.25, zc), 180.0)
	stats["radiators"] += 1
	_furn_add("ceil_lamp", level, zc, Vector3(4.6, yb + C.CLEAR_HEIGHT - 0.01, zc), 0.0)


# ---------------------------------------------------------------- MERDİVEN

func _build_stairs(level: int, yb: float) -> void:
	var gm := _new_floor_geo(level, 30.0)
	var x0 := C.STAIR_UP_X0
	var x1 := C.STAIR_UP_X1
	var z0 := C.STAIR_FLIGHT_Z0
	var z1 := C.STAIR_FLIGHT_Z1
	var steps := C.STAIR_STEPS
	var rise := C.FLOOR_HEIGHT / float(steps)
	var run := (z1 - z0) / float(steps)

	# Basamaklar (görsel) + eğimli rampa çarpışması
	for i in steps:
		var sz0 := z0 + i * run
		var top_y := yb + (i + 1) * rise
		gm.add_box("marble", x0, x1, yb - 0.06, top_y, sz0, sz0 + run)
		if i == 0:
			gm.add_box("concrete", x0, x1, yb - 0.06, yb + rise, z0 - 0.04, z0)
	var rise_total := C.FLOOR_HEIGHT
	var run_total := z1 - z0
	var slope_len := sqrt(run_total * run_total + rise_total * rise_total)
	var angle := atan2(rise_total, run_total)
	var pos := Vector3((x0 + x1) * 0.5, yb + rise_total * 0.5, (z0 + z1) * 0.5)
	_slab_col_rot(level, pos, Vector3(x1 - x0, 0.16, slope_len + 0.12), Vector3(-angle, 0.0, 0.0))

	# Eğimli korkuluk (doğu kenarı) + bordo küpeşte, beyaz dikmeler
	Parts.sloped_railing_z(gm, x1, z0, z1, yb, yb + rise_total, 0.95, true)
	# Batı koruma korkuluğu (boşluk/merdiven kenarı)
	Parts.railing_z(gm, C.STAIR_RAIL_X, z0, z1, yb, C.RAIL_HEIGHT, true)
	gm.add_box("concrete", C.STAIR_RAIL_X - 0.09, C.STAIR_RAIL_X + 0.09, yb - 0.15, yb, z0, z1)

	if level == 0:
		# Bodrum merdiveni: görünür, kapalı (demir kapı) — inilemez.
		var bx0 := C.STAIR_BASEMENT_X0
		var bx1 := C.STAIR_BASEMENT_X1
		for i in steps:
			var sz0 := z0 + i * run
			var top_y := -float(i + 1) * rise
			gm.add_box("concrete", bx0, bx1, -3.3, top_y, sz0, sz0 + run)
		gm.add_box("concrete", bx0, -4.0, -3.45, -3.2, z1, C.STAIR_Z1)
		# demir kapı (kapalı)
		var gz := z0 - 0.02
		gm.add_box("flat", bx0, bx1, 0.0, 0.06, gz - 0.03, gz + 0.03, Parts.C_STEEL)
		gm.add_box("flat", bx0, bx1, C.STAIR_GATE_H - 0.06, C.STAIR_GATE_H, gz - 0.03, gz + 0.03, Parts.C_STEEL)
		var bars := 12
		for i in bars + 1:
			var x := bx0 + (bx1 - bx0) * float(i) / float(bars)
			gm.add_box("flat", x - 0.02, x + 0.02, 0.0, C.STAIR_GATE_H, gz - 0.025, gz + 0.025, Parts.C_STEEL)
		gm.add_collider(bx0, bx1, yb, yb + C.STAIR_GATE_H, gz - 0.06, gz + 0.06)
		_sign(_floor_zones[0]["mid"], C.STAIR_SIGN_CLOSED, Vector3((bx0 + bx1) * 0.5, yb + C.STAIR_GATE_H + 0.22, gz - 0.05), 180.0)
		# kuzeydeki açık alan ile merdiven boşluğu arasında korkuluk
		Parts.railing_x(gm, z1, C.EXT_W_IN1 + 0.05, x1, yb, C.RAIL_HEIGHT, true)
	elif level == 1:
		# Alt sahanlığın kuzey kenarı (boşluğa karşı) korkuluk
		Parts.railing_x(gm, z0, C.EXT_W_IN1 + 0.05, C.STAIR_RAIL_X + 0.05, yb, C.RAIL_HEIGHT, true)
		# Üst sahanlığın güney kenarı: merdiven inişinin batısı korkulukla kapalı,
		# merdiven ağzı (x0..x1) açık.
		Parts.railing_x(gm, z1, C.EXT_W_IN1 + 0.05, x0, yb, C.RAIL_HEIGHT, true)
		gm.add_box("concrete", C.EXT_W_IN1 + 0.05, x0, yb - 0.15, yb, z1 - 0.09, z1 + 0.09)
	else:
		# 2. kat üst sahanlığı: merdiven boşluğuna karşı korkuluklar
		Parts.railing_x(gm, z1, C.EXT_W_IN1 + 0.05, x0, yb, C.RAIL_HEIGHT, true)
		Parts.railing_x(gm, z1, x1, C.WEST_ROOM_X1, yb, C.RAIL_HEIGHT, true)
		gm.add_box("concrete", C.EXT_W_IN1 + 0.05, x0, yb - 0.15, yb, z1 - 0.09, z1 + 0.09)
