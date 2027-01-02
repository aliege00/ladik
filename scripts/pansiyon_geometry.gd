class_name PansiyonGeometry
extends RefCounted

## Pansiyon için basit geometri toplayıcı: parçaları malzeme anahtarına göre
## SurfaceTool'larda biriktirir, çarpışma kutularını listeler.
## UV'ler metre cinsindendir; materyalin uv1_scale değeri karo boyutunu belirler.

var _tools := {}
var _order: Array = []
var _counts := {}
var colliders: Array = []      # [{pos, size, rot}]


func _tool(key: String) -> SurfaceTool:
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
		_order.append(key)
		_counts[key] = 0
	return _tools[key]


func is_empty() -> bool:
	return _order.is_empty()


func add_quad(key: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
		normal: Vector3, uvs: Array, color: Color = Color.WHITE) -> void:
	var st := _tool(key)
	_counts[key] += 2
	var n := normal.normalized()
	var flip := (p1 - p0).cross(p2 - p0).dot(n) < 0.0
	var pts := [p0, p1, p2, p3]
	var idx: Array = [0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]
	for i in idx:
		st.set_normal(n)
		st.set_color(color)
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])


## Üçgen yüzey (çatı, alınlık). UV verilmezse dünya x/z kullanılır.
func add_tri(key: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3,
		color: Color = Color.WHITE, uvs: Array = []) -> void:
	var st := _tool(key)
	_counts[key] += 1
	var n := normal.normalized()
	var flip := (b - a).cross(c - a).dot(n) < 0.0
	var pts := [a, b, c]
	var idx: Array = [0, 2, 1] if flip else [0, 1, 2]
	for i in idx:
		st.set_normal(n)
		st.set_color(color)
		if uvs.size() == 3:
			st.set_uv(uvs[i])
		else:
			st.set_uv(Vector2(pts[i].x, pts[i].z))
		st.add_vertex(pts[i])


## Eksen hizalı kutu; altı yüzü de üretir.
func add_box(key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float,
		color: Color = Color.WHITE) -> void:
	if x1 <= x0 or y1 <= y0 or z1 <= z0:
		return
	# -x, +x (u = z, v = y)
	add_quad(key, Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1),
		Vector3(-1, 0, 0), [Vector2(z1, y0), Vector2(z0, y0), Vector2(z0, y1), Vector2(z1, y1)], color)
	add_quad(key, Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0),
		Vector3(1, 0, 0), [Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)], color)
	# -y, +y (u = x, v = z)
	add_quad(key, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0),
		Vector3(0, -1, 0), [Vector2(x0, z0), Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0)], color)
	add_quad(key, Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1),
		Vector3(0, 1, 0), [Vector2(x0, z1), Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1)], color)
	# -z, +z (u = x, v = y)
	add_quad(key, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0),
		Vector3(0, 0, -1), [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], color)
	add_quad(key, Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1),
		Vector3(0, 0, 1), [Vector2(x1, y0), Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1)], color)


## Yatay zemin/döşeme dörtgeni (y sabit, yukarı bakan).
func add_floor(key: String, x0: float, x1: float, z0: float, z1: float, y: float,
		color: Color = Color.WHITE) -> void:
	if x1 <= x0 or z1 <= z0:
		return
	add_quad(key, Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0),
		Vector3(0, 1, 0), [Vector2(x0, z0), Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0)], color)


## Yatay tavan dörtgeni (y sabit, aşağı bakan).
func add_ceiling(key: String, x0: float, x1: float, z0: float, z1: float, y: float,
		color: Color = Color.WHITE) -> void:
	if x1 <= x0 or z1 <= z0:
		return
	add_quad(key, Vector3(x0, y, z1), Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1),
		Vector3(0, -1, 0), [Vector2(x0, z1), Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1)], color)


## Dikey ince dörtgen (duvar yüzüne yapışık boya/tabela/ayna gibi).
func add_panel(key: String, x0: float, x1: float, y0: float, y1: float, z: float,
		face_pos_z: bool, color: Color = Color.WHITE) -> void:
	var n := Vector3(0, 0, 1) if face_pos_z else Vector3(0, 0, -1)
	add_quad(key, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z),
		n, [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], color)


func add_collider(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	if x1 <= x0 or y1 <= y0 or z1 <= z0:
		return
	colliders.append({
		"pos": Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
		"size": Vector3(x1 - x0, y1 - y0, z1 - z0),
		"rot": Vector3.ZERO,
	})


func add_collider_rot(pos: Vector3, size: Vector3, rot: Vector3) -> void:
	colliders.append({"pos": pos, "size": size, "rot": rot})


## Üçgen yüzey çarpışması (merdiven rampaları gibi kesintisiz yüzeyler için).
func add_trimesh_collider(faces: PackedVector3Array) -> void:
	colliders.append({"trimesh": faces})


## Malzeme kümelerinden MeshInstance3D düğümleri üretir ve parent'a ekler.
func commit(parent: Node3D, mats: Dictionary, prefix: String) -> int:
	var made := 0
	for key in _order:
		if _counts.get(key, 0) <= 0:
			continue
		var st: SurfaceTool = _tools[key]
		var mesh := st.commit()
		var mi := MeshInstance3D.new()
		mi.name = prefix + "_" + key
		mi.mesh = mesh
		mi.material_override = mats.get(key, mats["flat"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		made += 1
	return made


## Çarpışma kutularından StaticBody3D üretir ve parent'a ekler.
func commit_colliders(parent: Node3D, body_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	parent.add_child(body)
	for c in colliders:
		spawn_collider(body, c)
	return body


static func spawn_collider(body: StaticBody3D, c: Dictionary) -> void:
	if c.has("trimesh"):
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(c["trimesh"])
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		return
	_spawn_shape(body, c["pos"], c["size"], c["rot"])


static func _spawn_shape(body: StaticBody3D, pos: Vector3, size: Vector3, rot: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	if rot != Vector3.ZERO:
		cs.basis = Basis.from_euler(rot)
	body.add_child(cs)
