extends StaticBody3D

## Arazi: Akpınar Fen Lisesi çevresi; Copernicus DEM yükseklikleri
## (data/akpinar_area.json) zemin ağı + çarpışma (HeightMapShape3D) +
## yükseklik sorgusu (height_at). Yerleşke dışında DEM düz karlı çayıra yumuşar;
## ufukta dağ silüeti halkası (MountainRing) vardır.

const DATA_PATH := "res://data/akpinar_area.json"
const FLAT_START := 320.0   # bu yarıçaptan sonra DEM düz çayıra karışır
const FLAT_END := 420.0     # bu yarıçaptan sonra çayır tamamen düz (y = 0)
const MOUNTAIN_SEGMENTS := 96
const MOUNTAIN_INNER := 500.0
const MOUNTAIN_RIDGE := 550.0
const MOUNTAIN_OUTER := 600.0

var data: Dictionary
var half_size := 0.0
var step := 1.0
var width := 0
var heights := PackedFloat32Array()


func _ready() -> void:
	var text := FileAccess.get_file_as_string(DATA_PATH)
	data = JSON.parse_string(text)
	var terrain: Dictionary = data["terrain"]
	half_size = float(terrain["half"])
	step = float(terrain["step"])
	width = int(terrain["width"])
	heights = PackedFloat32Array(terrain["heights"])
	# Yerleşke (r <= 320 m) gerçek DEM; dışı düz karlı çayıra yumuşak geçer.
	for iz in range(width):
		for ix in range(width):
			var x := -half_size + ix * step
			var z := -half_size + iz * step
			var r := sqrt(x * x + z * z)
			if r > FLAT_START:
				var t := smoothstep(FLAT_START, FLAT_END, r)
				heights[iz * width + ix] = lerpf(heights[iz * width + ix], 0.0, t)
	_build_mesh()
	_build_collision()
	_build_mountains()


func _raw_height_at(x: float, z: float) -> float:
	var fx := clampf((x + half_size) / step, 0.0, float(width - 1))
	var fz := clampf((z + half_size) / step, 0.0, float(width - 1))
	var ix := mini(int(fx), width - 2)
	var iz := mini(int(fz), width - 2)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * width + ix]
	var h10 := heights[iz * width + ix + 1]
	var h01 := heights[(iz + 1) * width + ix]
	var h11 := heights[(iz + 1) * width + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


## (x, z) noktasındaki zemin yüksekliği (m). Izgara dışında kenar değeri döner.
func height_at(x: float, z: float) -> float:
	var fx := clampf((x + half_size) / step, 0.0, float(width - 1))
	var fz := clampf((z + half_size) / step, 0.0, float(width - 1))
	var ix := mini(int(fx), width - 2)
	var iz := mini(int(fz), width - 2)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * width + ix]
	var h10 := heights[iz * width + ix + 1]
	var h01 := heights[(iz + 1) * width + ix]
	var h11 := heights[(iz + 1) * width + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func _grid_point(ix: int, iz: int) -> Vector3:
	return Vector3(
		-half_size + ix * step,
		heights[iz * width + ix],
		-half_size + iz * step
	)


func _build_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(width - 1):
		for ix in range(width - 1):
			var p00 := _grid_point(ix, iz)
			var p10 := _grid_point(ix + 1, iz)
			var p01 := _grid_point(ix, iz + 1)
			var p11 := _grid_point(ix + 1, iz + 1)
			# Yukarı bakan normal için sıra: p00, p01, p10 (+Y).
			for pp in [p00, p01, p10, p10, p01, p11]:
				st.set_uv(Vector2(pp.x, pp.z))
				st.add_vertex(pp)
	st.generate_normals()
	var mesh := st.commit()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = load("res://assets/textures/pansiyon/snow.png") as Texture2D
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/pansiyon/snow_n.png") as Texture2D
	mat.roughness_texture = load("res://assets/textures/pansiyon/snow_r.png") as Texture2D
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(0.12, 0.12, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Ufukta dağ silüeti: düz çayırın arkasında, karla kaplı alçak-orta sırt halkası.
func _ridge_height(angle: float) -> float:
	var h := 66.0 + 30.0 * sin(angle * 3.0 + 0.7) + 18.0 * sin(angle * 7.0 + 1.3) + 10.0 * sin(angle * 13.0 + 2.1)
	return clampf(h, 34.0, 140.0)


func _mountain_point(angle: float, radius: float, y: float) -> Vector3:
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)


func _build_mountains() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := Color(0.24, 0.29, 0.36)
	var mid := Color(0.44, 0.52, 0.62)
	var snow := Color(0.88, 0.92, 0.97)
	for i in range(MOUNTAIN_SEGMENTS):
		var a0 := TAU * float(i) / float(MOUNTAIN_SEGMENTS)
		var a1 := TAU * float(i + 1) / float(MOUNTAIN_SEGMENTS)
		var h0 := _ridge_height(a0)
		var h1 := _ridge_height(a1)
		var in0 := _mountain_point(a0, MOUNTAIN_INNER, 0.0)
		var in1 := _mountain_point(a1, MOUNTAIN_INNER, 0.0)
		var r0 := _mountain_point(a0, MOUNTAIN_RIDGE, h0)
		var r1 := _mountain_point(a1, MOUNTAIN_RIDGE, h1)
		var out0 := _mountain_point(a0, MOUNTAIN_OUTER, 0.0)
		var out1 := _mountain_point(a1, MOUNTAIN_OUTER, 0.0)
		# Ön yüz (iç slop): alçak koyu -> sırt karlı.
		for pp in [[in0, low], [in1, low], [r1, snow], [in0, low], [r1, snow], [r0, snow]]:
			st.set_color(pp[1]); st.set_uv(Vector2(pp[0].x * 0.01, pp[0].y * 0.01)); st.add_vertex(pp[0])
		# Arka yüz: sırt karlı -> dış etek koyu.
		for pp in [[r0, snow], [r1, snow], [out1, mid], [r0, snow], [out1, mid], [out0, mid]]:
			st.set_color(pp[1]); st.set_uv(Vector2(pp[0].x * 0.01, pp[0].y * 0.01)); st.add_vertex(pp[0])
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mi := MeshInstance3D.new()
	mi.name = "MountainRing"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_collision() -> void:
	var shape := HeightMapShape3D.new()
	shape.map_width = width
	shape.map_depth = width
	# HeightMapShape3D ızgarası 1 birim aralıklıdır. Düğümü step kadar
	# ölçekliyoruz; bu yüzden yükseklikler de step'e bölünür (GodotPhysics3D
	# heightmap'te yalnız eşit ölçek destekler).
	var map_data := PackedFloat32Array()
	map_data.resize(width * width)
	for i in range(width * width):
		map_data[i] = heights[i] / step
	shape.map_data = map_data

	var col := CollisionShape3D.new()
	col.name = "TerrainShape"
	col.shape = shape
	col.scale = Vector3(step, step, step)
	add_child(col)
