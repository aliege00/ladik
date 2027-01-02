extends Node3D

## Pansiyon: 3 katlı yatakhane binası. Modüler parçalardan (duvar, kapılı duvar,
## pencereli duvar, zemin, tavan, merdiven, mobilya) kodla kurulur. Ölçüler
## PansiyonConfig içinde. Görünmeyen katlar gizlenir.

const C = preload("res://scripts/pansiyon_config.gd")
const Parts = preload("res://scripts/pansiyon_parts.gd")
const Interact = preload("res://scripts/pansiyon_interactable.gd")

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
var _base_y := 0.0
var _interactables: Array = []
var _window_specs: Array = []
var _shell_door_specs: Array = []
var _door_meshes := {}
var _sash_meshes := {}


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
		"doors_interactive": 0, "windows_interactive": 0, "eaves": 0, "window_trims": 0,
		"ceiling_lamps": 0,
	}
	_build_shell()
	for level in C.STOREY_COUNT:
		_build_floor(level)
	_build_interactive_windows()
	_build_shell_doors()
	_commit_furniture()
	stats["ceiling_lamps"] = get_lamp_positions().size()
	_update_visibility(Vector3(C.WORLD_POSITION.x, 50.0, C.WORLD_POSITION.z))


# ---------------------------------------------------------------- sorgular

func is_inside(world_pos: Vector3) -> bool:
	var local := to_local(world_pos)
	if not C.is_in_footprint(local.x, local.z):
		return false
	return local.y > -1.2 and local.y < 10.2


func floor_at(world_pos: Vector3) -> int:
	var local := to_local(world_pos)
	return clampi(int(round(local.y / C.FLOOR_HEIGHT)), 0, C.STOREY_COUNT - 1)


## Gercek isik kaynagi olacak tavan lambalarinin dunya konumlari.
func get_lamp_positions() -> Array:
	var out: Array = []
	if not _furn.has("ceil_lamp"):
		return out
	for level in _furn["ceil_lamp"]:
		for zk in _furn["ceil_lamp"][level]:
			for xf in _furn["ceil_lamp"][level][zk]:
				out.append({"pos": to_global(xf.origin), "level": level, "zone": zk})
	return out


## Lamba panellerinin parlakligi (acik/kapali).
func set_lamp_glow(on: bool) -> void:
	if mats.has("light"):
		var m: StandardMaterial3D = mats["light"]
		m.albedo_color = Color(1.0, 0.94, 0.80) if on else Color(0.42, 0.44, 0.48)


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


## Oyuncuya en yakın kapı/pencere etkileşimi (yoksa null).
func nearest_interactable(world_pos: Vector3, max_dist: float = 2.6):
	var best = null
	var best_d := max_dist
	for it in _interactables:
		if not is_instance_valid(it):
			continue
		var d: float = world_pos.distance_to(it.world_center())
		if d < best_d:
			best_d = d
			best = it
	return best


func interactable_count() -> int:
	return _interactables.size()


# ---------------------------------------------------------------- görünürlük

func _zone_key(z: float) -> String:
	if z < C.ZONE_SOUTH_END:
		return "south"
	if z < C.ZONE_MID_END:
		return "mid"
	return "north"


static func _zone_center_z(zk: String) -> float:
	if zk == "south":
		return 14.5
	if zk == "mid":
		return 38.5
	return 67.5


func update_visibility(world_pos: Vector3) -> void:
	_update_visibility(world_pos)


func _update_visibility(world_pos: Vector3) -> void:
	var inside := is_inside(world_pos)
	# İçerideyken bütün katlar ve bölgeler görünür kalır: merdiven ve üst katta
	# alt kat/komşu kat kaybolmaz. Çarpışmalar da bütün katlarda açık kalır.
	for level in _floor_nodes.size():
		var fnode: Node3D = _floor_nodes[level]
		if fnode.visible != inside:
			fnode.visible = inside
		_set_collision_enabled(_floor_bodies[level], inside)
		if inside:
			for zk in ZONES:
				var zn: Node3D = _floor_zones[level][zk]
				if not zn.visible:
					zn.visible = true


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


## z0 < z1 olacak şekilde eğimli rampa çarpışması ekler; üst yüzey (z_a, y_a)-(z_b, y_b) doğrusu üzerindedir.
func _ramp_collider_geo(geo: PansiyonGeometry, x0: float, x1: float,
		z_a: float, y_a: float, z_b: float, y_b: float, thick: float = 0.18) -> void:
	var za := z_a
	var ya := y_a
	var zb := z_b
	var yb := y_b
	if zb < za:
		var tz := za
		za = zb
		zb = tz
		var ty := ya
		ya = yb
		yb = ty
	var dy := yb - ya
	var dz := zb - za
	var length := sqrt(dy * dy + dz * dz)
	var angle := atan2(-dy, dz)
	var n := Vector3(0.0, dz, -dy).normalized()
	var mid := Vector3((x0 + x1) * 0.5, (ya + yb) * 0.5, (za + zb) * 0.5)
	var center := mid - n * (thick * 0.5)
	geo.add_collider_rot(center, Vector3(x1 - x0, thick, length), Vector3(angle, 0.0, 0.0))


func _add_box_col(geo: PansiyonGeometry, key: String, x0: float, x1: float, y0: float, y1: float,
		z0: float, z1: float, color: Color = Color.WHITE) -> void:
	geo.add_box(key, x0, x1, y0, y1, z0, z1, color)
	geo.add_collider(x0, x1, y0, y1, z0, z1)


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


func _skirt_z(geo: PansiyonGeometry, x_face: float, face_dir: float, z0: float, z1: float,
		yb: float, gaps: Array = []) -> void:
	var xa := x_face
	var xb := x_face + face_dir * 0.028
	for s in _gap_segments(z0, z1, gaps):
		geo.add_box("wood", minf(xa, xb), maxf(xa, xb), yb, yb + 0.10, s[0], s[1], C_SKIRT)
		stats["baseboards"] += 1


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


# ---------------------------------------------------------------- pencereler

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
		for i in C.SOUTH_BAYS:
			ops.append(_win(C.south_bay_z0(i) + 3.5, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		for i in C.NORTH_BAYS:
			ops.append(_win(C.north_bay_z0(i) + 3.5, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
	ops.append([C.STAIR_WINDOW_Z - 0.6, C.STAIR_WINDOW_Z + 0.6, b + 1.2, b + 2.4])
	return ops


func _east_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	var ops: Array = []
	if level == 0:
		for zc in C.EAST_HALL_WINDOW_Z:
			ops.append(_win(zc, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		ops.append(_win(C.STAIR_EAST_WINDOW_Z, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		for zc in C.DINING_EAST_WINDOW_Z:
			ops.append(_win(zc, C.DINING_WINDOW_W, C.DINING_WINDOW_SILL, C.DINING_WINDOW_H, b))
	else:
		for i in C.SOUTH_BAYS:
			ops.append(_win(C.south_bay_z0(i) + 3.5, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		for i in C.NORTH_BAYS:
			ops.append(_win(C.north_bay_z0(i) + 3.5, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
		ops.append(_win(C.STAIR_EAST_WINDOW_Z, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
	return ops


func _north_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	var ops: Array = []
	if level == 0:
		for xc in C.DINING_NORTH_WINDOW_X:
			ops.append(_win(xc, C.DINING_WINDOW_W, C.DINING_WINDOW_SILL, C.DINING_WINDOW_H, b))
	else:
		for xc in [-5.55, 0.0, 5.55]:
			ops.append(_win(xc, C.WINDOW_W, C.WINDOW_SILL, C.WINDOW_H, b))
	return ops


func _south_main_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	return [
		[C.CORRIDOR_X0, C.CORRIDOR_X1, b, b + C.ENTRANCE_H],
		_win(-7.2, 1.4, C.WINDOW_SILL, C.WINDOW_H, b),
		_win(7.2, 1.4, C.WINDOW_SILL, C.WINDOW_H, b),
	]


func _annex_south_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [[C.ANNEX_ENTRANCE_X0, C.ANNEX_ENTRANCE_X1, b, b + C.ENTRANCE_H],
			_win(C.ANNEX_WIN_S_LEFT_X, 1.2, 0.95, 1.5, b),
			_win(C.ANNEX_WIN_S_RIGHT_X, C.ANNEX_WIN_RIGHT_W, 0.95, 1.5, b)]
	return [_win(C.ANNEX_UPPER_CORRIDOR_WIN_X, 1.2, 0.95, 1.5, b),
		_win(-3.3, 1.0, 1.3, 1.1, b), _win(3.3, 1.0, 1.3, 1.1, b)]


func _annex_west_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [_win(C.ANNEX_SIDE_WIN_Z, 1.2, 0.95, 1.5, b)]
	return [_win(C.ANNEX_SIDE_WIN_Z, 1.0, 1.3, 1.1, b)]


func _annex_east_openings(level: int) -> Array:
	var b := level * C.FLOOR_HEIGHT
	if level == 0:
		return [_win(C.ANNEX_SIDE_WIN_Z, 1.6, 0.95, 1.5, b)]
	return [_win(C.ANNEX_SIDE_WIN_Z, 1.0, 1.3, 1.1, b)]


func _is_window_op(op: Array, level: int) -> bool:
	return float(op[2]) > level * C.FLOOR_HEIGHT + 0.06


func _register_window(level: int, along_z: bool, plane: float, u0: float, u1: float,
		v0: float, v1: float, open_dir: float, zone_z: float) -> void:
	var inset := 0.04
	var sash_w := (u1 - u0) - 0.10
	var y0 := v0 + 0.05
	var y1 := v1 - 0.05
	var pivot: Vector3
	var center: Vector3
	var open_deg: float
	if along_z:
		pivot = Vector3(plane, 0.0, u0 + inset)
		center = Vector3(plane, (v0 + v1) * 0.5, (u0 + u1) * 0.5)
		open_deg = 75.0 * open_dir
	else:
		pivot = Vector3(u0 + inset, 0.0, plane)
		center = Vector3((u0 + u1) * 0.5, (v0 + v1) * 0.5, plane)
		open_deg = -75.0 * open_dir
	_window_specs.append({
		"level": level, "along_z": along_z, "pivot": pivot, "center": center,
		"width": sash_w, "y0": y0, "y1": y1, "open_deg": open_deg, "zone_z": zone_z,
	})


func _add_eaves(geo: PansiyonGeometry, top: float) -> void:
	var over := 0.38
	var y0 := top - 0.20
	var y1 := top - 0.04
	var col := Color(0.84, 0.83, 0.78)
	var boxes := [
		[C.X_WEST - over, C.X_WEST + 0.02, C.Z_SOUTH - over, C.Z_NORTH + over],
		[C.X_EAST - 0.02, C.X_EAST + over, C.Z_SOUTH - over, C.Z_NORTH + over],
		[C.X_WEST - over, C.ANNEX_X0, C.Z_SOUTH - over, C.Z_SOUTH + 0.02],
		[C.ANNEX_X1, C.X_EAST + over, C.Z_SOUTH - over, C.Z_SOUTH + 0.02],
		[C.X_WEST - over, C.X_EAST + over, C.Z_NORTH - 0.02, C.Z_NORTH + over],
		[C.ANNEX_X0 - over, C.ANNEX_X0 + 0.02, C.ANNEX_Z0 - over, C.Z_SOUTH],
		[C.ANNEX_X1 - 0.02, C.ANNEX_X1 + over, C.ANNEX_Z0 - over, C.Z_SOUTH],
		[C.ANNEX_X0 - over, C.ANNEX_X1 + over, C.ANNEX_Z0 - over, C.ANNEX_Z0 + 0.02],
	]
	for b in boxes:
		geo.add_box("flat", b[0], b[1], y0, y1, b[2], b[3], col)
		stats["eaves"] += 1


# ---------------------------------------------------------------- etkileşimli kapı/pencere

func _door_leaf_mesh(along_x: bool, width: float, height: float, color: Color, sign_u: float) -> ArrayMesh:
	var key := "%s_%.3f_%.3f_%s_%.0f" % [str(along_x), width, height, str(color), sign_u]
	if _door_meshes.has(key):
		return _door_meshes[key]
	var g := PansiyonGeometry.new()
	if along_x:
		var xa := minf(0.0, sign_u * width)
		var xb := maxf(0.0, sign_u * width)
		g.add_box("wood", xa, xb, 0.02, height, -0.025, 0.025, color)
		var hx := sign_u * (width - 0.09)
		for s in [-1.0, 1.0]:
			g.add_box("wood", hx - 0.035, hx + 0.035, 0.92, 1.14,
				minf(s * 0.025, s * 0.060), maxf(s * 0.025, s * 0.060), Parts.C_STEEL)
			g.add_box("wood", minf(hx - 0.085, hx + 0.035), maxf(hx - 0.085, hx + 0.035), 1.01, 1.05,
				minf(s * 0.025, s * 0.075), maxf(s * 0.025, s * 0.075), Parts.C_STEEL)
	else:
		var za := minf(0.0, sign_u * width)
		var zb := maxf(0.0, sign_u * width)
		g.add_box("wood", -0.025, 0.025, 0.02, height, za, zb, color)
		var hz := sign_u * (width - 0.09)
		for s in [-1.0, 1.0]:
			g.add_box("wood", minf(s * 0.025, s * 0.060), maxf(s * 0.025, s * 0.060), 0.92, 1.14,
				hz - 0.035, hz + 0.035, Parts.C_STEEL)
			g.add_box("wood", minf(s * 0.025, s * 0.075), maxf(s * 0.025, s * 0.075), 1.01, 1.05,
				minf(hz - 0.085, hz + 0.035), maxf(hz - 0.085, hz + 0.035), Parts.C_STEEL)
	var mesh: ArrayMesh = g._tool("wood").commit()
	_door_meshes[key] = mesh
	return mesh


func _sash_mesh(along_z: bool, width: float, y0: float, y1: float) -> ArrayMesh:
	var key := "%s_%.3f_%.3f_%.3f" % [str(along_z), width, y0, y1]
	if _sash_meshes.has(key):
		return _sash_meshes[key]
	var g := PansiyonGeometry.new()
	var white := Color(0.92, 0.92, 0.90, 1.0)
	var glass := Color(0.72, 0.84, 0.96, 0.30)
	var f := 0.06
	var t := 0.028
	var mid := width * 0.5
	var rail := y0 + (y1 - y0) * 0.64
	if along_z:
		g.add_box("sash", -t, t, y0, y0 + f, 0.0, width, white)
		g.add_box("sash", -t, t, y1 - f, y1, 0.0, width, white)
		g.add_box("sash", -t, t, y0, y1, 0.0, f, white)
		g.add_box("sash", -t, t, y0, y1, width - f, width, white)
		g.add_box("sash", -0.020, 0.020, y0 + f, y1 - f, mid - 0.025, mid + 0.025, white)
		g.add_box("sash", -0.020, 0.020, rail - 0.018, rail + 0.018, f, width - f, white)
		g.add_box("sash", -0.008, 0.008, y0 + f, y1 - f, f, width - f, glass)
	else:
		g.add_box("sash", 0.0, width, y0, y0 + f, -t, t, white)
		g.add_box("sash", 0.0, width, y1 - f, y1, -t, t, white)
		g.add_box("sash", 0.0, f, y0, y1, -t, t, white)
		g.add_box("sash", width - f, width, y0, y1, -t, t, white)
		g.add_box("sash", mid - 0.025, mid + 0.025, y0 + f, y1 - f, -0.020, 0.020, white)
		g.add_box("sash", f, width - f, rail - 0.018, rail + 0.018, -0.020, 0.020, white)
		g.add_box("sash", f, width - f, y0 + f, y1 - f, -0.008, 0.008, glass)
	var mesh: ArrayMesh = g._tool("sash").commit()
	_sash_meshes[key] = mesh
	return mesh


func _attach_door_leaf(it, pivot_pos: Vector3, along_x: bool, width: float,
		height: float, color: Color, sign_u: float, open_angle: float, leaf_name: String) -> void:
	var pivot := AnimatableBody3D.new()
	pivot.name = leaf_name
	pivot.position = pivot_pos
	var mi := MeshInstance3D.new()
	mi.mesh = _door_leaf_mesh(along_x, width, height, color, sign_u)
	mi.material_override = mats["wood"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	if along_x:
		shape.size = Vector3(width, height - 0.02, 0.07)
		cs.position = Vector3(sign_u * width * 0.5, (height + 0.02) * 0.5, 0.0)
	else:
		shape.size = Vector3(0.07, height - 0.02, width)
		cs.position = Vector3(0.0, (height + 0.02) * 0.5, sign_u * width * 0.5)
	cs.shape = shape
	pivot.add_child(cs)
	it.add_leaf(pivot, open_angle)


func _add_door_z(level: int, yb: float, zone: Node3D, wall_x0: float, wall_x1: float,
		u0: float, u1: float, open_dir_sign: float, color: Color, height: float, double: bool, title: String) -> void:
	var xm := (wall_x0 + wall_x1) * 0.5
	var it := Interact.new()
	it.name = "Door_%d_%s" % [level, title.replace(" ", "_")]
	it.kind = "door"
	it.title = title
	it.center_local = Vector3(xm, yb + height * 0.5, (u0 + u1) * 0.5)
	it.ray_axis = "x"
	it.ray_half = 0.7
	zone.add_child(it)
	if double:
		var half := (u1 - u0) * 0.5 - 0.006
		_attach_door_leaf(it, Vector3(xm, yb, u0), false, half, height, color, 1.0,
			deg_to_rad(90.0 * open_dir_sign), "LeafL")
		_attach_door_leaf(it, Vector3(xm, yb, u1), false, half, height, color, -1.0,
			deg_to_rad(-90.0 * open_dir_sign), "LeafR")
	else:
		_attach_door_leaf(it, Vector3(xm, yb, u0), false, u1 - u0, height, color, 1.0,
			deg_to_rad(90.0 * open_dir_sign), "Leaf")
	_interactables.append(it)
	stats["doors_interactive"] += 1


func _add_door_x(level: int, yb: float, zone: Node3D, z0: float, z1: float,
		u0: float, u1: float, open_dir_z: float, color: Color, height: float, double: bool, title: String) -> void:
	var zm := (z0 + z1) * 0.5
	var it := Interact.new()
	it.name = "Door_%d_%s" % [level, title.replace(" ", "_")]
	it.kind = "door"
	it.title = title
	it.center_local = Vector3((u0 + u1) * 0.5, yb + height * 0.5, zm)
	it.ray_axis = "z"
	it.ray_half = 0.7
	zone.add_child(it)
	if double:
		var half := (u1 - u0) * 0.5 - 0.006
		_attach_door_leaf(it, Vector3(u0, yb, zm), true, half, height, color, 1.0,
			deg_to_rad(-90.0 * open_dir_z), "LeafL")
		_attach_door_leaf(it, Vector3(u1, yb, zm), true, half, height, color, -1.0,
			deg_to_rad(90.0 * open_dir_z), "LeafR")
	else:
		_attach_door_leaf(it, Vector3(u0, yb, zm), true, u1 - u0, height, color, 1.0,
			deg_to_rad(-90.0 * open_dir_z), "Leaf")
	_interactables.append(it)
	stats["doors_interactive"] += 1


func _build_interactive_windows() -> void:
	for sp in _window_specs:
		var level: int = sp["level"]
		var zone: Node3D = _floor_zones[level][_zone_key(float(sp["zone_z"]))]
		var it := Interact.new()
		it.kind = "window"
		it.title = "Pencere"
		it.center_local = sp["center"]
		it.ray_axis = "x" if bool(sp["along_z"]) else "z"
		it.ray_half = 0.45
		zone.add_child(it)
		var pivot := AnimatableBody3D.new()
		pivot.name = "Sash"
		pivot.position = sp["pivot"]
		var mi := MeshInstance3D.new()
		mi.mesh = _sash_mesh(bool(sp["along_z"]), float(sp["width"]), float(sp["y0"]), float(sp["y1"]))
		mi.material_override = mats["sash"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var wh: float = float(sp["y1"]) - float(sp["y0"])
		var ww: float = float(sp["width"])
		if bool(sp["along_z"]):
			shape.size = Vector3(0.07, wh, ww)
			cs.position = Vector3(0.0, (float(sp["y0"]) + float(sp["y1"])) * 0.5, ww * 0.5)
		else:
			shape.size = Vector3(ww, wh, 0.07)
			cs.position = Vector3(ww * 0.5, (float(sp["y0"]) + float(sp["y1"])) * 0.5, 0.0)
		cs.shape = shape
		pivot.add_child(cs)
		it.add_leaf(pivot, deg_to_rad(float(sp["open_deg"])))
		_interactables.append(it)
		stats["windows_interactive"] += 1


func _build_shell_doors() -> void:
	for sp in _shell_door_specs:
		_add_door_x(sp["level"], sp["yb"], _floor_zones[sp["level"]][_zone_key(float(sp["zone_z"]))],
			sp["z0"], sp["z1"], sp["u0"], sp["u1"], sp["dir_z"], sp["color"], sp["height"], true, sp["title"])


# ---------------------------------------------------------------- dış kabuk

func _build_shell() -> void:
	shell_node = Node3D.new()
	shell_node.name = "Shell"
	add_child(shell_node)
	var geo := PansiyonGeometry.new()
	var top := C.STOREY_COUNT * C.FLOOR_HEIGHT
	var y0 := -C.FOUNDATION_DEPTH

	var west_ops: Array = []
	var east_ops: Array = []
	var north_ops: Array = []
	var south_ops: Array = []
	var annex_w_ops: Array = []
	var annex_e_ops: Array = []
	var annex_s_ops: Array = []
	for level in C.STOREY_COUNT:
		west_ops.append_array(_west_openings(level))
		east_ops.append_array(_east_openings(level))
		north_ops.append_array(_north_openings(level))
		south_ops.append_array(_south_main_openings(level))
		annex_w_ops.append_array(_annex_west_openings(level))
		annex_e_ops.append_array(_annex_east_openings(level))
		annex_s_ops.append_array(_annex_south_openings(level))

	# Ana bina dış duvarları: dış kabuk (çarpışmasız) + iç kaplama (çarpışmalı).
	Parts.wall_z(geo, "brick", C.EXT_W_OUT0, C.EXT_W_OUT1, C.Z_SOUTH, C.Z_NORTH, y0, top, west_ops, "", 0.0, 0.0, false)
	Parts.wall_z(geo, "white", C.EXT_W_IN0, C.EXT_W_IN1, C.Z_SOUTH, C.Z_NORTH, y0, top, west_ops)
	Parts.wall_z(geo, "brick", C.EXT_E_OUT0, C.EXT_E_OUT1, C.Z_SOUTH, C.Z_NORTH, y0, top, east_ops, "", 0.0, 0.0, false)
	Parts.wall_z(geo, "white", C.EXT_E_IN0, C.EXT_E_IN1, C.Z_SOUTH, C.Z_NORTH, y0, top, east_ops)
	Parts.wall_x(geo, "brick", C.EXT_N_OUT0, C.EXT_N_OUT1, C.X_WEST, C.X_EAST, y0, top, north_ops, "", 0.0, 0.0, false)
	Parts.wall_x(geo, "white", C.EXT_N_IN0, C.EXT_N_IN1, C.X_WEST, C.X_EAST, y0, top, north_ops)
	Parts.wall_x(geo, "brick", C.EXT_S_OUT0, C.EXT_S_OUT1, C.X_WEST, C.X_EAST, y0, top, south_ops, "", 0.0, 0.0, false)
	Parts.wall_x(geo, "white", C.EXT_S_IN0, C.EXT_S_IN1, C.X_WEST, C.X_EAST, y0, top, south_ops)

	# Güney ek blok dış duvarları.
	Parts.wall_z(geo, "brick", C.ANNEX_W_OUT0, C.ANNEX_W_OUT1, C.ANNEX_Z0, C.Z_SOUTH, y0, top, annex_w_ops, "", 0.0, 0.0, false)
	Parts.wall_z(geo, "white", C.ANNEX_W_IN0, C.ANNEX_W_IN1, C.ANNEX_Z0, C.Z_SOUTH, y0, top, annex_w_ops)
	Parts.wall_z(geo, "brick", C.ANNEX_E_OUT0, C.ANNEX_E_OUT1, C.ANNEX_Z0, C.Z_SOUTH, y0, top, annex_e_ops, "", 0.0, 0.0, false)
	Parts.wall_z(geo, "white", C.ANNEX_E_IN0, C.ANNEX_E_IN1, C.ANNEX_Z0, C.Z_SOUTH, y0, top, annex_e_ops)
	Parts.wall_x(geo, "brick", C.ANNEX_S_OUT0, C.ANNEX_S_OUT1, C.ANNEX_X0, C.ANNEX_X1, y0, top, annex_s_ops, "", 0.0, 0.0, false)
	Parts.wall_x(geo, "white", C.ANNEX_S_IN0, C.ANNEX_S_IN1, C.ANNEX_X0, C.ANNEX_X1, y0, top, annex_s_ops)

	# Pencere kasası + iç pervaz + denizlik; cam/kanat etkileşimli düğümde.
	for level in C.STOREY_COUNT:
		for o in _west_openings(level):
			if _is_window_op(o, level):
				Parts.window_z(geo, C.EXT_W_OUT0, C.EXT_W_IN1, o[0], o[1], o[2], o[3])
				Parts.window_trim_z(geo, C.EXT_W_IN1, 1.0, o[0], o[1], o[2], o[3])
				_register_window(level, true, (C.EXT_W_OUT0 + C.EXT_W_IN1) * 0.5, o[0], o[1], o[2], o[3], 1.0, (o[0] + o[1]) * 0.5)
				stats["windows"] += 1; stats["window_trims"] += 1
		for o in _east_openings(level):
			if _is_window_op(o, level):
				Parts.window_z(geo, C.EXT_E_IN0, C.EXT_E_OUT1, o[0], o[1], o[2], o[3])
				Parts.window_trim_z(geo, C.EXT_E_IN0, -1.0, o[0], o[1], o[2], o[3])
				_register_window(level, true, (C.EXT_E_IN0 + C.EXT_E_OUT1) * 0.5, o[0], o[1], o[2], o[3], -1.0, (o[0] + o[1]) * 0.5)
				stats["windows"] += 1; stats["window_trims"] += 1
		for o in _north_openings(level):
			if _is_window_op(o, level):
				Parts.window_x(geo, C.EXT_N_IN0, C.EXT_N_OUT1, o[0], o[1], o[2], o[3])
				Parts.window_trim_x(geo, C.EXT_N_IN0, -1.0, o[0], o[1], o[2], o[3])
				_register_window(level, false, (C.EXT_N_IN0 + C.EXT_N_OUT1) * 0.5, o[0], o[1], o[2], o[3], -1.0, C.Z_NORTH)
				stats["windows"] += 1; stats["window_trims"] += 1
		for o in _south_main_openings(level):
			if _is_window_op(o, level):
				Parts.window_x(geo, C.EXT_S_OUT0, C.EXT_S_IN1, o[0], o[1], o[2], o[3])
				Parts.window_trim_x(geo, C.EXT_S_IN1, 1.0, o[0], o[1], o[2], o[3])
				_register_window(level, false, (C.EXT_S_OUT0 + C.EXT_S_IN1) * 0.5, o[0], o[1], o[2], o[3], 1.0, C.Z_SOUTH)
				stats["windows"] += 1; stats["window_trims"] += 1
		for o in _annex_south_openings(level):
			if _is_window_op(o, level):
				Parts.window_x(geo, C.ANNEX_S_OUT0, C.ANNEX_S_IN1, o[0], o[1], o[2], o[3])
				Parts.window_trim_x(geo, C.ANNEX_S_IN1, 1.0, o[0], o[1], o[2], o[3])
				_register_window(level, false, (C.ANNEX_S_OUT0 + C.ANNEX_S_IN1) * 0.5, o[0], o[1], o[2], o[3], 1.0, C.ANNEX_Z0)
				stats["windows"] += 1; stats["window_trims"] += 1
		for o in _annex_west_openings(level):
			if _is_window_op(o, level):
				Parts.window_z(geo, C.ANNEX_W_OUT0, C.ANNEX_W_IN1, o[0], o[1], o[2], o[3])
				Parts.window_trim_z(geo, C.ANNEX_W_IN1, 1.0, o[0], o[1], o[2], o[3])
				_register_window(level, true, (C.ANNEX_W_OUT0 + C.ANNEX_W_IN1) * 0.5, o[0], o[1], o[2], o[3], 1.0, (o[0] + o[1]) * 0.5)
				stats["windows"] += 1; stats["window_trims"] += 1
		for o in _annex_east_openings(level):
			if _is_window_op(o, level):
				Parts.window_z(geo, C.ANNEX_E_IN0, C.ANNEX_E_OUT1, o[0], o[1], o[2], o[3])
				Parts.window_trim_z(geo, C.ANNEX_E_IN0, -1.0, o[0], o[1], o[2], o[3])
				_register_window(level, true, (C.ANNEX_E_IN0 + C.ANNEX_E_OUT1) * 0.5, o[0], o[1], o[2], o[3], -1.0, (o[0] + o[1]) * 0.5)
				stats["windows"] += 1; stats["window_trims"] += 1
	stats["dining_windows"] = C.DINING_WEST_WINDOW_Z.size() + C.DINING_EAST_WINDOW_Z.size() + C.DINING_NORTH_WINDOW_X.size()

	# Ek blok giriş kapısı kasası; kanatlar etkileşimli çift kapı olarak sonra eklenir.
	Parts.door_frame_x(geo, C.ANNEX_Z0, C.ANNEX_Z_IN0, C.ANNEX_ENTRANCE_X0, C.ANNEX_ENTRANCE_X1, C.ENTRANCE_H, Parts.C_FRAME_WHITE)
	_shell_door_specs.append({"level": 0, "yb": 0.0, "zone_z": C.ANNEX_DOOR_Z, "z0": C.ANNEX_Z0, "z1": C.ANNEX_Z_IN0,
		"u0": C.ANNEX_ENTRANCE_X0, "u1": C.ANNEX_ENTRANCE_X1, "dir_z": 1.0, "color": Parts.C_BORDO,
		"height": C.ENTRANCE_H, "title": "Giriş"})

	# Ana güney duvarındaki koridor geçişi kasaları (her kat).
	for level in C.STOREY_COUNT:
		var b := level * C.FLOOR_HEIGHT
		Parts.door_frame_x(geo, C.Z_SOUTH, C.Z_S_IN, C.CORRIDOR_X0, C.CORRIDOR_X1, C.ENTRANCE_H, Parts.C_FRAME_WHITE, b)

	# Dış giriş basamakları + kesintisiz rampa çarpışması.
	for i in range(1, C.EXT_STEPS + 1):
		var top_step := -i * C.EXT_STEP_RISE
		var z0 := C.ANNEX_Z0 - i * C.EXT_STEP_RUN
		var z1 := z0 + C.EXT_STEP_RUN
		geo.add_box("concrete", -C.EXT_STEP_W * 0.5, C.EXT_STEP_W * 0.5, top_step - C.EXT_STEP_RISE, top_step, z0, z1)
	_ramp_collider_geo(geo, -C.EXT_STEP_W * 0.5, C.EXT_STEP_W * 0.5,
		C.ANNEX_Z0 - C.EXT_STEPS * C.EXT_STEP_RUN, -C.EXT_STEPS * C.EXT_STEP_RISE,
		C.ANNEX_Z0, 0.0)
	# Saçak.
	geo.add_box("concrete", -1.2, 1.2, C.CLEAR_HEIGHT - 0.18, C.CLEAR_HEIGHT, C.ANNEX_Z0 - 0.9, C.ANNEX_Z0)

	# Çatı döşemesi + parapet + çatı kaplaması.
	geo.add_box("concrete", C.ANNEX_X0, C.ANNEX_X1, top - C.SLAB, top, C.ANNEX_Z0, C.Z_SOUTH)
	geo.add_box("concrete", C.X_WEST, C.X_EAST, top - C.SLAB, top, C.Z_SOUTH, C.Z_NORTH)
	geo.add_floor("roof", C.ANNEX_X0, C.ANNEX_X1, C.ANNEX_Z0, C.Z_SOUTH, top + 0.002)
	geo.add_floor("roof", C.X_WEST, C.X_EAST, C.Z_SOUTH, C.Z_NORTH, top + 0.002)
	var ph := 0.5
	var pt := top + ph
	geo.add_box("ext", C.X_WEST, C.X_W_IN, top, pt, C.Z_SOUTH, C.Z_NORTH)
	geo.add_box("ext", C.X_E_IN, C.X_EAST, top, pt, C.Z_SOUTH, C.Z_NORTH)
	geo.add_box("ext", C.X_WEST, C.X_EAST, top, pt, C.EXT_N_IN0, C.Z_NORTH)
	geo.add_box("ext", C.X_WEST, C.X_EAST, top, pt, C.Z_SOUTH, C.Z_S_IN)
	geo.add_box("ext", C.ANNEX_X0, C.ANNEX_W_IN1, top, pt, C.ANNEX_Z0, C.Z_SOUTH)
	geo.add_box("ext", C.ANNEX_E_IN0, C.ANNEX_X1, top, pt, C.ANNEX_Z0, C.Z_SOUTH)
	geo.add_box("ext", C.ANNEX_X0, C.ANNEX_X1, top, pt, C.ANNEX_Z0, C.ANNEX_Z_IN0)
	_add_eaves(geo, top)

	# Güvenlik tabanı: hiçbir yerden dünyadan düşülmez.
	geo.add_box("concrete", C.X_WEST, C.X_EAST, -5.0, -4.6, C.ANNEX_Z0, C.Z_NORTH)
	geo.add_collider(C.X_WEST, C.X_EAST, -5.05, -4.6, C.ANNEX_Z0, C.Z_NORTH)

	geo.commit(shell_node, mats, "Shell")
	# Kabuk gunes/ay isigini keser ve pencere bosluklarindan iceri girer (golge).
	for ch in shell_node.get_children():
		if ch is MeshInstance3D:
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
	_base_y = yb
	if level == 0:
		_build_ground(yb)
	else:
		_build_upper(level, yb)
	_build_stairs(level, yb)
	_build_ceilings(level, yb)
	_commit_floor(level, fnode)


func _commit_floor(level: int, fnode: Node3D) -> void:
	for zk in ZONES:
		var geo: PansiyonGeometry = _floor_geos[level][zk]
		if not geo.is_empty():
			geo.commit(_floor_zones[level][zk], mats, "F%d_%s" % [level, zk])
			# Doseme/duvar/tavan gunes golgesi icin golge uretir; mobilyalar haric.
			for ch in _floor_zones[level][zk].get_children():
				if ch is MeshInstance3D:
					ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var body := StaticBody3D.new()
	body.name = "FloorCollision_%d" % level
	fnode.add_child(body)
	for pop in _slab_cols[level]:
		PansiyonGeometry.spawn_collider(body, pop)
	for zk in ZONES:
		var geo: PansiyonGeometry = _floor_geos[level][zk]
		for col in geo.colliders:
			PansiyonGeometry.spawn_collider(body, col)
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
	var gs := _new_floor_geo(level, 1.0)
	var gm := _new_floor_geo(level, 46.0)
	var gn := _new_floor_geo(level, 60.0)
	var ga := _new_floor_geo(level, -1.6)
	if level < C.STOREY_COUNT - 1:
		gs.add_ceiling("white", C.X_WEST, C.X_EAST, C.Z_SOUTH, C.STAIR_ZONE_Z0, yc)
		gm.add_ceiling("white", C.X_WEST, C.X_EAST, C.STAIR_ZONE_Z0, C.STAIR_FLIGHT_Z0, yc)
		gm.add_ceiling("white", C.STAIR_X1, C.X_EAST, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1, yc)
		gn.add_ceiling("white", C.X_WEST, C.X_EAST, C.STAIR_ZONE_Z1, C.Z_NORTH, yc)
	else:
		gs.add_ceiling("white", C.X_WEST, C.X_EAST, C.Z_SOUTH, C.STAIR_ZONE_Z0, yc)
		gm.add_ceiling("white", C.X_WEST, C.X_EAST, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yc)
		gn.add_ceiling("white", C.X_WEST, C.X_EAST, C.STAIR_ZONE_Z1, C.Z_NORTH, yc)
	ga.add_ceiling("white", C.ANNEX_X_IN0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_SOUTH, yc)


# ---------------------------------------------------------------- ZEMİN KAT

func _build_ground(yb: float) -> void:
	var gs := _new_floor_geo(0, 1.0)
	var gm := _new_floor_geo(0, 46.0)
	var gn := _new_floor_geo(0, 60.0)
	var ga := _new_floor_geo(0, -1.6)
	var y1 := yb + C.CLEAR_HEIGHT

	# Döşeme çarpışmaları (bodrum boşluğu hariç).
	_slab_col(0, C.X_WEST, C.X_EAST, -0.30, 0.0, C.Z_SOUTH, C.STAIR_ZONE_Z0)
	_slab_col(0, C.X_WEST, C.BASEMENT_X0, -0.30, 0.0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1)
	_slab_col(0, C.BASEMENT_X0, C.BASEMENT_X1, -0.30, 0.0, C.STAIR_ZONE_Z0, C.BASEMENT_Z0)
	_slab_col(0, C.BASEMENT_X1, C.X_EAST, -0.30, 0.0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1)
	_slab_col(0, C.X_WEST, C.X_EAST, -0.30, 0.0, C.STAIR_ZONE_Z1, C.Z_NORTH)
	_slab_col(0, C.ANNEX_X0, C.ANNEX_X1, -0.30, 0.0, C.ANNEX_Z0, C.Z_SOUTH)

	# Merdiven bölgesi yapısal döşeme görselleri (boşluk kenarları görünsün).
	gm.add_box("concrete", C.X_WEST, C.BASEMENT_X0, -0.25, -0.001, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1)
	gm.add_box("concrete", C.BASEMENT_X0, C.BASEMENT_X1, -0.25, -0.001, C.STAIR_ZONE_Z0, C.BASEMENT_Z0)
	gm.add_box("concrete", C.BASEMENT_X1, C.X_EAST, -0.25, -0.001, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1)

	# --- Giriş holü + ek blok ---
	ga.add_floor("tile_red", C.ANNEX_X_IN0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	_furn_add("ceil_lamp", 0, -1.8, Vector3(-2.3, yb + C.CLEAR_HEIGHT - 0.01, -1.8), 0.0)
	_furn_add("ceil_lamp", 0, -1.8, Vector3(2.3, yb + C.CLEAR_HEIGHT - 0.01, -1.8), 0.0)
	_skirt_x(ga, C.ANNEX_Z_IN0, 1.0, C.ANNEX_X_IN0, C.ANNEX_X_IN1, yb,
		[[C.ANNEX_ENTRANCE_X0 - 0.10, C.ANNEX_ENTRANCE_X1 + 0.10]])
	_skirt_z(ga, C.ANNEX_X_IN0, 1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	_skirt_z(ga, C.ANNEX_X_IN1, -1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb)

	# --- Batı kanadındaki 6 oda: bölmeler, kapılar, tabelalar ---
	var rooms: Array = C.GROUND_LEFT_ROOMS
	var door_ops: Array = []
	for r in rooms:
		var dz: float = r["door_z"]
		door_ops.append([dz - C.DOOR_W * 0.5, dz + C.DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gs, "white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.Z_S_IN, C.STAIR_ZONE_Z0, yb, y1,
		door_ops, "tile_white", C.WAINSCOT_H, yb)
	for r in rooms:
		var dz: float = r["door_z"]
		Parts.door_frame_z(gs, C.WEST_ROOM_X1, C.CORRIDOR_X0, dz - C.DOOR_W * 0.5, dz + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
		_add_door_z(0, yb, _floor_zones[0][_zone_key(dz)], C.WEST_ROOM_X1, C.CORRIDOR_X0, dz - C.DOOR_W * 0.5, dz + C.DOOR_W * 0.5, -1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, r["name"])
		gs.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, dz - 0.62, dz + 0.62, C_PLAQUE)
		_sign(_floor_zones[0][_zone_key(dz)], r["name"], Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, dz), 90.0)
	for i in range(1, rooms.size()):
		var zb: float = float(rooms[i]["z0"]) - C.WALL_INT
		var g := _new_floor_geo(0, float(rooms[i]["z0"]) + 1.0)
		_add_box_col(g, "white", C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb, y1, zb, zb + C.WALL_INT)
	_add_box_col(gs, "white", C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb, y1, C.STAIR_ZONE_Z0 - C.WALL_INT, C.STAIR_ZONE_Z0)

	# --- Doğu kanadı zemin holü: koridora geniş kemerler ---
	var east_ops: Array = []
	for zc in C.EAST_HALL_OPEN_Z:
		east_ops.append([float(zc) - C.EAST_HALL_OPEN_W * 0.5, float(zc) + C.EAST_HALL_OPEN_W * 0.5, yb, yb + 2.4])
	Parts.wall_z(gs, "white", C.CORRIDOR_X1, C.EAST_ROOM_X0, C.Z_S_IN, C.STAIR_ZONE_Z0, yb, y1,
		east_ops, "tile_white", C.WAINSCOT_H, yb)
	for zc in C.EAST_HALL_OPEN_Z:
		Parts.door_frame_z(gs, C.CORRIDOR_X1, C.EAST_ROOM_X0, float(zc) - C.EAST_HALL_OPEN_W * 0.5, float(zc) + C.EAST_HALL_OPEN_W * 0.5, 2.4, Parts.C_FRAME_WHITE, yb)
	_add_box_col(gs, "white", C.EAST_ROOM_X0, C.EAST_ROOM_X1, yb, y1, C.STAIR_ZONE_Z0 - C.WALL_INT, C.STAIR_ZONE_Z0)

	# --- Merdiven bölgesi koridor duvarları ---
	Parts.wall_z(gm, "white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb, y1,
		[[C.STAIR_OPEN_Z0, C.STAIR_OPEN_Z1, yb, yb + C.DOOR_H]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gm, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_OPEN_Z0, C.STAIR_OPEN_Z1, C.DOOR_H, Parts.C_FRAME_WHITE, yb)
	Parts.wall_z(gm, "white", C.CORRIDOR_X1, C.EAST_ROOM_X0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb, y1,
		[[C.STAIR_EAST_WINDOW_Z - 1.2, C.STAIR_EAST_WINDOW_Z + 1.2, yb, yb + 2.4]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gm, C.CORRIDOR_X1, C.EAST_ROOM_X0, C.STAIR_EAST_WINDOW_Z - 1.2, C.STAIR_EAST_WINDOW_Z + 1.2, 2.4, Parts.C_FRAME_WHITE, yb)

	# --- Yemekhane güney duvarı + çift kapı ---
	Parts.wall_x(gm, "beige", C.DINING_WALL_Z0, C.DINING_Z0, C.X_W_IN, C.X_E_IN, yb, y1,
		[[C.DINING_DOOR_X0, C.DINING_DOOR_X1, yb, yb + C.DINING_DOOR_H]])
	Parts.door_frame_x(gm, C.DINING_WALL_Z0, C.DINING_Z0, C.DINING_DOOR_X0, C.DINING_DOOR_X1, C.DINING_DOOR_H, Parts.C_DARK_WOOD, yb)
	_add_door_x(0, yb, _floor_zones[0]["mid"], C.DINING_WALL_Z0, C.DINING_Z0, C.DINING_DOOR_X0, C.DINING_DOOR_X1, 1.0, Parts.C_DARK_WOOD, C.DINING_DOOR_H, true, C.DINING_STAIR_SIGN)
	for dx in [C.DINING_DOOR_X0 + 0.02, C.DINING_DOOR_X1 - 0.02]:
		gm.add_box("flat", dx - 0.07, dx + 0.07, yb + 1.0, yb + 1.05, C.DINING_Z0 + 0.72, C.DINING_Z0 + 0.81, Parts.C_STEEL)
	gm.add_box("flat", 0.0, 1.2, yb + 2.46, yb + 2.76, C.DINING_WALL_Z0 - 0.025, C.DINING_WALL_Z0, C_PLAQUE)
	_sign(_floor_zones[0]["mid"], C.DINING_STAIR_SIGN, Vector3(0.6, yb + 2.61, C.DINING_WALL_Z0 - 0.03), 180.0)

	# --- Zemin görselleri ---
	gs.add_floor("tile_red", C.CORRIDOR_X0, C.CORRIDOR_X1, C.Z_S_IN, C.STAIR_ZONE_Z0, yb)
	gm.add_floor("tile_red", C.CORRIDOR_X0, C.CORRIDOR_X1, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb)
	for r in rooms:
		var fk := "tile_white" if r["id"] == "wc" else "tile_beige"
		var gr := _new_floor_geo(0, float(r["z0"]) + 1.0)
		gr.add_floor(fk, C.WEST_ROOM_X0, C.WEST_ROOM_X1, r["z0"], r["z1"], yb)
	gs.add_floor("tile_beige", C.EAST_ROOM_X0, C.EAST_ROOM_X1, C.Z_S_IN, C.STAIR_ZONE_Z0, yb)
	gm.add_floor("tile_beige", C.EAST_ROOM_X0, C.EAST_ROOM_X1, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb)
	gn.add_floor("tile_beige", C.DINING_X0, C.DINING_X1, C.DINING_Z0, C.DINING_Z1, yb)
	gm.add_floor("tile_beige", C.DINING_DOOR_X0, C.DINING_DOOR_X1, C.DINING_WALL_Z0, C.DINING_Z0, yb)
	gs.add_floor("carpet", C.CORRIDOR_X0, C.CORRIDOR_X1, C.LAVABO_Z0, C.LAVABO_Z1, yb + 0.006)
	# merdiven zeminleri
	gm.add_floor("concrete", C.STAIR_A_X0, C.STAIR_X1, C.STAIR_ZONE_Z0, C.STAIR_FLIGHT_Z0, yb)
	gm.add_floor("concrete", C.STAIR_A_X0, C.STAIR_X1, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1, yb)
	gm.add_floor("concrete", C.STAIR_X1, C.BASEMENT_X0, C.BASEMENT_Z0, C.BASEMENT_LAND_Z1, yb)
	gm.add_floor("concrete", C.BASEMENT_X1, C.CORRIDOR_X0, C.BASEMENT_Z0, C.BASEMENT_LAND_Z1, yb)
	gm.add_floor("concrete", C.STAIR_X1, C.CORRIDOR_X0, C.STAIR_ZONE_Z0, C.BASEMENT_Z0, yb)
	# giriş koridoru damalı duvar kaplaması
	gs.add_box("checker", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.03, yb, yb + C.CLEAR_HEIGHT, C.Z_S_IN, C.Z_S_IN + 2.2)
	gs.add_box("checker", C.CORRIDOR_X1 - 0.03, C.CORRIDOR_X1, yb, yb + C.CLEAR_HEIGHT, C.Z_S_IN, C.Z_S_IN + 2.2)

	# --- Lavabo ---
	for i in C.LAVABO_CABINETS:
		var zc := C.LAVABO_Z0 + 0.10 + 0.225 + i * 0.45
		_furn_add("cabinet", 0, zc, Vector3(C.CORRIDOR_X0, yb, zc), 0.0, Vector3(0.9, 1.0, 1.0))
	gs.add_box("flat", C.CORRIDOR_X1 - 0.5, C.CORRIDOR_X1, yb, yb + 0.78, C.LAVABO_Z0 + 0.1, C.LAVABO_Z1 - 0.05, Color(0.86, 0.86, 0.84))
	for i in C.LAVABO_BASINS:
		var zc := C.LAVABO_Z0 + 0.30 + i * 0.5
		_furn_add("counter_basin", 0, zc, Vector3(C.CORRIDOR_X1 - 0.27, yb + 0.78, zc), 0.0, Vector3(1.0, 0.25, 1.0))
	gs.add_box("mirror", C.CORRIDOR_X1 - 0.015, C.CORRIDOR_X1, yb + 1.15, yb + 2.15, C.LAVABO_Z0 + 0.15, C.LAVABO_Z1 - 0.1)
	gs.add_box("flat", C.CORRIDOR_X0 + 0.02, C.CORRIDOR_X0 + 0.045, yb + 2.30, yb + 2.56, C.LAVABO_Z0 - 0.45, C.LAVABO_Z1 + 0.45, C_PLAQUE)
	_sign(_floor_zones[0]["south"], C.LAVABO_SIGN, Vector3(C.CORRIDOR_X0 + 0.05, yb + 2.43, (C.LAVABO_Z0 + C.LAVABO_Z1) * 0.5), 90.0)

	# --- Süpürgelikler ---
	var room_gaps: Array = []
	for r in rooms:
		room_gaps.append([float(r["door_z"]) - 0.57, float(r["door_z"]) + 0.57])
	_skirt_z(gs, C.CORRIDOR_X0, 1.0, C.Z_S_IN, C.STAIR_ZONE_Z0, yb, room_gaps)
	_skirt_z(gm, C.CORRIDOR_X0, 1.0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb,
		[[C.STAIR_OPEN_Z0 - 0.07, C.STAIR_OPEN_Z1 + 0.07]])
	var east_gaps: Array = []
	for zc in C.EAST_HALL_OPEN_Z:
		east_gaps.append([float(zc) - C.EAST_HALL_OPEN_W * 0.5 - 0.07, float(zc) + C.EAST_HALL_OPEN_W * 0.5 + 0.07])
	_skirt_z(gs, C.CORRIDOR_X1, -1.0, C.Z_S_IN, C.STAIR_ZONE_Z0, yb, east_gaps)
	_skirt_z(gm, C.CORRIDOR_X1, -1.0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb,
		[[C.STAIR_EAST_WINDOW_Z - 1.27, C.STAIR_EAST_WINDOW_Z + 1.27]])
	for r in rooms:
		var rz0: float = r["z0"]
		var rz1: float = r["z1"]
		var gr := _new_floor_geo(0, rz0 + 1.0)
		_skirt_z(gr, C.WEST_ROOM_X0, 1.0, rz0, rz1, yb)
		_skirt_z(gr, C.WEST_ROOM_X1, -1.0, rz0, rz1, yb, [[float(r["door_z"]) - 0.57, float(r["door_z"]) + 0.57]])
		_skirt_x(gr, rz0, 1.0, C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb)
		_skirt_x(gr, rz1, -1.0, C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb)

	# --- Mobilyalar ---
	_furnish_ground_rooms(yb)
	_furnish_dining(yb)

	# --- Doğu zemin holü: petekler, lambalar ---
	for zc in C.EAST_HALL_WINDOW_Z:
		_furn_add("radiator", 0, float(zc), Vector3(C.EAST_ROOM_X1 - 0.07, yb + 0.22, float(zc)), 180.0)
		stats["radiators"] += 1
		_furn_add("ceil_lamp", 0, float(zc), Vector3(5.55, yb + C.CLEAR_HEIGHT - 0.01, float(zc)), 0.0)
	_furn_add("radiator", 0, C.STAIR_EAST_WINDOW_Z, Vector3(C.EAST_ROOM_X1 - 0.07, yb + 0.22, C.STAIR_EAST_WINDOW_Z), 180.0)
	stats["radiators"] += 1
	_furn_add("ceil_lamp", 0, C.STAIR_EAST_WINDOW_Z, Vector3(5.55, yb + C.CLEAR_HEIGHT - 0.01, C.STAIR_EAST_WINDOW_Z), 0.0)

	# --- Koridor ortak eşyaları + lambalar ---
	_furnish_corridor_common(0, yb, [1.9, 14.5, 19.5, 24.5, 29.0, 36.5, 41.5], 1.15)
	var lz := 2.5
	while lz < C.STAIR_ZONE_Z1:
		_furn_add("ceil_lamp", 0, lz, Vector3(0.0, yb + C.CLEAR_HEIGHT - 0.01, lz), 0.0)
		stats["corridor_lamps"] += 1
		lz += 4.5


func _furnish_ground_rooms(yb: float) -> void:
	for r in C.GROUND_LEFT_ROOMS:
		var z0: float = r["z0"]
		var z1: float = r["z1"]
		var zc := (z0 + z1) * 0.5
		var id: String = r["id"]
		var g := _new_floor_geo(0, z0 + 1.0)
		_furn_add("radiator", 0, zc, Vector3(C.WEST_ROOM_X0 + 0.07, yb + 0.22, r["window_z"]), 0.0)
		stats["radiators"] += 1
		_furn_add("ceil_lamp", 0, zc, Vector3(-5.55, yb + C.CLEAR_HEIGHT - 0.01, zc), 0.0)
		match id:
			"teachers":
				for i in 4:
					var z := z0 + 0.9 + i * 1.35
					_furn_add("desk", 0, z, Vector3(-6.2, yb, z), 0.0)
					_furn_add("chair", 0, z, Vector3(-6.8, yb, z), 0.0)
					_furn_add("chair", 0, z, Vector3(-5.5, yb, z), 180.0)
				for i in 3:
					_furn_add("cabinet", 0, z0 + 0.4, Vector3(C.WEST_ROOM_X0, yb, z0 + 0.4 + i * 0.5), 0.0)
			"infirmary":
				_furn_add("bed", 0, z0 + 1.1, Vector3(-7.1, yb, z0 + 1.1), 0.0)
				_furn_add("bed", 0, z0 + 2.3, Vector3(-7.1, yb, z0 + 2.3), 0.0)
				_furn_add("desk", 0, zc, Vector3(-4.2, yb, zc), 0.0)
				_furn_add("chair", 0, zc, Vector3(-4.8, yb, zc), 0.0)
				_furn_add("cabinet", 0, z0 + 0.4, Vector3(C.WEST_ROOM_X0, yb, z0 + 0.4), 0.0)
			"computer":
				for ci in 2:
					var x := -6.8 + ci * 2.1
					for ri in 3:
						var z := z0 + 1.2 + ri * 1.4
						_furn_add("desk", 0, z, Vector3(x, yb, z), 0.0)
						_furn_add("chair", 0, z, Vector3(x - 0.6, yb, z), 0.0)
						g.add_box("flat", x - 0.06, x + 0.06, yb + 0.76, yb + 1.16, z - 0.24, z + 0.24, Color(0.16, 0.17, 0.2))
			"vice_principal":
				_furn_add("desk", 0, zc, Vector3(-5.5, yb, zc), 0.0)
				_furn_add("chair", 0, zc, Vector3(-6.1, yb, zc), 0.0)
				_furn_add("chair", 0, zc, Vector3(-4.8, yb, zc), 180.0)
				_furn_add("cabinet", 0, z0 + 0.4, Vector3(C.WEST_ROOM_X0, yb, z0 + 0.4), 0.0)
				_furn_add("cabinet", 0, z0 + 0.4, Vector3(C.WEST_ROOM_X0, yb, z0 + 0.9), 0.0)
			"wc":
				for i in 2:
					var z := z0 + 0.5 + i * 1.2
					g.add_box("flat", -8.5, -7.3, yb, yb + 1.9, z + 0.55, z + 0.60, Color(0.62, 0.66, 0.68))
					g.add_box("flat", -8.5, -7.3, yb, yb + 0.42, z, z + 0.55, Color(0.93, 0.93, 0.91))
					g.add_collider(-8.5, -7.3, yb, yb + 1.9, z + 0.55, z + 0.60)
				_furn_add("counter_basin", 0, z0 + 1.1, Vector3(C.WEST_ROOM_X0 + 0.27, yb, z0 + 1.1), 0.0)
			"storage":
				for i in 4:
					var z := z0 + 0.6 + i * 0.9
					_furn_add("bookshelf", 0, z, Vector3(C.WEST_ROOM_X0 + 0.15, yb, z), 0.0)
					stats["bookshelves"] += 1


func _furnish_dining(yb: float) -> void:
	var gn := _new_floor_geo(0, 60.0)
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
			_furn_add("pitcher", 0, z, Vector3(cx, yb + C.DINING_TABLE_SIZE.y, z + 0.55), 0.0)
			stats["pitchers"] += 1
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

	# Aşçı bölümü otomatik kapısı (kapalı, dekoratif).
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
	gn.add_box("flat", dx - 0.075, dx - 0.04, yb + 0.95, yb + 1.45, (z0 + z1) * 0.5 - 0.08, (z0 + z1) * 0.5 - 0.045, Parts.C_STEEL)
	gn.add_box("flat", dx - 0.075, dx - 0.04, yb + 0.95, yb + 1.45, (z0 + z1) * 0.5 + 0.045, (z0 + z1) * 0.5 + 0.08, Parts.C_STEEL)
	_sign(_floor_zones[0]["north"], C.KITCHEN_SIGN, Vector3(dx - 0.04, yb + kh + 0.35, (z0 + z1) * 0.5), -90.0)

	# Servis tezgâhı + cam siperlik.
	var sc_x := C.DINING_X1
	var sc_centers := [68.0, 70.25, 72.5, 74.75]
	for zc in sc_centers:
		_furn_add("serving_counter", 0, zc, Vector3(sc_x, yb, zc), 180.0)
		stats["serving_counters"] += 1
		gn.add_collider(sc_x - 0.68, sc_x, yb, yb + 0.95, zc - 1.1, zc + 1.1)
	var gz0 := 66.86
	var gz1 := 75.89
	gn.add_box("glass", sc_x - 0.52, sc_x - 0.50, yb + 1.02, yb + 1.38, gz0 + 0.04, gz1 - 0.04)
	gn.add_box("flat", sc_x - 0.55, sc_x - 0.47, yb + 1.40, yb + 1.45, gz0, gz1, Parts.C_STEEL)
	for i in 5:
		var pz := lerpf(gz0, gz1, float(i) / 4.0)
		gn.add_box("flat", sc_x - 0.55, sc_x - 0.47, yb + 0.95, yb + 1.42, pz - 0.025, pz + 0.025, Parts.C_STEEL)
	for tz in [67.4, 68.4, 69.75, 70.75, 72.0, 73.0, 74.25, 75.25]:
		_furn_add("tray", 0, tz, Vector3(8.70, yb + 0.95, tz), 0.0)
		stats["trays"] += 4
	_furn_add("trash_bin", 0, 84.5, Vector3(8.55, yb, 84.5), 0.0)
	stats["trash_bins"] += 1
	gn.add_collider(8.38, 8.72, yb, yb + 0.43, 84.33, 84.67)

	# Petekler.
	for zc in C.DINING_WEST_WINDOW_Z:
		_furn_add("radiator", 0, zc, Vector3(C.X_W_IN + 0.07, yb + 0.22, zc), 0.0)
		stats["radiators"] += 1
	for xc in C.DINING_NORTH_WINDOW_X:
		_furn_add("radiator", 0, xc, Vector3(xc, yb + 0.22, C.Z_N_IN - 0.07), 90.0)
		stats["radiators"] += 1

	# Süpürgelikler.
	_skirt_x(gn, C.DINING_Z0, 1.0, C.DINING_X0, C.DINING_X1, yb,
		[[C.DINING_DOOR_X0 - 0.10, C.DINING_DOOR_X1 + 0.10]])
	_skirt_z(gn, C.X_W_IN, 1.0, C.DINING_Z0, C.Z_N_IN, yb)
	_skirt_z(gn, C.DINING_X1, -1.0, C.DINING_Z0, C.Z_N_IN, yb,
		[[C.KITCHEN_DOOR_Z0 - 0.10, C.KITCHEN_DOOR_Z1 + 0.10]])
	_skirt_x(gn, C.Z_N_IN, -1.0, C.DINING_X0, C.DINING_X1, yb)

	# Tavan lambaları.
	for ix in 4:
		for iz in 6:
			var lx := -6.3 + ix * 4.2
			var lz := 54.5 + iz * 5.3
			_furn_add("ceil_lamp", 0, lz, Vector3(lx, yb + C.CLEAR_HEIGHT - 0.01, lz), 0.0)


# ---------------------------------------------------------------- ÜST KATLAR

func _build_upper(level: int, yb: float) -> void:
	var gs := _new_floor_geo(level, 1.0)
	var gm := _new_floor_geo(level, 46.0)
	var gn := _new_floor_geo(level, 60.0)
	var ga := _new_floor_geo(level, -1.6)
	var dorm_key := "orange" if C.DORM_WALL_ORANGE else "white"
	var y1 := yb + C.CLEAR_HEIGHT

	# Döşeme çarpışmaları (merdiven boşluğu x -9.05..-5.85, z 45.0..49.6 hariç).
	_slab_col(level, C.X_WEST, C.X_EAST, yb - C.SLAB, yb, C.Z_SOUTH, C.STAIR_ZONE_Z0)
	_slab_col(level, C.X_WEST, C.X_EAST, yb - C.SLAB, yb, C.STAIR_ZONE_Z0, C.STAIR_FLIGHT_Z0)
	_slab_col(level, C.STAIR_X1, C.X_EAST, yb - C.SLAB, yb, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1)
	_slab_col(level, C.X_WEST, C.X_W_IN, yb - C.SLAB, yb, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1)
	_slab_col(level, C.X_WEST, C.X_EAST, yb - C.SLAB, yb, C.STAIR_ZONE_Z1, C.Z_NORTH)
	_slab_col(level, C.ANNEX_X0, C.ANNEX_X1, yb - C.SLAB, yb, C.ANNEX_Z0, C.Z_SOUTH)

	# Merdiven boşluğu kenar görselleri.
	gm.add_box("concrete", C.X_WEST, C.X_EAST, yb - C.SLAB, yb - 0.001, C.STAIR_ZONE_Z0, C.STAIR_FLIGHT_Z0)
	gm.add_box("concrete", C.STAIR_X1, C.X_EAST, yb - C.SLAB, yb - 0.001, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1)
	gm.add_box("concrete", C.X_WEST, C.X_W_IN, yb - C.SLAB, yb - 0.001, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1)

	# --- Güney koridoru: batı ve doğu yatakhaneleri (6 + 6) ---
	var south_west_ops: Array = []
	for i in C.SOUTH_BAYS:
		var zc := C.south_bay_z0(i) + 3.5
		south_west_ops.append([zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gs, dorm_key, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.Z_S_IN, C.STAIR_ZONE_Z0, yb, y1,
		south_west_ops, "tile_white", C.WAINSCOT_H, yb)
	for i in C.SOUTH_BAYS:
		var z0 := C.south_bay_z0(i)
		var zc := z0 + 3.5
		Parts.door_frame_z(gs, C.WEST_ROOM_X1, C.CORRIDOR_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
		_add_door_z(level, yb, _floor_zones[level][_zone_key(zc)], C.WEST_ROOM_X1, C.CORRIDOR_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, -1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, str(level * 100 + i + 1))
		gs.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, zc - 0.30, zc + 0.30, C_PLAQUE)
		_sign(_floor_zones[level][_zone_key(zc)], str(level * 100 + i + 1), Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, zc), 90.0)
		stats["room_numbers"] += 1
		_skirt_z(gs, C.WEST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb)
		_skirt_z(gs, C.WEST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb, [[zc - 0.57, zc + 0.57]])
		if i > 0:
			_add_box_col(gs, dorm_key, C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb, y1, z0 - C.DORM_PARTITION, z0)
		gs.add_floor("tile_beige", C.WEST_ROOM_X0, C.WEST_ROOM_X1, z0, z0 + C.BAY_W, yb)
		_furnish_dorm(level, yb, z0, true)
	_add_box_col(gs, dorm_key, C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb, y1, C.STAIR_ZONE_Z0 - C.WALL_INT, C.STAIR_ZONE_Z0)

	var south_east_ops: Array = []
	for i in C.SOUTH_BAYS:
		var zc := C.south_bay_z0(i) + 3.5
		south_east_ops.append([zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, yb, yb + C.DOOR_H])
	Parts.wall_z(gs, dorm_key, C.CORRIDOR_X1, C.EAST_ROOM_X0, C.Z_S_IN, C.STAIR_ZONE_Z0, yb, y1,
		south_east_ops, "tile_white", C.WAINSCOT_H, yb)
	for i in C.SOUTH_BAYS:
		var z0 := C.south_bay_z0(i)
		var zc := z0 + 3.5
		Parts.door_frame_z(gs, C.CORRIDOR_X1, C.EAST_ROOM_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
		_add_door_z(level, yb, _floor_zones[level][_zone_key(zc)], C.CORRIDOR_X1, C.EAST_ROOM_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, 1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, str(level * 100 + C.SOUTH_BAYS + i + 2))
		gs.add_box("flat", C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, yb + 2.30, yb + 2.56, zc - 0.30, zc + 0.30, C_PLAQUE)
		_sign(_floor_zones[level][_zone_key(zc)], str(level * 100 + C.SOUTH_BAYS + i + 2), Vector3(C.CORRIDOR_X1 - 0.03, yb + 2.43, zc), -90.0)
		stats["room_numbers"] += 1
		_skirt_z(gs, C.EAST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb)
		_skirt_z(gs, C.EAST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb, [[zc - 0.57, zc + 0.57]])
		if i > 0:
			_add_box_col(gs, dorm_key, C.EAST_ROOM_X0, C.EAST_ROOM_X1, yb, y1, z0 - C.DORM_PARTITION, z0)
		gs.add_floor("tile_beige", C.EAST_ROOM_X0, C.EAST_ROOM_X1, z0, z0 + C.BAY_W, yb)
		_furnish_dorm(level, yb, z0, false)
	_add_box_col(gs, dorm_key, C.EAST_ROOM_X0, C.EAST_ROOM_X1, yb, y1, C.STAIR_ZONE_Z0 - C.WALL_INT, C.STAIR_ZONE_Z0)

	# --- Merdiven bölgesi duvarları (üst kat) ---
	Parts.wall_z(gm, "white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb, y1,
		[[C.STAIR_OPEN_Z0, C.STAIR_OPEN_Z1, yb, yb + C.DOOR_H]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gm, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.STAIR_OPEN_Z0, C.STAIR_OPEN_Z1, C.DOOR_H, Parts.C_FRAME_WHITE, yb)
	Parts.wall_z(gm, "white", C.CORRIDOR_X1, C.EAST_ROOM_X0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb, y1,
		[[C.STAIR_EAST_WINDOW_Z - 1.2, C.STAIR_EAST_WINDOW_Z + 1.2, yb, yb + 2.4]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gm, C.CORRIDOR_X1, C.EAST_ROOM_X0, C.STAIR_EAST_WINDOW_Z - 1.2, C.STAIR_EAST_WINDOW_Z + 1.2, 2.4, Parts.C_FRAME_WHITE, yb)
	# Kuzey blok ile merdiven bölgesi arasındaki duvar (koridor açık).
	_add_box_col(gm, dorm_key, C.WEST_ROOM_X0, C.CORRIDOR_X0, yb, y1, C.STAIR_ZONE_Z1, C.NORTH_ROOM_Z0)
	_add_box_col(gm, dorm_key, C.CORRIDOR_X1, C.EAST_ROOM_X1, yb, y1, C.STAIR_ZONE_Z1, C.NORTH_ROOM_Z0)

	# --- Kuzey bloku: batı (1 yatakhane + 4 etüt), doğu (1 yatakhane + 3 etüt + 1 mescit) ---
	var nw_ops: Array = []
	var nw_centers: Array = []
	for i in C.NORTH_BAYS:
		var zc := C.north_bay_z0(i) + 3.5
		nw_centers.append(zc)
		var hw := C.DOOR_W * 0.5 if i == 0 else C.DOUBLE_DOOR_W * 0.5
		nw_ops.append([zc - hw, zc + hw, yb, yb + C.DOOR_H])
	Parts.wall_z(gn, dorm_key, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.NORTH_ROOM_Z0, C.Z_N_IN, yb, y1,
		nw_ops, "tile_white", C.WAINSCOT_H, yb)
	var etut_no := 0
	for i in C.NORTH_BAYS:
		var z0 := C.north_bay_z0(i)
		var zc := z0 + 3.5
		var g := gn
		if i > 0:
			_add_box_col(g, "white", C.WEST_ROOM_X0, C.WEST_ROOM_X1, yb, y1, z0 - C.DORM_PARTITION, z0)
		if i == 0:
			Parts.door_frame_z(g, C.WEST_ROOM_X1, C.CORRIDOR_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
			_add_door_z(level, yb, _floor_zones[level]["north"], C.WEST_ROOM_X1, C.CORRIDOR_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, -1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, str(level * 100 + 7))
			g.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, zc - 0.30, zc + 0.30, C_PLAQUE)
			_sign(_floor_zones[level]["north"], str(level * 100 + 7), Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, zc), 90.0)
			stats["room_numbers"] += 1
			_skirt_z(g, C.WEST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb)
			_skirt_z(g, C.WEST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb, [[zc - 0.57, zc + 0.57]])
			g.add_floor("tile_beige", C.WEST_ROOM_X0, C.WEST_ROOM_X1, z0, z0 + C.BAY_W, yb)
			_furnish_dorm(level, yb, z0, true)
		else:
			etut_no += 1
			_double_door(g, level, yb, C.WEST_ROOM_X1, C.CORRIDOR_X0, C.WEST_ROOM_X1, -1.0, zc, Parts.C_BORDO, "%s%d" % [C.ETUT_SIGN_PREFIX, etut_no], C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, C.CORRIDOR_X0 + 0.03, 90.0, _floor_zones[level]["north"])
			_skirt_z(g, C.WEST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb)
			_skirt_z(g, C.WEST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb, [[zc - C.DOUBLE_DOOR_W * 0.5 - 0.07, zc + C.DOUBLE_DOOR_W * 0.5 + 0.07]])
			g.add_floor("tile_gray", C.WEST_ROOM_X0, C.WEST_ROOM_X1, z0, z0 + C.BAY_W, yb)
			stats["study_halls"] += 1
			_furnish_etut_hall(level, yb, z0, true)

	var ne_ops: Array = []
	for i in C.NORTH_BAYS:
		var zc := C.north_bay_z0(i) + 3.5
		var hw := C.DOOR_W * 0.5 if i == 0 else C.DOUBLE_DOOR_W * 0.5
		ne_ops.append([zc - hw, zc + hw, yb, yb + C.DOOR_H])
	Parts.wall_z(gn, dorm_key, C.CORRIDOR_X1, C.EAST_ROOM_X0, C.NORTH_ROOM_Z0, C.Z_N_IN, yb, y1,
		ne_ops, "tile_white", C.WAINSCOT_H, yb)
	for i in C.NORTH_BAYS:
		var z0 := C.north_bay_z0(i)
		var zc := z0 + 3.5
		var g := gn
		if i > 0:
			_add_box_col(g, "white", C.EAST_ROOM_X0, C.EAST_ROOM_X1, yb, y1, z0 - C.DORM_PARTITION, z0)
		if i == 0:
			Parts.door_frame_z(g, C.CORRIDOR_X1, C.EAST_ROOM_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
			_add_door_z(level, yb, _floor_zones[level]["north"], C.CORRIDOR_X1, C.EAST_ROOM_X0, zc - C.DOOR_W * 0.5, zc + C.DOOR_W * 0.5, 1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, str(level * 100 + 14))
			g.add_box("flat", C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, yb + 2.30, yb + 2.56, zc - 0.30, zc + 0.30, C_PLAQUE)
			_sign(_floor_zones[level]["north"], str(level * 100 + 14), Vector3(C.CORRIDOR_X1 - 0.03, yb + 2.43, zc), -90.0)
			stats["room_numbers"] += 1
			_skirt_z(g, C.EAST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb)
			_skirt_z(g, C.EAST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb, [[zc - 0.57, zc + 0.57]])
			g.add_floor("tile_beige", C.EAST_ROOM_X0, C.EAST_ROOM_X1, z0, z0 + C.BAY_W, yb)
			_furnish_dorm(level, yb, z0, false)
		elif i < C.NORTH_BAYS - 1:
			etut_no += 1
			_double_door(g, level, yb, C.CORRIDOR_X1, C.EAST_ROOM_X0, C.EAST_ROOM_X0, 1.0, zc, Parts.C_BORDO, "%s%d" % [C.ETUT_SIGN_PREFIX, etut_no], C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, C.CORRIDOR_X1 - 0.03, -90.0, _floor_zones[level]["north"])
			_skirt_z(g, C.EAST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb)
			_skirt_z(g, C.EAST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb, [[zc - C.DOUBLE_DOOR_W * 0.5 - 0.07, zc + C.DOUBLE_DOOR_W * 0.5 + 0.07]])
			g.add_floor("tile_gray", C.EAST_ROOM_X0, C.EAST_ROOM_X1, z0, z0 + C.BAY_W, yb)
			stats["study_halls"] += 1
			_furnish_etut_hall(level, yb, z0, false)
		else:
			_double_door(g, level, yb, C.CORRIDOR_X1, C.EAST_ROOM_X0, C.EAST_ROOM_X0, 1.0, zc, Parts.C_BORDO, C.MESCIT_SIGN, C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, C.CORRIDOR_X1 - 0.03, -90.0, _floor_zones[level]["north"])
			_skirt_z(g, C.EAST_ROOM_X1, -1.0, z0, z0 + C.BAY_W, yb)
			_skirt_z(g, C.EAST_ROOM_X0, 1.0, z0, z0 + C.BAY_W, yb, [[zc - C.DOUBLE_DOOR_W * 0.5 - 0.07, zc + C.DOUBLE_DOOR_W * 0.5 + 0.07]])
			g.add_floor("carpet", C.EAST_ROOM_X0, C.EAST_ROOM_X1, z0, z0 + C.BAY_W, yb)
			stats["mescit"] += 1
			_furnish_mescit(level, yb, z0)

	# --- Koridor zeminleri ---
	gs.add_floor("tile_beige", C.CORRIDOR_X0, C.CORRIDOR_X1, C.Z_S_IN, C.STAIR_ZONE_Z0, yb)
	gm.add_floor("tile_gray", C.CORRIDOR_X0, C.CORRIDOR_X1, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb)
	gn.add_floor("tile_gray", C.CORRIDOR_X0, C.CORRIDOR_X1, C.STAIR_ZONE_Z1, C.NORTH_ROOM_Z0, yb)
	gn.add_floor("tile_gray", C.CORRIDOR_X0, C.CORRIDOR_X1, C.NORTH_ROOM_Z0, C.Z_N_IN, yb)
	# Merdiven bölgesi zeminleri
	gm.add_floor("concrete", C.STAIR_A_X0, C.STAIR_X1, C.STAIR_ZONE_Z0, C.STAIR_FLIGHT_Z0, yb)
	gm.add_floor("concrete", C.STAIR_X1, C.CORRIDOR_X0, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb)
	gm.add_floor("tile_beige", C.EAST_ROOM_X0, C.EAST_ROOM_X1, C.STAIR_ZONE_Z0, C.STAIR_ZONE_Z1, yb)

	# --- Güney ek blok: banyo (batı) + tuvalet (doğu) ---
	var bz := C.ANNEX_DOOR_Z
	ga.add_floor("tile_beige", C.CORRIDOR_X0, C.CORRIDOR_X1, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	ga.add_floor("tile_gray", C.ANNEX_X_IN0, C.WEST_ROOM_X1, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	ga.add_floor("tile_gray", C.EAST_ROOM_X0, C.ANNEX_X_IN1, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	Parts.wall_z(gs, "tile_white", C.WEST_ROOM_X1, C.CORRIDOR_X0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, y1,
		[[bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, yb, yb + C.DOOR_H]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gs, C.WEST_ROOM_X1, C.CORRIDOR_X0, bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
	_add_door_z(level, yb, _floor_zones[level]["south"], C.WEST_ROOM_X1, C.CORRIDOR_X0, bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, -1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, C.ANNEX_SIGN_BATH)
	gs.add_box("flat", C.CORRIDOR_X0, C.CORRIDOR_X0 + 0.02, yb + 2.30, yb + 2.56, bz - 0.62, bz + 0.62, C_PLAQUE)
	_sign(_floor_zones[level]["south"], C.ANNEX_SIGN_BATH, Vector3(C.CORRIDOR_X0 + 0.03, yb + 2.43, bz), 90.0)
	Parts.wall_z(gs, "tile_white", C.CORRIDOR_X1, C.EAST_ROOM_X0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, y1,
		[[bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, yb, yb + C.DOOR_H]], "tile_white", C.WAINSCOT_H, yb)
	Parts.door_frame_z(gs, C.CORRIDOR_X1, C.EAST_ROOM_X0, bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, C.DOOR_H, Parts.C_DARK_WOOD, yb)
	_add_door_z(level, yb, _floor_zones[level]["south"], C.CORRIDOR_X1, C.EAST_ROOM_X0, bz - C.DOOR_W * 0.5, bz + C.DOOR_W * 0.5, 1.0, Parts.C_DARK_WOOD, C.DOOR_H, false, C.ANNEX_SIGN_WC)
	gs.add_box("flat", C.CORRIDOR_X1 - 0.02, C.CORRIDOR_X1, yb + 2.30, yb + 2.56, bz - 0.62, bz + 0.62, C_PLAQUE)
	_sign(_floor_zones[level]["south"], C.ANNEX_SIGN_WC, Vector3(C.CORRIDOR_X1 - 0.03, yb + 2.43, bz), -90.0)
	# banyo: 2 lavabo + 2 duş kabini
	_furn_add("counter_basin", level, -1.0, Vector3(C.ANNEX_X_IN0 + 0.27, yb, -1.0), 0.0)
	_furn_add("counter_basin", level, -0.4, Vector3(C.ANNEX_X_IN0 + 0.27, yb, -0.4), 0.0)
	for px in [-4.25, -3.45]:
		_add_box_col(gs, "flat", px - 0.025, px + 0.025, yb, yb + 1.9, C.ANNEX_Z_IN0 + 0.05, C.ANNEX_Z_IN0 + 0.95, Color(0.80, 0.86, 0.88))
	_furn_add("ceil_lamp", level, -1.0, Vector3(-3.4, yb + C.CLEAR_HEIGHT - 0.01, -2.6), 0.0)
	_furn_add("ceil_lamp", level, -1.0, Vector3(-3.4, yb + C.CLEAR_HEIGHT - 0.01, -0.8), 0.0)
	# tuvalet: 3 kabin + 1 lavabo
	for i in 3:
		var wx := 2.35 + i * 0.75
		gs.add_box("flat", wx, wx + 0.4, yb, yb + 0.42, C.ANNEX_Z_IN0 + 0.05, C.ANNEX_Z_IN0 + 0.60, Color(0.93, 0.93, 0.91))
		_add_box_col(gs, "flat", wx - 0.05, wx + 0.5, yb, yb + 1.9, C.ANNEX_Z_IN0 + 0.95, C.ANNEX_Z_IN0 + 1.0, Color(0.80, 0.86, 0.88))
	_furn_add("counter_basin", level, -0.6, Vector3(C.ANNEX_X_IN1 - 0.27, yb, -0.6), 180.0)
	_furn_add("ceil_lamp", level, -1.0, Vector3(3.4, yb + C.CLEAR_HEIGHT - 0.01, -1.7), 0.0)
	# ek blok süpürgelikleri (koridor + banyo/tuvalet odaları)
	_skirt_z(gs, C.CORRIDOR_X0, 1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, [[bz - 0.57, bz + 0.57]])
	_skirt_z(gs, C.CORRIDOR_X1, -1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, [[bz - 0.57, bz + 0.57]])
	_skirt_z(gs, C.WEST_ROOM_X1, -1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, [[bz - 0.57, bz + 0.57]])
	_skirt_z(gs, C.EAST_ROOM_X0, 1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb, [[bz - 0.57, bz + 0.57]])
	_skirt_z(gs, C.ANNEX_X_IN0, 1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	_skirt_z(gs, C.ANNEX_X_IN1, -1.0, C.ANNEX_Z_IN0, C.Z_S_IN, yb)
	_skirt_x(gs, C.ANNEX_Z_IN0, 1.0, C.ANNEX_X_IN0, C.WEST_ROOM_X1, yb)
	_skirt_x(gs, C.ANNEX_Z_IN0, 1.0, C.EAST_ROOM_X0, C.ANNEX_X_IN1, yb)

	# --- Koridor ortak eşyaları + lambalar ---
	_furnish_corridor_common(level, yb, [7.425, 14.675, 21.925, 29.175, 36.425, 57.0, 64.25, 71.5, 78.75], 1.15)
	var lz := 2.5
	while lz < C.Z_N_IN:
		_furn_add("ceil_lamp", level, lz, Vector3(0.0, yb + C.CLEAR_HEIGHT - 0.01, lz), 0.0)
		stats["corridor_lamps"] += 1
		lz += 4.5
	# merdiven bölgesi doğu holü peteği + lambası
	_furn_add("radiator", level, C.STAIR_EAST_WINDOW_Z, Vector3(C.EAST_ROOM_X1 - 0.07, yb + 0.22, C.STAIR_EAST_WINDOW_Z), 180.0)
	stats["radiators"] += 1
	_furn_add("ceil_lamp", level, C.STAIR_EAST_WINDOW_Z, Vector3(5.55, yb + C.CLEAR_HEIGHT - 0.01, C.STAIR_EAST_WINDOW_Z), 0.0)


func _double_door(g: PansiyonGeometry, level: int, yb: float, wall_x0: float, wall_x1: float,
		open_face_x: float, open_sign: float, zc: float, color: Color, text: String,
		plaque_x0: float, plaque_x1: float, sign_x: float, sign_yaw: float, sign_parent: Node3D) -> void:
	var u0 := zc - C.DOUBLE_DOOR_W * 0.5
	var u1 := zc + C.DOUBLE_DOOR_W * 0.5
	Parts.door_frame_z(g, wall_x0, wall_x1, u0, u1, C.DOOR_H, color, yb)
	_add_door_z(level, yb, sign_parent, wall_x0, wall_x1, u0, u1, open_sign, color, C.DOOR_H, true, text)
	g.add_box("flat", plaque_x0, plaque_x1, yb + 2.30, yb + 2.56, zc - 0.72, zc + 0.72, C_PLAQUE)
	_sign(sign_parent, text, Vector3(sign_x, yb + 2.43, zc), sign_yaw)


func _furnish_corridor_common(level: int, yb: float, cabinet_zs: Array, trash_z: float) -> void:
	for zc in cabinet_zs:
		_furn_add("corridor_cabinet", level, float(zc), Vector3(1.755, yb, float(zc)), 180.0)
		stats["corridor_cabinets"] += 1
		_slab_col(level, 1.33, 1.755, yb, yb + 1.12, float(zc) - 0.52, float(zc) + 0.52)
	_furn_add("wall_clock", level, 0.65, Vector3(1.775, yb + 2.62, 0.65), 180.0)
	stats["clocks"] += 1
	_furn_add("fire_extinguisher", level, 0.65, Vector3(1.755, yb, 0.65), 180.0)
	stats["fire_extinguishers"] += 1
	_slab_col(level, 1.43, 1.755, yb, yb + 0.64, 0.55, 0.75)
	_furn_add("trash_bin", level, trash_z, Vector3(1.55, yb, trash_z), 0.0)
	stats["trash_bins"] += 1
	_slab_col(level, 1.38, 1.72, yb, yb + 0.43, trash_z - 0.17, trash_z + 0.17)


# ---------------------------------------------------------------- mobilya düzeni

func _add_cabinet_row(level: int, yb: float, x_wall: float, z_start: float, count: int, front_sign: float) -> void:
	for i in count:
		var z_lo := z_start + i * 0.45
		if front_sign > 0.0:
			_furn_add("cabinet", level, z_lo + 0.2, Vector3(x_wall, yb, z_lo), 0.0)
		else:
			_furn_add("cabinet", level, z_lo + 0.2, Vector3(x_wall, yb, z_lo + 0.45), 180.0)
		stats["cabinets"] += 1


func _furnish_dorm(level: int, yb: float, z0: float, is_west: bool) -> void:
	var zc := z0 + C.BAY_W * 0.5
	var x_wall_door := C.WEST_ROOM_X1 if is_west else C.EAST_ROOM_X0
	var front_sign := -1.0 if is_west else 1.0
	# 8 dolap: kapı duvarında, kapının iki yanında 4'er, düz sıralı.
	_add_cabinet_row(level, yb, x_wall_door, z0 + 0.6, 4, front_sign)
	_add_cabinet_row(level, yb, x_wall_door, z0 + 4.6, 4, front_sign)
	# Yataklar: iki yan duvara dik, başları duvarda; her yanda 3, aralarında 0.9 m.
	var bed_xs := [-7.23, -5.39, -3.55] if is_west else [3.55, 5.39, 7.23]
	for bx in bed_xs:
		var z_south := z0 + 1.05
		_furn_add("bed", level, z_south, Vector3(bx, yb, z_south), -90.0)
		stats["beds"] += 1
		var z_north := z0 + C.BAY_W - 1.05
		_furn_add("bed", level, z_north, Vector3(bx, yb, z_north), 90.0)
		stats["beds"] += 1
	# Perdeli soyunma kabini: pencere tarafındaki köşede (güney-batı / güney-doğu).
	var x_win_wall := C.WEST_ROOM_X0 if is_west else C.EAST_ROOM_X1
	var cube_x0 := x_win_wall if is_west else x_win_wall - 1.1
	var cube_x1 := cube_x0 + 1.1
	if is_west:
		_furn_add("cubicle", level, z0 + 0.6, Vector3(x_win_wall + 0.55, yb, z0 + 0.6), 0.0)
	else:
		_furn_add("cubicle", level, z0 + 0.6, Vector3(x_win_wall - 0.55, yb, z0 + 0.6), 180.0)
	stats["cubicles"] += 1
	_slab_col(level, cube_x0, cube_x1, yb, yb + 2.0, z0 + 0.05, z0 + 1.15)
	# Petek + tavan lambası.
	var rad_x := C.WEST_ROOM_X0 + 0.07 if is_west else C.EAST_ROOM_X1 - 0.07
	_furn_add("radiator", level, zc, Vector3(rad_x, yb + 0.22, zc), 0.0 if is_west else 180.0)
	stats["radiators"] += 1
	var lamp_x := (C.WEST_ROOM_X0 + C.WEST_ROOM_X1) * 0.5 if is_west else (C.EAST_ROOM_X0 + C.EAST_ROOM_X1) * 0.5
	_furn_add("ceil_lamp", level, zc, Vector3(lamp_x, yb + C.CLEAR_HEIGHT - 0.01, zc), 0.0)
	stats["dorms"] += 1


func _furnish_etut_hall(level: int, yb: float, z0: float, is_west: bool) -> void:
	var xs := [-3.0, -4.3, -5.6, -6.9] if is_west else [3.0, 4.3, 5.6, 6.9]
	var rows := [z0 + 0.85, z0 + 2.15, z0 + 4.85, z0 + 6.15]
	for x in xs:
		for z in rows:
			_furn_add("desk", level, z, Vector3(x, yb, z), 0.0)
			_furn_add("chair", level, z, Vector3(x - 0.56, yb, z), 0.0)
			stats["study_places"] += 1
	var shelf_x := C.WEST_ROOM_X0 + 0.15 if is_west else C.EAST_ROOM_X1 - 0.15
	var shelf_yaw := 0.0 if is_west else 180.0
	for dz in [0.55, C.BAY_W - 0.55]:
		_furn_add("bookshelf", level, z0 + dz, Vector3(shelf_x, yb, z0 + dz), shelf_yaw)
		stats["bookshelves"] += 1
	var rad_x := C.WEST_ROOM_X0 + 0.07 if is_west else C.EAST_ROOM_X1 - 0.07
	_furn_add("radiator", level, z0 + 3.5, Vector3(rad_x, yb + 0.25, z0 + 3.5), 0.0 if is_west else 180.0)
	stats["radiators"] += 1
	var lamp_x := -5.55 if is_west else 5.55
	_furn_add("ceil_lamp", level, z0 + 1.6, Vector3(lamp_x, yb + C.CLEAR_HEIGHT - 0.01, z0 + 1.6), 0.0)
	_furn_add("ceil_lamp", level, z0 + 5.4, Vector3(lamp_x, yb + C.CLEAR_HEIGHT - 0.01, z0 + 5.4), 0.0)


func _furnish_mescit(level: int, yb: float, z0: float) -> void:
	var shelf_x := C.EAST_ROOM_X1 - 0.15
	for dz in [0.55, C.BAY_W - 0.55]:
		_furn_add("bookshelf", level, z0 + dz, Vector3(shelf_x, yb, z0 + dz), 180.0)
		stats["bookshelves"] += 1
	_furn_add("radiator", level, z0 + 3.5, Vector3(C.EAST_ROOM_X1 - 0.07, yb + 0.25, z0 + 3.5), 180.0)
	stats["radiators"] += 1
	_furn_add("ceil_lamp", level, z0 + 3.5, Vector3(5.55, yb + C.CLEAR_HEIGHT - 0.01, z0 + 3.5), 0.0)


# ---------------------------------------------------------------- MERDİVEN

func _build_stairs(level: int, yb: float) -> void:
	var gm := _new_floor_geo(level, 46.0)

	# Doğu kenarı korkuluğu (boşluk / merdiven ağzı).
	Parts.railing_z(gm, C.STAIR_X1, C.STAIR_FLIGHT_Z0, C.STAIR_ZONE_Z1, yb, C.RAIL_HEIGHT, true)
	# 2. katta A kolu boşluğunun güney kenarı (düşme koruması).
	if level == C.STOREY_COUNT - 1:
		Parts.railing_x(gm, C.STAIR_FLIGHT_Z0, C.STAIR_A_X0, C.STAIR_A_X1, yb, C.RAIL_HEIGHT, true)

	# Bu kattan üst kata çıkan iki kol + yarım sahanlık.
	if level < C.STOREY_COUNT - 1:
		var a_x0 := C.STAIR_A_X0
		var a_x1 := C.STAIR_A_X1
		var b_x0 := C.STAIR_B_X0
		var b_x1 := C.STAIR_B_X1
		for i in C.STAIR_STEPS:
			# A kolu: z 45 -> 48, y yb -> yb+1.6 (güneyden kuzeye çıkar)
			var top_a := yb + C.STAIR_RISE * float(i + 1)
			var za0 := C.STAIR_FLIGHT_Z0 + i * C.STAIR_RUN
			gm.add_box("marble", a_x0, a_x1, top_a - 0.20, top_a, za0, za0 + C.STAIR_RUN)
			# B kolu: z 48 -> 45, y yb+1.6 -> yb+3.2 (kuzeyden güneye çıkar)
			var top_b := yb + C.STAIR_HALF + C.STAIR_RISE * float(i + 1)
			var zb0 := C.STAIR_FLIGHT_Z1 - float(i + 1) * C.STAIR_RUN
			gm.add_box("marble", b_x0, b_x1, top_b - 0.20, top_b, zb0, zb0 + C.STAIR_RUN)
		# Yarım sahanlık görseli (üst yüzey yb+1.6).
		gm.add_box("marble", a_x0, b_x1, yb + C.STAIR_HALF - 0.20, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1, C.STAIR_ZONE_Z1)
		# Kesintisiz yüzey çarpışması: A rampası + sahanlık + B rampası tek ağ.
		var faces := PackedVector3Array()
		_trimesh_quad(faces, Vector3(a_x0, yb, C.STAIR_FLIGHT_Z0), Vector3(a_x1, yb, C.STAIR_FLIGHT_Z0),
			Vector3(a_x1, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1), Vector3(a_x0, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1))
		_trimesh_quad(faces, Vector3(a_x0, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1), Vector3(b_x1, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1),
			Vector3(b_x1, yb + C.STAIR_HALF, C.STAIR_ZONE_Z1), Vector3(a_x0, yb + C.STAIR_HALF, C.STAIR_ZONE_Z1))
		_trimesh_quad(faces, Vector3(b_x0, yb + C.FLOOR_HEIGHT, C.STAIR_FLIGHT_Z0), Vector3(b_x1, yb + C.FLOOR_HEIGHT, C.STAIR_FLIGHT_Z0),
			Vector3(b_x1, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1), Vector3(b_x0, yb + C.STAIR_HALF, C.STAIR_FLIGHT_Z1))
		gm.add_trimesh_collider(faces)
		# Orta korkuluk: A ve B kolları arasında eğimli korkuluklar.
		Parts.sloped_railing_z(gm, C.STAIR_A_X1, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1,
			yb, yb + C.STAIR_HALF, C.RAIL_HEIGHT, true)
		Parts.sloped_railing_z(gm, C.STAIR_A_X1, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1,
			yb + C.FLOOR_HEIGHT, yb + C.STAIR_HALF, C.RAIL_HEIGHT, true)
		# Doğu kenarı: uçuşlar ve yarım sahanlık boyunca korkuluk.
		Parts.sloped_railing_z(gm, C.STAIR_X1, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1,
			yb, yb + C.STAIR_HALF, C.RAIL_HEIGHT, true)
		Parts.sloped_railing_z(gm, C.STAIR_X1, C.STAIR_FLIGHT_Z0, C.STAIR_FLIGHT_Z1,
			yb + C.FLOOR_HEIGHT, yb + C.STAIR_HALF, C.RAIL_HEIGHT, true)
		Parts.railing_z(gm, C.STAIR_X1, C.STAIR_FLIGHT_Z1, C.STAIR_ZONE_Z1,
			yb + C.STAIR_HALF, C.RAIL_HEIGHT, true)

	# Bodrum merdiveni (zemin kat): 4 basamak + kilitli demir kapı.
	if level == 0:
		_build_basement(gm, yb)


func _trimesh_quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append(a)
	faces.append(b)
	faces.append(c)
	faces.append(a)
	faces.append(c)
	faces.append(d)


func _build_basement(gm: PansiyonGeometry, yb: float) -> void:
	var bx0 := C.BASEMENT_X0
	var bx1 := C.BASEMENT_X1
	var z0 := C.BASEMENT_Z0
	# Görsel basamaklar (bodrum -0.64 kotuna iner).
	for i in C.BASEMENT_STEPS:
		var top := -C.STAIR_RISE * float(i + 1)
		var sz0 := z0 + i * C.STAIR_RUN
		gm.add_box("concrete", bx0, bx1, -0.90, top, sz0, sz0 + C.STAIR_RUN)
	# Kesintisiz rampa çarpışması.
	_ramp_collider_geo(gm, bx0, bx1, z0, 0.0, C.BASEMENT_FLIGHT_Z1, C.BASEMENT_FLOOR)
	# Bodrum sahanlığı.
	_add_box_col(gm, "concrete", bx0, bx1, -0.90, C.BASEMENT_FLOOR, C.BASEMENT_FLIGHT_Z1, C.BASEMENT_LAND_Z1)
	gm.add_floor("concrete", bx0, bx1, C.BASEMENT_FLIGHT_Z1, C.BASEMENT_LAND_Z1, C.BASEMENT_FLOOR)
	# Kuyu duvarları (dış yüzler ve çarpışma).
	_add_box_col(gm, "concrete", bx0 - 0.20, bx0, -1.0, 0.0, z0 - 0.05, C.BASEMENT_LAND_Z1)
	_add_box_col(gm, "concrete", bx1, bx1 + 0.20, -1.0, 0.0, z0 - 0.05, C.BASEMENT_LAND_Z1)
	_add_box_col(gm, "concrete", bx0 - 0.20, bx1 + 0.20, -1.0, 0.0, C.BASEMENT_LAND_Z1, C.BASEMENT_LAND_Z1 + 0.25)
	_add_box_col(gm, "concrete", bx0 - 0.20, bx1 + 0.20, -1.0, 0.0, z0 - 0.10, z0)
	# Zemin kenar korkulukları (düşme koruması).
	Parts.railing_z(gm, bx0, z0, C.BASEMENT_LAND_Z1, yb, C.RAIL_HEIGHT, true)
	Parts.railing_z(gm, bx1, z0, C.BASEMENT_LAND_Z1, yb, C.RAIL_HEIGHT, true)
	# Kilitli demir kapı (kuzey duvarında, sahanlık sonunda).
	var dx0 := C.BASEMENT_DOOR_X0
	var dx1 := C.BASEMENT_DOOR_X1
	var dz := C.BASEMENT_LAND_Z1 - 0.02
	var dy0 := C.BASEMENT_FLOOR
	var dy1 := C.BASEMENT_FLOOR + C.BASEMENT_DOOR_H
	gm.add_box("flat", dx0 - 0.06, dx0, dy0, dy1 + 0.06, dz - 0.03, dz + 0.06, Parts.C_STEEL)
	gm.add_box("flat", dx1, dx1 + 0.06, dy0, dy1 + 0.06, dz - 0.03, dz + 0.06, Parts.C_STEEL)
	gm.add_box("flat", dx0 - 0.06, dx1 + 0.06, dy1, dy1 + 0.06, dz - 0.03, dz + 0.06, Parts.C_STEEL)
	gm.add_box("flat", dx0 + 0.02, dx1 - 0.02, dy0 + 0.04, dy1 - 0.04, dz - 0.02, dz + 0.01, Color(0.30, 0.33, 0.36))
	var bars := 8
	for i in bars + 1:
		var bx := dx0 + (dx1 - dx0) * float(i) / float(bars)
		gm.add_box("flat", bx - 0.018, bx + 0.018, dy0 + 0.02, dy1 - 0.02, dz - 0.04, dz + 0.02, Parts.C_STEEL)
	gm.add_box("flat", dx0 + 0.02, dx1 - 0.02, dy0 + 1.0, dy0 + 1.06, dz - 0.045, dz + 0.02, Parts.C_STEEL)
	gm.add_box("flat", dx0 + 0.02, dx1 - 0.02, dy0 + 0.25, dy0 + 0.30, dz - 0.045, dz + 0.02, Parts.C_STEEL)
	gm.add_box("flat", dx1 - 0.16, dx1 - 0.10, dy0 + 0.86, dy0 + 1.14, dz - 0.085, dz - 0.02, Parts.C_STEEL)
	# Kilit göbeği + kilit kolu.
	gm.add_box("flat", dx1 - 0.12, dx1 - 0.04, dy0 + 0.55, dy0 + 0.68, dz - 0.07, dz - 0.02, Color(0.86, 0.72, 0.22))
	gm.add_box("flat", dx1 - 0.09, dx1 - 0.05, dy0 + 0.55, dy0 + 0.86, dz - 0.09, dz - 0.03, Parts.C_STEEL)
	# Kapı arkası çarpışma (geçilemez).
	gm.add_collider(dx0, dx1, dy0 - 0.05, dy1 + 0.10, C.BASEMENT_LAND_Z1 - 0.04, C.BASEMENT_LAND_Z1 + 0.04)
	# Yazı.
	_sign(_floor_zones[0][_zone_key(48.0)], C.STAIR_SIGN_CLOSED, Vector3((dx0 + dx1) * 0.5, 1.72, C.BASEMENT_LAND_Z1 - 0.04), 180.0)
