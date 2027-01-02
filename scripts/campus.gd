extends Node3D

## Akpinar Fen Lisesi yerleskesi cevresi (Aşama C):
## geniş ağaçlı bahçe (MultiMesh çamlar), Pansiyon girişinden en yakın OSM
## yoluna giriş yolu + kaldırım, dış lavabolar (2 bank x 4 = 8), bahçe
## lamba direkleri (gerçek ışık için konumlar), giriş yolu boyunca çit.
## Ağaçlar/çit/lavabolar kodla üretilmiş kendi geometrimizdir (CC0).

const DATA_PATH := "res://data/akpinar_area.json"
const PansiyonConfig := preload("res://scripts/pansiyon_config.gd")
const PansiyonGeometry := preload("res://scripts/pansiyon_geometry.gd")

const TREE_TARGET := 210
const PATH_HALF_W := 1.5
const SIDEWALK_W := 0.9
const POLE_COUNT := 8
const FENCE_START := 4.0
const FENCE_END := 44.0
const FENCE_OFFSET := 3.15

var terrain: Node3D
var shape_counts := {}
var stats := {"trees": 0, "path_length": 0.0, "sidewalks": 0, "lamp_poles": 0,
	"washbasins": 0, "washbasin_banks": 0, "fence_segments": 0, "garden_trees": 0}

var _lamp_positions: Array = []
var _lamp_mat: StandardMaterial3D
var _path_pts: Array = []     # yoğun noktalar (şerit ve yürüyüş için)
var _path_cum: Array = []     # her noktanın kümülatif mesafesi
var _path_total := 0.0
var _road_target := Vector2.ZERO
var _data: Dictionary
var _building_polys: Array = []
var _road_segs: Array = []


func _ready() -> void:
	terrain = get_node("../Terrain")
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	for b in _data["buildings"]:
		var flat: Array = b["points"]
		var poly := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			poly.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if poly.size() >= 3:
			_building_polys.append(poly)
	for r in _data["roads"]:
		var flat2: Array = r["points"]
		for i in range(0, flat2.size() - 2, 2):
			_road_segs.append([Vector2(float(flat2[i]), float(flat2[i + 1])),
				Vector2(float(flat2[i + 2]), float(flat2[i + 3])), float(r["width"])])
	_compute_path()
	_build_path_and_sidewalks()
	_build_lamps()
	_build_fence()
	_build_washbasins()
	_build_trees()


# ---------------------------------------------------------------- giriş yolu

func get_lamp_positions() -> Array:
	return _lamp_positions


func set_lamp_glow(on: bool) -> void:
	if _lamp_mat != null:
		_lamp_mat.albedo_color = Color(1.0, 0.92, 0.72) if on else Color(0.30, 0.31, 0.34)


func _compute_path() -> void:
	var start_local := Vector3(0.0, 0.0, PansiyonConfig.ANNEX_Z0 - PansiyonConfig.EXT_STEPS * PansiyonConfig.EXT_STEP_RUN)
	var start_world: Vector3 = PansiyonConfig.to_world(start_local)
	var stairs := Vector2(start_world.x, start_world.z + 0.8)
	# Pansiyonun doğu duvarının önünden geçen giriş yolu: basamak önü -> doğu -> OSM yolu.
	var bend := Vector2(stairs.x + 12.7, stairs.y + 2.9)
	var best := INF
	var target := bend
	for s in _road_segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var ab := b - a
		var t := clampf((bend - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q := a + ab * t
		var d := bend.distance_to(q)
		if d < best:
			best = d
			target = q
	_road_target = target
	# Yoğun noktalar: her 2 m'de bir.
	var raw: Array = [stairs, bend, target]
	_path_pts.clear()
	_path_cum.clear()
	_path_total = 0.0
	var prev := stairs
	_path_pts.append(prev)
	_path_cum.append(0.0)
	for i in range(1, raw.size()):
		var a2: Vector2 = raw[i - 1]
		var b2: Vector2 = raw[i]
		var seg_len := a2.distance_to(b2)
		var n := maxi(1, int(ceil(seg_len / 2.0)))
		for k in range(1, n + 1):
			var p := a2.lerp(b2, float(k) / float(n))
			_path_total += prev.distance_to(p)
			_path_pts.append(p)
			_path_cum.append(_path_total)
			prev = p
	stats["path_length"] = snappedf(_path_total, 0.1)


func _path_at(s: float) -> Vector2:
	if _path_pts.size() < 2:
		return Vector2.ZERO
	var dist := clampf(s, 0.0, _path_total)
	for i in range(1, _path_pts.size()):
		if float(_path_cum[i]) >= dist:
			var c0: float = _path_cum[i - 1]
			var c1: float = _path_cum[i]
			var t := clampf((dist - c0) / maxf(c1 - c0, 0.0001), 0.0, 1.0)
			return (_path_pts[i - 1] as Vector2).lerp(_path_pts[i], t)
	return _path_pts[_path_pts.size() - 1]


func _path_tangent(s: float) -> Vector2:
	if _path_pts.size() < 2:
		return Vector2.RIGHT
	var dist := clampf(s, 0.0, _path_total)
	for i in range(1, _path_pts.size()):
		if float(_path_cum[i]) >= dist:
			return ((_path_pts[i] as Vector2) - (_path_pts[i - 1] as Vector2)).normalized()
	return ((_path_pts[_path_pts.size() - 1] as Vector2) - (_path_pts[_path_pts.size() - 2] as Vector2)).normalized()


func _path_dir() -> Vector2:
	return _path_tangent(_path_total * 0.5)


func _strip(st: SurfaceTool, pts: Array, half_w: float, offset: float, raise_y: float, color: Color) -> void:
	var left: Array = []
	var right: Array = []
	for i in range(pts.size()):
		var prev: Vector2 = pts[maxi(i - 1, 0)]
		var next: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var dir := (next - prev).normalized()
		var side := Vector2(-dir.y, dir.x)
		var c: Vector2 = pts[i] + side * offset
		var pl := c + side * half_w
		var pr := c - side * half_w
		left.append(Vector3(pl.x, terrain.height_at(pl.x, pl.y) + raise_y, pl.y))
		right.append(Vector3(pr.x, terrain.height_at(pr.x, pr.y) + raise_y, pr.y))
	for i in range(pts.size() - 1):
		var quad := [left[i], right[i], right[i + 1], left[i + 1]]
		for k in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = quad[k]
			st.set_color(color)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)


func _build_path_and_sidewalks() -> void:
	# Giriş yolu: kardan temizlenmiş taş/kaldırım yolu.
	var st_path := SurfaceTool.new()
	st_path.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(st_path, _path_pts, PATH_HALF_W, 0.0, 0.055, Color(0.54, 0.55, 0.56))
	var mat_path := StandardMaterial3D.new()
	mat_path.albedo_color = Color.WHITE
	mat_path.vertex_color_use_as_albedo = true
	mat_path.albedo_texture = load("res://assets/textures/pansiyon/tile_gray.png") as Texture2D
	mat_path.normal_enabled = true
	mat_path.normal_texture = load("res://assets/textures/pansiyon/tile_gray_n.png") as Texture2D
	mat_path.roughness_texture = load("res://assets/textures/pansiyon/tile_gray_r.png") as Texture2D
	mat_path.roughness = 1.0
	mat_path.uv1_scale = Vector3(0.55, 0.55, 1.0)
	mat_path.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi_path := MeshInstance3D.new()
	mi_path.name = "EntryPath"
	mi_path.mesh = st_path.commit()
	mi_path.material_override = mat_path
	mi_path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi_path)

	# Kaldırımlar: yolun iki yanında 0.9 m genişlik, 0.11 m yüksek şerit.
	var st_sw := SurfaceTool.new()
	st_sw.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_v in [-1.0, 1.0]:
		var sign: float = sign_v
		_strip(st_sw, _path_pts, SIDEWALK_W * 0.5, sign * (PATH_HALF_W + SIDEWALK_W * 0.5 + 0.04), 0.11, Color(0.72, 0.73, 0.75))
		stats["sidewalks"] += 1
	var mat_sw := StandardMaterial3D.new()
	mat_sw.albedo_color = Color.WHITE
	mat_sw.vertex_color_use_as_albedo = true
	mat_sw.roughness = 0.85
	mat_sw.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi_sw := MeshInstance3D.new()
	mi_sw.name = "Sidewalks"
	mi_sw.mesh = st_sw.commit()
	mi_sw.material_override = mat_sw
	mi_sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi_sw)


# ---------------------------------------------------------------- lamba direkleri

func _build_lamps() -> void:
	var geo := PansiyonGeometry.new()
	var total: float = _path_total
	var metal := Color(0.20, 0.22, 0.25)
	for i in range(POLE_COUNT):
		var s: float = 4.0 + (total - 8.0) * float(i) / float(maxi(POLE_COUNT - 1, 1))
		var sign := 1.0 if i % 2 == 0 else -1.0
		var dir := _path_tangent(s)
		var side := Vector2(-dir.y, dir.x)
		var p: Vector2 = _path_at(s) + side * sign * (PATH_HALF_W + SIDEWALK_W + 0.65)
		var base_y: float = terrain.height_at(p.x, p.y)
		# Direk gövdesi (0.16 x 4.2 m) + kol + ampul başlığı.
		geo.add_box("metal", p.x - 0.08, p.x + 0.08, base_y - 0.1, base_y + 4.2, p.y - 0.08, p.y + 0.08, metal)
		var arm_end: Vector2 = _path_at(s) + side * sign * (PATH_HALF_W - 0.35)
		var arm_y := base_y + 4.16
		geo.add_box("head", minf(p.x, arm_end.x) - 0.04, maxf(p.x, arm_end.x) + 0.04,
			arm_y - 0.04, arm_y + 0.04, minf(p.y, arm_end.y) - 0.04, maxf(p.y, arm_end.y) + 0.04, metal)
		geo.add_box("head", arm_end.x - 0.20, arm_end.x + 0.20, arm_y - 0.22, arm_y - 0.04,
			arm_end.y - 0.16, arm_end.y + 0.16, Color.WHITE)
		_lamp_positions.append({"pos": Vector3(arm_end.x, arm_y - 0.30, arm_end.y)})
		stats["lamp_poles"] += 1
	var mat_metal := StandardMaterial3D.new()
	mat_metal.albedo_color = Color.WHITE
	mat_metal.vertex_color_use_as_albedo = true
	mat_metal.roughness = 0.7
	mat_metal.metallic = 0.25
	mat_metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_mat.albedo_color = Color(0.30, 0.31, 0.34)
	_lamp_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats := {"metal": mat_metal, "head": _lamp_mat, "flat": mat_metal}
	geo.commit(self, mats, "LampPoles")


# ---------------------------------------------------------------- çit

func _build_fence() -> void:
	var geo := PansiyonGeometry.new()
	var wood := Color(0.36, 0.26, 0.19)
	var stone := Color(0.58, 0.58, 0.56)
	var fence_end := minf(FENCE_END, _path_total - 2.0)
	for sign_v in [-1.0, 1.0]:
		var sign: float = sign_v
		var offset: float = sign * FENCE_OFFSET
		# Korkuluklar: 4 m'lik parçalar arasında 2 yatay çıta.
		var n := int(ceil((fence_end - FENCE_START) / 4.0))
		for i in range(n):
			var s0 := FENCE_START + (fence_end - FENCE_START) * float(i) / float(n)
			var s1 := FENCE_START + (fence_end - FENCE_START) * float(i + 1) / float(n)
			var smid := (s0 + s1) * 0.5
			var tdir := _path_tangent(smid)
			var side := Vector2(-tdir.y, tdir.x)
			var a: Vector2 = _path_at(s0) + side * offset
			var b: Vector2 = _path_at(s1) + side * offset
			var ya: float = terrain.height_at(a.x, a.y)
			var yb: float = terrain.height_at(b.x, b.y)
			# Taş direkler (her parça başında 0.30 x 1.25 m).
			var post_y := ya + 1.25 * 0.5
			geo.add_box("detail", a.x - 0.15, a.x + 0.15, ya - 0.15, ya + 1.25, a.y - 0.15, a.y + 0.15, stone)
			# İki yatay ahşap çıta (a-b doğrultusunda yönlü kutu).
			var t := (b - a)
			var hlen := maxf(t.length(), 0.01)
			t = t / hlen
			for rail in [[0.42, 0.09], [0.92, 0.09]]:
				var y_mid: float = (ya + yb) * 0.5 + float(rail[0])
				_fence_box(geo, a, t, hlen * 0.5, 0.0, y_mid, hlen * 0.5, 0.035, float(rail[1]) * 0.5, wood)
			# Çarpışma: ince kutu.
			var mid := (a + b) * 0.5
			var rot_y := atan2(-t.y, t.x)
			geo.add_collider_rot(Vector3(mid.x, (ya + yb) * 0.5 + 0.62, mid.y),
				Vector3(hlen, 1.24, 0.12), Vector3(0.0, rot_y, 0.0))
			stats["fence_segments"] += 1
		# Giriş kapısı taş sütunları (yolun iki kenarında).
		var gdir := _path_tangent(2.0)
		var gside := Vector2(-gdir.y, gdir.x)
		var gate: Vector2 = _path_at(2.0) + gside * (sign * (PATH_HALF_W + SIDEWALK_W + 0.20))
		var gy: float = terrain.height_at(gate.x, gate.y)
		geo.add_box("detail", gate.x - 0.30, gate.x + 0.30, gy - 0.1, gy + 2.0, gate.y - 0.30, gate.y + 0.30, stone)
		geo.add_box("detail", gate.x - 0.38, gate.x + 0.38, gy + 2.0, gy + 2.16, gate.y - 0.38, gate.y + 0.38, Color(0.38, 0.38, 0.40))
		geo.add_collider(gate.x - 0.30, gate.x + 0.30, gy - 0.1, gy + 2.0, gate.y - 0.30, gate.y + 0.30)
	var mat_detail := StandardMaterial3D.new()
	mat_detail.vertex_color_use_as_albedo = true
	mat_detail.roughness = 0.82
	mat_detail.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats := {"detail": mat_detail, "flat": mat_detail}
	geo.commit(self, mats, "Fence")
	geo.commit_colliders(self, "FenceBody")


func _fence_box(geo, a: Vector2, t: Vector2, s_mid: float, o_mid: float, y_mid: float,
		hs: float, ho: float, hy: float, color: Color) -> void:
	var n := Vector2(-t.y, t.x)
	var tv := Vector3(t.x, 0, t.y)
	var nv := Vector3(n.x, 0, n.y)
	var p := func(su: float, ou: float, yu: float) -> Vector3:
		var s: float = s_mid + su * hs
		var o: float = o_mid + ou * ho
		return Vector3(a.x + t.x * s + n.x * o, y_mid + yu * hy, a.y + t.y * s + n.y * o)
	var c000: Vector3 = p.call(-1, -1, -1)
	var c100: Vector3 = p.call(1, -1, -1)
	var c110: Vector3 = p.call(1, 1, -1)
	var c010: Vector3 = p.call(-1, 1, -1)
	var c001: Vector3 = p.call(-1, -1, 1)
	var c101: Vector3 = p.call(1, -1, 1)
	var c111: Vector3 = p.call(1, 1, 1)
	var c011: Vector3 = p.call(-1, 1, 1)
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	geo.add_quad("detail", c000, c100, c110, c010, -Vector3.UP, uvs, color)
	geo.add_quad("detail", c001, c101, c111, c011, Vector3.UP, uvs, color)
	geo.add_quad("detail", c000, c010, c011, c001, -tv, uvs, color)
	geo.add_quad("detail", c100, c110, c111, c101, tv, uvs, color)
	geo.add_quad("detail", c000, c100, c101, c001, -nv, uvs, color)
	geo.add_quad("detail", c010, c110, c111, c011, nv, uvs, color)


# ---------------------------------------------------------------- dış lavabolar

func _build_washbasins() -> void:
	var geo := PansiyonGeometry.new()
	var spots := [Vector3(-57.0, 0.0, 59.5), Vector3(-35.0, 0.0, 59.5)]
	for sp in spots:
		var bx: float = sp.x
		var bz: float = sp.z
		var gy: float = terrain.height_at(bx, bz)
		var z0 := bz - 0.33
		var z1 := bz + 0.33
		var top := gy + 0.84
		# Taş/tile gövde, sırt paneli, 4 çanak + musluk.
		geo.add_box("stone", bx - 1.95, bx + 1.95, gy - 0.1, top - 0.06, z0, z1, Color(0.72, 0.70, 0.66))
		geo.add_box("tile", bx - 1.95, bx + 1.95, top - 0.06, gy + 1.48, z0 - 0.14, z0, Color(0.86, 0.82, 0.74))
		geo.add_collider(bx - 1.95, bx + 1.95, gy - 0.1, gy + 1.48, z0 - 0.14, z1)
		for i in range(4):
			var x0 := bx - 1.86 + i * 0.93
			var x1 := x0 + 0.86
			var cx := (x0 + x1) * 0.5
			# Çanak içi (koyu) + 4 kenar fayansı.
			geo.add_box("basin", x0 + 0.08, x1 - 0.08, top - 0.02, top + 0.015, z0 + 0.09, z1 - 0.09, Color(0.16, 0.18, 0.20))
			geo.add_box("tile", x0, x1, top - 0.02, top + 0.08, z0 + 0.01, z0 + 0.09, Color(0.90, 0.86, 0.78))
			geo.add_box("tile", x0, x1, top - 0.02, top + 0.08, z1 - 0.09, z1 - 0.01, Color(0.90, 0.86, 0.78))
			geo.add_box("tile", x0, x0 + 0.08, top - 0.02, top + 0.08, z0 + 0.09, z1 - 0.09, Color(0.90, 0.86, 0.78))
			geo.add_box("tile", x1 - 0.08, x1, top - 0.02, top + 0.08, z0 + 0.09, z1 - 0.09, Color(0.90, 0.86, 0.78))
			# Musluk: dikey boru + yatay ağız + vana.
			geo.add_box("metal", cx - 0.022, cx + 0.022, top, top + 0.42, z0 + 0.02, z0 + 0.07, Color(0.68, 0.70, 0.72))
			geo.add_box("metal", cx - 0.022, cx + 0.022, top + 0.38, top + 0.42, z0 + 0.02, z0 + 0.28, Color(0.68, 0.70, 0.72))
			geo.add_box("metal", cx - 0.06, cx + 0.06, top + 0.20, top + 0.25, z0 - 0.02, z0 + 0.07, Color(0.56, 0.58, 0.60))
			stats["washbasins"] += 1
		stats["washbasin_banks"] += 1
	# Kanalizasyon borusu (iki bank arasında toprak altından kabaca görünen kısım).
	geo.add_box("metal", -57.0, -35.0, -1.25, -1.10, 59.42, 59.58, Color(0.35, 0.36, 0.38))
	var mat_stone := StandardMaterial3D.new()
	mat_stone.albedo_color = Color.WHITE
	mat_stone.vertex_color_use_as_albedo = true
	mat_stone.roughness = 0.9
	mat_stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_tile := StandardMaterial3D.new()
	mat_tile.albedo_color = Color.WHITE
	mat_tile.vertex_color_use_as_albedo = true
	mat_tile.albedo_texture = load("res://assets/textures/pansiyon/tile_beige.png") as Texture2D
	mat_tile.normal_enabled = true
	mat_tile.normal_texture = load("res://assets/textures/pansiyon/tile_beige_n.png") as Texture2D
	mat_tile.roughness_texture = load("res://assets/textures/pansiyon/tile_beige_r.png") as Texture2D
	mat_tile.roughness = 1.0
	mat_tile.uv1_scale = Vector3(1.2, 1.2, 1.0)
	mat_tile.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_flat := StandardMaterial3D.new()
	mat_flat.vertex_color_use_as_albedo = true
	mat_flat.roughness = 0.45
	mat_flat.metallic = 0.35
	mat_flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats := {"stone": mat_stone, "tile": mat_tile, "basin": mat_flat, "metal": mat_flat, "flat": mat_flat}
	geo.commit(self, mats, "Washbasins")
	geo.commit_colliders(self, "WashbasinsBody")


# ---------------------------------------------------------------- ağaçlı bahçe

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270102
	var trees: Array = []
	# Giriş önünde elden seçilmiş 6 süs çamı (yol ve bina dışında).
	for p in [Vector2(-62, 36), Vector2(-61, 64), Vector2(-28, 68), Vector2(-64, 80),
			Vector2(-31, 90), Vector2(-59, 86)]:
		if not _tree_blocked(p.x, p.y, 2.2, true):
			trees.append({"pos": p, "h": rng.randf_range(8.0, 11.0)})
			stats["garden_trees"] += 1
	# Yerleşke çevresinde geniş bahçe: 210 çam.
	var attempts := 0
	while trees.size() < TREE_TARGET + 6 and attempts < 5000:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rad := rng.randf_range(66.0, 250.0)
		var p := Vector2(cos(ang) * rad, sin(ang) * rad)
		if _tree_blocked(p.x, p.y, 3.0, false):
			continue
		# Aynı yere çok yakın ağaç koyma.
		var ok := true
		for t in trees:
			if (t["pos"] as Vector2).distance_to(p) < 3.6:
				ok = false
				break
		if not ok:
			continue
		trees.append({"pos": p, "h": rng.randf_range(5.5, 11.5)})
	stats["trees"] = trees.size()

	# MultiMesh: gövde, çam gövdesi (koyu yeşil), kar örtüsü (3 çizim çağrısı).
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.10
	trunk_mesh.bottom_radius = 0.17
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 5
	trunk_mesh.rings = 1
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.0
	cone_mesh.bottom_radius = 1.0
	cone_mesh.height = 1.0
	cone_mesh.radial_segments = 7
	cone_mesh.rings = 1
	var mat_trunk := StandardMaterial3D.new()
	mat_trunk.albedo_color = Color(0.26, 0.19, 0.14)
	mat_trunk.roughness = 0.95
	var mat_pine := StandardMaterial3D.new()
	mat_pine.albedo_color = Color(0.13, 0.23, 0.17)
	mat_pine.roughness = 0.92
	var mat_snow := StandardMaterial3D.new()
	mat_snow.albedo_color = Color.WHITE
	mat_snow.albedo_texture = load("res://assets/textures/pansiyon/snow.png") as Texture2D
	mat_snow.roughness_texture = load("res://assets/textures/pansiyon/snow_r.png") as Texture2D
	mat_snow.roughness = 1.0
	mat_snow.uv1_scale = Vector3(1.5, 1.5, 1.0)
	mat_snow.cull_mode = BaseMaterial3D.CULL_DISABLED

	var n := trees.size()
	var mm_trunk := MultiMesh.new()
	mm_trunk.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunk.mesh = trunk_mesh
	mm_trunk.instance_count = n
	var mm_pine := MultiMesh.new()
	mm_pine.transform_format = MultiMesh.TRANSFORM_3D
	mm_pine.mesh = cone_mesh
	mm_pine.instance_count = n
	var mm_snow := MultiMesh.new()
	mm_snow.transform_format = MultiMesh.TRANSFORM_3D
	mm_snow.mesh = cone_mesh
	mm_snow.instance_count = n
	var body := StaticBody3D.new()
	body.name = "TreesBody"
	add_child(body)
	var near_cols := 0
	for i in range(n):
		var t: Dictionary = trees[i]
		var p: Vector2 = t["pos"]
		var h: float = t["h"]
		var y: float = terrain.height_at(p.x, p.y)
		var trunk_h := h * 0.34
		mm_trunk.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(1.0, trunk_h, 1.0)),
			Vector3(p.x, y + trunk_h * 0.5 - 0.05, p.y)))
		var r := h * 0.30
		var lower_h := h * 0.62
		mm_pine.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(r, lower_h, r)),
			Vector3(p.x, y + h * 0.22 + lower_h * 0.5, p.y)))
		var cap_r := r * 0.64
		var cap_h := h * 0.44
		mm_snow.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(cap_r, cap_h, cap_r)),
			Vector3(p.x, y + h * 0.54 + cap_h * 0.5, p.y)))
		# Yürüyüş alanına yakın ağaçlara gövde çarpışması.
		if Vector2(p.x + 45.9, p.y - 43.0).length() < 62.0:
			var shape := CylinderShape3D.new()
			shape.radius = 0.32
			shape.height = 1.8
			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = Vector3(p.x, y + 0.9, p.y)
			body.add_child(col)
			near_cols += 1
	var mi_trunk := _mm_node("TreeTrunks", mm_trunk, mat_trunk)
	mi_trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mi_pine := _mm_node("TreePines", mm_pine, mat_pine)
	mi_pine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mi_snow := _mm_node("TreeSnow", mm_snow, mat_snow)
	mi_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape_counts["trees"] = near_cols


func _mm_node(nm: String, mm: MultiMesh, mat: Material) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mmi


## Ağaç yeri yasak mı: bina izleri (+pay), yollar, Pansiyon çevresi, giriş yolu.
func _tree_blocked(x: float, z: float, margin: float, inside_yard_ok: bool) -> bool:
	var p := Vector2(x, z)
	# Pansiyon ve çevresi (ek blok, basamaklar, lavabolar, ön alan).
	if Rect2(-62.0, -48.0, 32.0, 108.0).has_point(p):
		return true
	# Giriş yolu ve kaldırım koridoru (tüm çoklu çizgi).
	for i in range(1, _path_pts.size()):
		var q0 := Geometry2D.get_closest_point_to_segment(p, _path_pts[i - 1], _path_pts[i])
		if q0.distance_to(p) < 5.2:
			return true
	# Binalar: içinde veya kenara margin'den yakın.
	for poly in _building_polys:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		for i in range(poly.size()):
			var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
			if q.distance_to(p) < margin + 1.6:
				return true
	# Yollar: şerit + pay.
	for s in _road_segs:
		var q2 := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		if q2.distance_to(p) < float(s[2]) * 0.5 + 2.6:
			return true
	return false
