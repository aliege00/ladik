extends StaticBody3D

## Arazi: Copernicus DEM yüksekliklerinden (data/ladik_area.json) zemin ağı,
## çarpışma (HeightMapShape3D) ve yükseklik sorgusu (height_at).
## Merkez (0,0) = seçilen Ladik merkezi; y = DEM yüksekliği - merkez yüksekliği.

const DATA_PATH := "res://data/ladik_area.json"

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
	_build_mesh()
	_build_collision()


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
