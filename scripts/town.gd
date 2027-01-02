extends Node3D

## Ladik kasabası: OSM binalarını taban izlerinden (footprint) kodla yükseltir,
## çatı ekler (dikdörtgenler beşik, diğerleri düz), çarpışma koyar ve yolları
## araziye serer. Veri: data/ladik_area.json (OSM + Copernicus DEM).

const DATA_PATH := "res://data/ladik_area.json"
const PansiyonConfig := preload("res://scripts/pansiyon_config.gd")

const WALL_COLORS := [
	Color(0.86, 0.82, 0.74),
	Color(0.82, 0.76, 0.66),
	Color(0.78, 0.78, 0.80),
	Color(0.84, 0.72, 0.62),
	Color(0.74, 0.72, 0.68),
	Color(0.88, 0.86, 0.80),
]

var data: Dictionary
var terrain: Node3D
var building_count := 0
var road_count := 0


func _ready() -> void:
	terrain = get_node("../Terrain")
	var text := FileAccess.get_file_as_string(DATA_PATH)
	data = JSON.parse_string(text)
	_build_buildings()
	_build_roads()


func _build_buildings() -> void:
	var st_wall := SurfaceTool.new()
	st_wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_roof := SurfaceTool.new()
	st_roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "BuildingsBody"
	add_child(body)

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
		index += 1
		_add_building(st_wall, st_roof, body, pts, h, color)
		building_count += 1

	if building_count > 0:
		var wall_mat := StandardMaterial3D.new()
		wall_mat.vertex_color_use_as_albedo = true
		wall_mat.roughness = 0.9
		st_wall.generate_normals()
		var wall_mesh := st_wall.commit()
		var wall_mi := MeshInstance3D.new()
		wall_mi.name = "BuildingWalls"
		wall_mi.mesh = wall_mesh
		wall_mi.material_override = wall_mat
		wall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wall_mi)

		var roof_mat := StandardMaterial3D.new()
		roof_mat.albedo_color = Color.WHITE  # karla kaplı çatı (PBR kar dokusu)
		roof_mat.albedo_texture = load("res://assets/textures/pansiyon/snow.png") as Texture2D
		roof_mat.normal_enabled = true
		roof_mat.normal_texture = load("res://assets/textures/pansiyon/snow_n.png") as Texture2D
		roof_mat.roughness_texture = load("res://assets/textures/pansiyon/snow_r.png") as Texture2D
		roof_mat.roughness = 1.0
		roof_mat.uv1_scale = Vector3(0.25, 0.25, 1.0)
		roof_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		roof_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st_roof.generate_normals()
		var roof_mesh := st_roof.commit()
		var roof_mi := MeshInstance3D.new()
		roof_mi.name = "BuildingRoofs"
		roof_mi.mesh = roof_mesh
		roof_mi.material_override = roof_mat
		roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(roof_mi)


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


func _add_building(st_wall: SurfaceTool, st_roof: SurfaceTool, body: StaticBody3D,
		pts: PackedVector2Array, height: float, color: Color) -> void:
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

	# --- Duvarlar: her kenar dışa bakan bir dörtgen ---
	for i in range(pts.size()):
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var edge := b - a
		if edge.length() < 0.01:
			continue
		var n := Vector2(edge.y, -edge.x).normalized()
		if n.dot((a + b) * 0.5 - c) < 0.0:
			n = -n
		var out := Vector3(n.x, 0.0, n.y)
		var v0 := Vector3(a.x, bottom, a.y)
		var v1 := Vector3(b.x, bottom, b.y)
		var v2 := Vector3(b.x, top, b.y)
		var v3 := Vector3(a.x, top, a.y)
		_quad(st_wall, v0, v1, v2, v3, out, color)

	# --- Çatı ---
	if pts.size() == 4:
		_add_gable_roof(st_wall, st_roof, pts, top, c, color)
	else:
		_add_flat_roof(st_roof, pts, top)

	# --- Çarpışma: taban izinin alt ve üst noktalarından dışbükey prizma ---
	var hull := PackedVector3Array()
	for p in pts:
		hull.append(Vector3(p.x, bottom, p.y))
		hull.append(Vector3(p.x, top, p.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)


## Dörtgen tabanlı bina: mahya uzun kenarlara paralel, iki eğimli çatı + alınlık.
func _add_gable_roof(st_wall: SurfaceTool, st_roof: SurfaceTool, pts: PackedVector2Array,
		top: float, c: Vector2, color: Color) -> void:
	var e0 := pts[1] - pts[0]
	var e1 := pts[2] - pts[1]
	var e2 := pts[3] - pts[2]
	var e3 := pts[0] - pts[3]
	var long_02 := e0.length() + e2.length()
	var long_13 := e1.length() + e3.length()
	# Uzun kenarlar: (p0,p1) ve (p2,p3) ya da (p1,p2) ve (p3,p0).
	var p0: Vector2
	var p1: Vector2
	var p2: Vector2
	var p3: Vector2
	if long_02 >= long_13:
		p0 = pts[0]
		p1 = pts[1]
		p2 = pts[2]
		p3 = pts[3]
	else:
		p0 = pts[1]
		p1 = pts[2]
		p2 = pts[3]
		p3 = pts[0]
	var short_len := minf((p1 - p0).length(), (p2 - p1).length())
	var ridge_h := clampf(short_len * GameConfig.ROOF_GABLE_RATIO,
		GameConfig.ROOF_GABLE_MIN, GameConfig.ROOF_GABLE_MAX)
	var ridge_y := top + ridge_h
	var r1 := Vector3((p1.x + p2.x) * 0.5, ridge_y, (p1.y + p2.y) * 0.5)
	var r2 := Vector3((p3.x + p0.x) * 0.5, ridge_y, (p3.y + p0.y) * 0.5)
	# İki çatı eğimi.
	_quad(st_roof,
		Vector3(p0.x, top, p0.y), Vector3(p1.x, top, p1.y), r1, r2,
		Vector3.UP, Color.WHITE)
	_quad(st_roof,
		Vector3(p2.x, top, p2.y), Vector3(p3.x, top, p3.y), r2, r1,
		Vector3.UP, Color.WHITE)
	# Alınlık duvarları (üçgen).
	var n1 := Vector2((p1.x + p2.x) * 0.5 - c.x, (p1.y + p2.y) * 0.5 - c.y).normalized()
	_tri(st_wall,
		Vector3(p1.x, top, p1.y), Vector3(p2.x, top, p2.y), r1,
		Vector3(n1.x, 0.0, n1.y), color)
	var n2 := Vector2((p3.x + p0.x) * 0.5 - c.x, (p3.y + p0.y) * 0.5 - c.y).normalized()
	_tri(st_wall,
		Vector3(p3.x, top, p3.y), Vector3(p0.x, top, p0.y), r2,
		Vector3(n2.x, 0.0, n2.y), color)


## Diğer taban izleri: düz çatı (karla kaplı).
func _add_flat_roof(st_roof: SurfaceTool, pts: PackedVector2Array, top: float) -> void:
	var indices := Geometry2D.triangulate_polygon(pts)
	var i := 0
	while i + 2 < indices.size():
		var a := pts[indices[i]]
		var b := pts[indices[i + 1]]
		var c := pts[indices[i + 2]]
		_tri(st_roof, Vector3(a.x, top, a.y), Vector3(b.x, top, b.y),
			Vector3(c.x, top, c.y), Vector3.UP, Color.WHITE)
		i += 3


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
