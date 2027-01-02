extends Node3D

## Akpinar Fen Lisesi cevresi: OSM binalarini taban izlerinden kodla yukseltir.
## Bina basina ayri mesh (mobil isik limiti icin): kalin duvar gorunumu (sokel,
## derin pencere/kapi girintisi), egimli cati (beşik veya piramit), sacak, baca,
## cerceveli pencere ve kapi. Ic mekan yoktur; çarpışma dışbükey prizmadır.
## Veri: data/akpinar_area.json (OSM + Copernicus DEM).

const DATA_PATH := "res://data/akpinar_area.json"
const PansiyonConfig := preload("res://scripts/pansiyon_config.gd")
const PansiyonGeometry := preload("res://scripts/pansiyon_geometry.gd")

const WALL_COLORS := [
	Color(0.92, 0.82, 0.70),   # sıcak sıva
	Color(0.88, 0.78, 0.66),
	Color(0.84, 0.82, 0.78),   # açık taş sıva
	Color(0.90, 0.72, 0.58),   # tuğla tonu
	Color(0.80, 0.77, 0.70),
	Color(0.94, 0.88, 0.78),
]
const ROOF_OVERHANG := 0.38
const WALL_THICK_VISUAL := 0.24   # pencere/kapi girinti derinliği (m)

var data: Dictionary
var terrain: Node3D
var shape_counts := {}
var building_count := 0
var road_count := 0
var stats := {
	"buildings": 0, "gable_roofs": 0, "hip_roofs": 0, "flat_roofs": 0,
	"chimneys": 0, "town_windows": 0, "town_doors": 0, "town_eaves": 0,
	"wall_meshes": 0, "roof_meshes": 0,
}


func _ready() -> void:
	terrain = get_node("../Terrain")
	var text := FileAccess.get_file_as_string(DATA_PATH)
	data = JSON.parse_string(text)
	_build_buildings()
	_build_roads()


func _build_buildings() -> void:
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color.WHITE
	wall_mat.albedo_texture = load("res://assets/textures/pansiyon/plaster.png") as Texture2D
	wall_mat.normal_enabled = true
	wall_mat.normal_texture = load("res://assets/textures/pansiyon/plaster_n.png") as Texture2D
	wall_mat.roughness_texture = load("res://assets/textures/pansiyon/plaster_r.png") as Texture2D
	wall_mat.roughness = 1.0
	wall_mat.vertex_color_use_as_albedo = true
	wall_mat.uv1_scale = Vector3(0.5, 0.5, 1.0)
	wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var detail_mat := StandardMaterial3D.new()
	detail_mat.vertex_color_use_as_albedo = true
	detail_mat.roughness = 0.78
	detail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color.WHITE
	roof_mat.albedo_texture = load("res://assets/textures/pansiyon/snow.png") as Texture2D
	roof_mat.normal_enabled = true
	roof_mat.normal_texture = load("res://assets/textures/pansiyon/snow_n.png") as Texture2D
	roof_mat.roughness_texture = load("res://assets/textures/pansiyon/snow_r.png") as Texture2D
	roof_mat.roughness = 1.0
	roof_mat.uv1_scale = Vector3(0.25, 0.25, 1.0)
	roof_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	roof_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats := {"wall": wall_mat, "detail": detail_mat, "roof": roof_mat, "flat": detail_mat}

	var body := StaticBody3D.new()
	body.name = "BuildingsBody"
	add_child(body)
	var buildings_node := Node3D.new()
	buildings_node.name = "Buildings"
	add_child(buildings_node)

	var index := 0
	for b in data["buildings"]:
		var flat: Array = b["points"]
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if pts.size() < 3:
			continue
		# Pansiyonun (ek blok ve dış basamaklar dahil) üstüne binen OSM binasını ekleme.
		if _overlaps_pansiyon(pts):
			continue
		var h := float(b["height"])
		if h <= 0.0:
			h = GameConfig.BUILDING_DEFAULT_HEIGHT
		var color: Color = WALL_COLORS[index % WALL_COLORS.size()]
		var geo := PansiyonGeometry.new()
		_build_one_building(geo, body, pts, h, color)
		var bnode := Node3D.new()
		bnode.name = "Building_%d_%s" % [index, str(b["id"])]
		buildings_node.add_child(bnode)
		geo.commit(bnode, mats, "B")
		for ch in bnode.get_children():
			if ch is MeshInstance3D:
				var nm: String = ch.name
				if nm.ends_with("_wall") or nm.ends_with("_roof"):
					ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					if nm.ends_with("_wall"):
						stats["wall_meshes"] += 1
					else:
						stats["roof_meshes"] += 1
				else:
					ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		index += 1
		building_count += 1
		stats["buildings"] = building_count
	shape_counts["buildings"] = body.get_child_count()


func _build_one_building(geo, body: StaticBody3D, pts: PackedVector2Array, height: float, color: Color) -> void:
	var sum_h := 0.0
	var min_h := INF
	for p in pts:
		var th: float = terrain.height_at(p.x, p.y)
		sum_h += th
		min_h = minf(min_h, th)
	var ground := sum_h / float(pts.size())
	var bottom := min_h - GameConfig.BUILDING_BASE_SINK
	var top := ground + height
	var c := _centroid(pts)

	# --- Kalın duvarlar: her kenar dışa bakan bir dörtgen ---
	for i in range(pts.size()):
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var edge := b - a
		if edge.length() < 0.01:
			continue
		var n := _edge_normal(a, b, c)
		var out := Vector3(n.x, 0.0, n.y)
		geo.add_quad("wall",
			Vector3(a.x, bottom, a.y), Vector3(b.x, bottom, b.y),
			Vector3(b.x, top, b.y), Vector3(a.x, top, a.y), out,
			[Vector2(a.x, bottom), Vector2(b.x, bottom), Vector2(b.x, top), Vector2(a.x, top)], color)

	# --- Pencere/kapi detayları: en uzun kenara kapi, digerlerine derin pencereler ---
	var longest := 0
	var longest_len := 0.0
	for i in range(pts.size()):
		var l := pts[(i + 1) % pts.size()].distance_to(pts[i])
		if l > longest_len:
			longest_len = l
			longest = i
	for i in range(pts.size()):
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if b.distance_to(a) < 2.0:
			continue
		var n := _edge_normal(a, b, c)
		var t := (b - a).normalized()
		_add_edge_details(geo, a, t, n, (b - a).length(), bottom, ground, top, i == longest)

	# --- Egimli cati (sacakli) + baca ---
	if pts.size() == 4:
		_add_gable_roof(geo, pts, top, c, color, ground)
		stats["gable_roofs"] += 1
	elif pts.size() == 3:
		_add_hip_roof(geo, pts, top, c, ground)
		stats["hip_roofs"] += 1
	else:
		_add_hip_roof(geo, pts, top, c, ground)
		stats["hip_roofs"] += 1

	# --- Çarpışma: taban izinin alt ve üst noktalarından dışbükey prizma (içi kapalı) ---
	var hull := PackedVector3Array()
	for p in pts:
		hull.append(Vector3(p.x, bottom, p.y))
		hull.append(Vector3(p.x, top, p.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)


func _edge_normal(a: Vector2, b: Vector2, centroid: Vector2) -> Vector2:
	var edge := b - a
	var n := Vector2(edge.y, -edge.x).normalized()
	if n.dot((a + b) * 0.5 - centroid) < 0.0:
		n = -n
	return n


func _expand(pts: PackedVector2Array, c: Vector2, over: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		var d := p - c
		if d.length() < 0.001:
			out.append(p)
		else:
			out.append(p + d.normalized() * over)
	return out


func _add_edge_details(geo, a: Vector2, t: Vector2, n: Vector2, length: float,
		bottom: float, ground: float, top: float, with_door: bool) -> void:
	var glass := Color(0.10, 0.14, 0.20)
	var frame := Color(0.92, 0.90, 0.84)
	var reveal := Color(0.58, 0.55, 0.50)
	var plinth := Color(0.46, 0.46, 0.45)
	var wood := Color(0.24, 0.15, 0.10)
	var stone := Color(0.55, 0.55, 0.54)
	# Sokel: duvarin altinda kalin tas bant.
	_obox(geo, "detail", a, t, n, length * 0.5, 0.035, (bottom + ground + 0.55) * 0.5,
		length * 0.5, 0.035, (ground + 0.55 - bottom) * 0.5, plinth)
	# Kapi: en uzun kenarin ortasinda, 0.22 m derin girinti.
	var door_s := -1.0
	if with_door and length >= 2.6:
		door_s = length * 0.5
		var dhw := 0.66
		var y0 := ground + 0.04
		var y1 := minf(y0 + 2.15, top - 0.25)
		# Girinti arka paneli (koyu ahsap) ve yan/ust derinlik yuzeyleri.
		geo.add_quad("detail",
			_v(a, t, n, door_s - dhw, -WALL_THICK_VISUAL, y0), _v(a, t, n, door_s + dhw, -WALL_THICK_VISUAL, y0),
			_v(a, t, n, door_s + dhw, -WALL_THICK_VISUAL, y1), _v(a, t, n, door_s - dhw, -WALL_THICK_VISUAL, y1),
			Vector3(n.x, 0, n.y), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], wood)
		_reveal(geo, a, t, n, door_s - dhw, door_s + dhw, y0, y1, reveal)
		# Kasa + baslik.
		_obox(geo, "detail", a, t, n, door_s - dhw - 0.07, 0.05, (y0 + y1) * 0.5, 0.07, 0.05, (y1 - y0) * 0.5 + 0.07, frame)
		_obox(geo, "detail", a, t, n, door_s + dhw + 0.07, 0.05, (y0 + y1) * 0.5, 0.07, 0.05, (y1 - y0) * 0.5 + 0.07, frame)
		_obox(geo, "detail", a, t, n, door_s, 0.05, y1 + 0.07, dhw + 0.14, 0.05, 0.07, frame)
		# Basamaklar.
		_obox(geo, "detail", a, t, n, door_s, 0.20, ground - 0.02, dhw + 0.25, 0.20, 0.06, stone)
		_obox(geo, "detail", a, t, n, door_s, 0.38, ground - 0.14, dhw + 0.38, 0.16, 0.06, stone)
		stats["town_doors"] += 1
	# Derin pencereler: girinti 0.24 m; cerceve, denizlik ve orta kayit.
	var count := clampi(int(length / 3.2), 1, 5)
	var win_w := 0.62
	var win_y0 := ground + 1.05
	var win_y1 := minf(ground + 2.35, top - 0.45)
	if win_y1 - win_y0 < 0.7:
		return
	var spacing := length / float(count)
	for k in range(count):
		var s := spacing * (float(k) + 0.5)
		if door_s >= 0.0 and absf(s - door_s) < win_w + 1.15:
			continue
		var s0 := s - win_w
		var s1 := s + win_w
		# Cam (duvarin 0.24 m icinde), arkasini duvar kapatir; disaridan girinti gorunur.
		geo.add_quad("detail",
			_v(a, t, n, s0, -WALL_THICK_VISUAL, win_y0), _v(a, t, n, s1, -WALL_THICK_VISUAL, win_y0),
			_v(a, t, n, s1, -WALL_THICK_VISUAL, win_y1), _v(a, t, n, s0, -WALL_THICK_VISUAL, win_y1),
			Vector3(n.x, 0, n.y), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], glass)
		_reveal(geo, a, t, n, s0, s1, win_y0, win_y1, reveal)
		# Cerceve: sol, sag, ust, alt + orta kayit.
		_obox(geo, "detail", a, t, n, s0 - 0.045, 0.04, (win_y0 + win_y1) * 0.5, 0.05, 0.065, (win_y1 - win_y0) * 0.5 + 0.06, frame)
		_obox(geo, "detail", a, t, n, s1 + 0.045, 0.04, (win_y0 + win_y1) * 0.5, 0.05, 0.065, (win_y1 - win_y0) * 0.5 + 0.06, frame)
		_obox(geo, "detail", a, t, n, s, 0.04, win_y1 + 0.05, win_w + 0.10, 0.065, 0.055, frame)
		_obox(geo, "detail", a, t, n, s, 0.07, win_y0 - 0.055, win_w + 0.16, 0.13, 0.055, frame)
		_obox(geo, "detail", a, t, n, s, 0.04, (win_y0 + win_y1) * 0.5, 0.025, 0.045, (win_y1 - win_y0) * 0.5, frame)
		_obox(geo, "detail", a, t, n, s, 0.04, (win_y0 + win_y1) * 0.5 + 0.12, win_w, 0.045, 0.025, frame)
		stats["town_windows"] += 1


## Girinti yan yuzeyleri: pencere/kapi boslugunun icine bakan 4 parca.
func _reveal(geo, a: Vector2, t: Vector2, n: Vector2, s0: float, s1: float, y0: float, y1: float, color: Color) -> void:
	# Sol ve sag yan yuzler (normal -t / +t yonunde iceri bakar).
	geo.add_quad("detail",
		_v(a, t, n, s0, 0.0, y0), _v(a, t, n, s0, -WALL_THICK_VISUAL, y0),
		_v(a, t, n, s0, -WALL_THICK_VISUAL, y1), _v(a, t, n, s0, 0.0, y1),
		Vector3(t.x, 0, t.y), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], color)
	geo.add_quad("detail",
		_v(a, t, n, s1, 0.0, y0), _v(a, t, n, s1, -WALL_THICK_VISUAL, y0),
		_v(a, t, n, s1, -WALL_THICK_VISUAL, y1), _v(a, t, n, s1, 0.0, y1),
		-Vector3(t.x, 0, t.y), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], color)
	# Ust ve alt girinti yuzleri.
	geo.add_quad("detail",
		_v(a, t, n, s0, 0.0, y1), _v(a, t, n, s1, 0.0, y1),
		_v(a, t, n, s1, -WALL_THICK_VISUAL, y1), _v(a, t, n, s0, -WALL_THICK_VISUAL, y1),
		Vector3(0, -1, 0), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], color)
	geo.add_quad("detail",
		_v(a, t, n, s0, 0.0, y0), _v(a, t, n, s1, 0.0, y0),
		_v(a, t, n, s1, -WALL_THICK_VISUAL, y0), _v(a, t, n, s0, -WALL_THICK_VISUAL, y0),
		Vector3(0, 1, 0), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], color)


func _v(a: Vector2, t: Vector2, n: Vector2, s: float, o: float, y: float) -> Vector3:
	return Vector3(a.x + t.x * s + n.x * o, y, a.y + t.y * s + n.y * o)


## Kenar dogrultusunda yonlu kutu (duvar yuzu boyunca uzanan cerceve/sacak/duvar detayi).
func _obox(geo, key: String, a: Vector2, t: Vector2, n: Vector2, s_mid: float, o_mid: float, y_mid: float,
		hs: float, ho: float, hy: float, color: Color) -> void:
	var tv := Vector3(t.x, 0, t.y)
	var nv := Vector3(n.x, 0, n.y)
	var p := func(su: float, ou: float, yu: float) -> Vector3:
		return _v(a, t, n, s_mid + su * hs, o_mid + ou * ho, y_mid + yu * hy)
	var c000: Vector3 = p.call(-1, -1, -1)
	var c100: Vector3 = p.call(1, -1, -1)
	var c110: Vector3 = p.call(1, 1, -1)
	var c010: Vector3 = p.call(-1, 1, -1)
	var c001: Vector3 = p.call(-1, -1, 1)
	var c101: Vector3 = p.call(1, -1, 1)
	var c111: Vector3 = p.call(1, 1, 1)
	var c011: Vector3 = p.call(-1, 1, 1)
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	geo.add_quad(key, c000, c100, c110, c010, -Vector3.UP, uvs, color)
	geo.add_quad(key, c001, c101, c111, c011, Vector3.UP, uvs, color)
	geo.add_quad(key, c000, c010, c011, c001, -tv, uvs, color)
	geo.add_quad(key, c100, c110, c111, c101, tv, uvs, color)
	geo.add_quad(key, c000, c100, c101, c001, -nv, uvs, color)
	geo.add_quad(key, c010, c110, c111, c011, nv, uvs, color)


func _add_gable_roof(geo, pts: PackedVector2Array, top: float, c: Vector2, color: Color, ground: float) -> void:
	var e0 := pts[1] - pts[0]
	var e1 := pts[2] - pts[1]
	var e2 := pts[3] - pts[2]
	var e3 := pts[0] - pts[3]
	var long_02 := e0.length() + e2.length()
	var long_13 := e1.length() + e3.length()
	var p0: Vector2
	var p1: Vector2
	var p2: Vector2
	var p3: Vector2
	if long_02 >= long_13:
		p0 = pts[0]; p1 = pts[1]; p2 = pts[2]; p3 = pts[3]
	else:
		p0 = pts[1]; p1 = pts[2]; p2 = pts[3]; p3 = pts[0]
	var short_len := minf((p1 - p0).length(), (p2 - p1).length())
	var ridge_h := clampf(short_len * GameConfig.ROOF_GABLE_RATIO,
		GameConfig.ROOF_GABLE_MIN, GameConfig.ROOF_GABLE_MAX)
	# Sacak: cati taban izin disina tasar.
	var ext := _expand(PackedVector2Array([p0, p1, p2, p3]), c, ROOF_OVERHANG)
	var q0 := ext[0]; var q1 := ext[1]; var q2 := ext[2]; var q3 := ext[3]
	var ridge_y := top + ridge_h
	var r1 := Vector3((q1.x + q2.x) * 0.5, ridge_y, (q1.y + q2.y) * 0.5)
	var r2 := Vector3((q3.x + q0.x) * 0.5, ridge_y, (q3.y + q0.y) * 0.5)
	# Iki cati egimi (kar PBR, UV dunya x/z).
	_roof_quad(geo, Vector3(q0.x, top, q0.y), Vector3(q1.x, top, q1.y), r1, r2, Vector3.UP)
	_roof_quad(geo, Vector3(q2.x, top, q2.y), Vector3(q3.x, top, q3.y), r2, r1, Vector3.UP)
	# Alinlik duvarlari (orijinal taban izinden iki uca).
	var n1 := Vector2((pts[2].x + pts[1].x) * 0.5 - c.x, (pts[2].y + pts[1].y) * 0.5 - c.y).normalized()
	geo.add_tri("wall", Vector3(pts[1].x, top, pts[1].y), Vector3(pts[2].x, top, pts[2].y), r1,
		Vector3(n1.x, 0, n1.y), color)
	var n2 := Vector2((pts[3].x + pts[0].x) * 0.5 - c.x, (pts[3].y + pts[0].y) * 0.5 - c.y).normalized()
	geo.add_tri("wall", Vector3(pts[3].x, top, pts[3].y), Vector3(pts[0].x, top, pts[0].y), r2,
		Vector3(n2.x, 0, n2.y), color)
	# Sacak alinlik kabi (fascia) ve alt yuzey.
	_add_eaves(geo, PackedVector2Array([q0, q1, q2, q3]), c, top)
	_add_chimneys(geo, r1, r2, ridge_y)
	# Taban genisletme kullanilmadi; ext taban izi sadece cati icin.
	stats["town_eaves"] += 4


func _add_hip_roof(geo, pts: PackedVector2Array, top: float, c: Vector2, ground: float) -> void:
	var ext := _expand(pts, c, ROOF_OVERHANG)
	var long_len := 0.0
	for i in range(ext.size()):
		long_len = maxf(long_len, ext[(i + 1) % ext.size()].distance_to(ext[i]))
	var ridge_h := clampf(long_len * 0.16, GameConfig.ROOF_GABLE_MIN, 1.8)
	var apex := Vector3(c.x, top + ridge_h, c.y)
	for i in range(ext.size()):
		var a := ext[i]
		var b := ext[(i + 1) % ext.size()]
		_roof_tri(geo, Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), apex, Vector3.UP)
	_add_eaves(geo, ext, c, top)
	_add_chimneys(geo, apex, apex, top + ridge_h)
	stats["town_eaves"] += ext.size()


func _roof_quad(geo, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	geo.add_quad("roof", a, b, c, d, out,
		[Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(d.x, d.z)], Color.WHITE)


func _roof_tri(geo, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	geo.add_tri("roof", a, b, c, out, Color.WHITE)


## Sacak: cati kenarlari boyunca ince alinlik kabi + alt yuzey.
func _add_eaves(geo, ext: PackedVector2Array, c: Vector2, top: float) -> void:
	var dark := Color(0.34, 0.36, 0.40)
	for i in range(ext.size()):
		var a := ext[i]
		var b := ext[(i + 1) % ext.size()]
		var e := b - a
		if e.length() < 0.01:
			continue
		var t := e.normalized()
		var n := _edge_normal(a, b, c)
		_obox(geo, "detail", a, t, n, e.length() * 0.5, 0.0, top - 0.055, e.length() * 0.5, 0.045, 0.06, dark)


func _add_chimneys(geo, r1: Vector3, r2: Vector3, ridge_y: float) -> void:
	var centers: Array = []
	if r1.distance_to(r2) > 1.5:
		centers.append(r1.lerp(r2, 0.30))
		centers.append(r1.lerp(r2, 0.72))
	else:
		centers.append(r1)
	for m in centers:
		var w := 0.32
		var y0 := ridge_y - 0.45
		var y1 := ridge_y + 1.05
		var brick := Color(0.56, 0.42, 0.34)
		var cap := Color(0.32, 0.33, 0.36)
		geo.add_box("detail", m.x - w, m.x + w, y0, y1, m.z - w, m.z + w, brick)
		geo.add_box("detail", m.x - w - 0.10, m.x + w + 0.10, y1, y1 + 0.14, m.z - w - 0.10, m.z + w + 0.10, cap)
		geo.add_box("detail", m.x - 0.14, m.x + 0.14, y1 + 0.14, y1 + 0.48, m.z - 0.14, m.z + 0.14, cap)
		stats["chimneys"] += 1


func _overlaps_pansiyon(pts: PackedVector2Array) -> bool:
	# Yerel dikdörtgenler: ana bina, güney ek blok, dış basamaklar (+0.3 m pay).
	var local_rects := [
		[PansiyonConfig.X_WEST - 0.3, PansiyonConfig.X_EAST + 0.3, PansiyonConfig.Z_SOUTH - 0.3, PansiyonConfig.Z_NORTH + 0.3],
		[PansiyonConfig.ANNEX_X0 - 0.3, PansiyonConfig.ANNEX_X1 + 0.3, PansiyonConfig.ANNEX_Z0 - 0.3, PansiyonConfig.Z_SOUTH + 0.3],
		[-PansiyonConfig.EXT_STEP_W * 0.5 - 0.3, PansiyonConfig.EXT_STEP_W * 0.5 + 0.3,
			PansiyonConfig.ANNEX_Z0 - PansiyonConfig.EXT_STEPS * PansiyonConfig.EXT_STEP_RUN - 0.3,
			PansiyonConfig.ANNEX_Z0 + 0.3],
	]
	for r in local_rects:
		var a := PansiyonConfig.to_world(Vector3(r[0], 0.0, r[2]))
		var b := PansiyonConfig.to_world(Vector3(r[1], 0.0, r[2]))
		var c := PansiyonConfig.to_world(Vector3(r[1], 0.0, r[3]))
		var d := PansiyonConfig.to_world(Vector3(r[0], 0.0, r[3]))
		var rect := PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(d.x, d.z)])
		if _polys_overlap(pts, rect):
			return true
	return false


func _polys_overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for p in a:
		if Geometry2D.is_point_in_polygon(p, b):
			return true
	for p in b:
		if Geometry2D.is_point_in_polygon(p, a):
			return true
	for i in range(a.size()):
		var a0 := a[i]
		var a1 := a[(i + 1) % a.size()]
		for j in range(b.size()):
			if Geometry2D.segment_intersects_segment(a0, a1, b[j], b[(j + 1) % b.size()]) != null:
				return true
	return false


func _build_roads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in data["roads"]:
		var flat: Array = r["points"]
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if pts.size() < 2:
			continue
		var half_w := float(r["width"]) * 0.5
		var left: Array = []
		var right: Array = []
		for i in range(pts.size()):
			var prev := pts[maxi(i - 1, 0)]
			var next := pts[mini(i + 1, pts.size() - 1)]
			var dir := (next - prev).normalized()
			var side := Vector2(-dir.y, dir.x) * half_w
			var pl := pts[i] + side
			var pr := pts[i] - side
			left.append(Vector3(pl.x, terrain.height_at(pl.x, pl.y) + GameConfig.ROAD_OFFSET, pl.y))
			right.append(Vector3(pr.x, terrain.height_at(pr.x, pr.y) + GameConfig.ROAD_OFFSET, pr.y))
		for i in range(pts.size() - 1):
			_quad(st, left[i], right[i], right[i + 1], left[i + 1], Vector3.UP, Color.WHITE)
		road_count += 1

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.25, 0.28)
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Roads"
	st.generate_normals()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _centroid(pts: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for p in pts:
		s += p
	return s / float(pts.size())


## Dörtgen ekler; üçgen sırasını dışa bakan normal'e göre düzeltir.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		out: Vector3, color: Color) -> void:
	st.set_color(color)
	if (b - a).cross(c - a).dot(out) >= 0.0:
		_tri(st, a, b, c, out, color)
		_tri(st, a, c, d, out, color)
	else:
		_tri(st, a, c, b, out, color)
		_tri(st, a, d, c, out, color)


## Üçgen ekler; sırayı normal'e göre düzeltir.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		out: Vector3, color: Color) -> void:
	st.set_color(color)
	var pts := [a, b, c] if (b - a).cross(c - a).dot(out) >= 0.0 else [a, c, b]
	for p in pts:
		st.set_uv(Vector2(p.x, p.z))
		st.add_vertex(p)
