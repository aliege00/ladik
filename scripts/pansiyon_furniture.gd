class_name PansiyonFurniture
extends RefCounted

## Tekrarlayan mobilyaların basit kutu meshleri. Hepsi tek ortak "flat"
## (vertex renkli) materyalle çizilir; MultiMesh ile kat/bölüm bazında çoğaltılır.
## Mesh birimi: x derinlik, y yükseklik, z genişlik; taban y = 0.

const C_FRAME := Color(0.34, 0.22, 0.13)      # koyu ahşap
const C_WOOD := Color(0.56, 0.36, 0.18)       # ahşap
const C_LIGHT := Color(0.76, 0.66, 0.46)      # açık ahşap / krem
const C_METAL := Color(0.82, 0.84, 0.86)      # beyaz/gri metal
const C_MATTRESS := Color(0.88, 0.86, 0.80)   # yatak
const C_PILLOW := Color(0.95, 0.95, 0.93)
const C_BLANKET := Color(0.32, 0.42, 0.56)    # battaniye
const C_BORDO := Color(0.42, 0.10, 0.14)      # bordo
const C_STEEL := Color(0.66, 0.69, 0.72)      # paslanmaz çelik
const C_WHITE := Color(0.93, 0.93, 0.91)


static func build_meshes() -> Dictionary:
	var d := {}
	d["bed"] = _bed()
	d["cabinet"] = _cabinet()
	d["cubicle"] = _cubicle()
	d["desk"] = _desk()
	d["chair"] = _chair()
	d["dining_table"] = _table(Vector3(0.8, 0.75, 2.0), true)
	d["long_table"] = _table(Vector3(0.9, 0.8, 3.0), true)
	d["bread_rack"] = _bread_rack()
	d["bookshelf"] = _bookshelf()
	d["radiator"] = _radiator()
	d["ceil_lamp"] = _ceil_lamp()
	d["counter_basin"] = _basin()
	return d


static func _commit(parts: Array) -> ArrayMesh:
	var g := PansiyonGeometry.new()
	for p in parts:
		# p = [x0,x1,y0,y1,z0,z1,Color]
		g.add_box("flat", p[0], p[1], p[2], p[3], p[4], p[5], p[6])
	return g._tool("flat").commit()


static func _bed() -> ArrayMesh:
	return _commit([
		[-1.0, 1.0, 0.12, 0.30, -0.45, 0.45, C_FRAME],
		[-0.96, 0.96, 0.30, 0.45, -0.42, 0.42, C_MATTRESS],
		[-0.96, 0.15, 0.45, 0.52, -0.42, 0.42, C_BLANKET],
		[-0.92, -0.55, 0.45, 0.55, -0.30, 0.30, C_PILLOW],
		[-1.0, -0.93, 0.12, 0.85, -0.45, 0.45, C_FRAME],
		[0.93, 1.0, 0.12, 0.55, -0.45, 0.45, C_FRAME],
		[-0.9, -0.82, 0.0, 0.12, -0.4, -0.32, C_FRAME],
		[0.82, 0.9, 0.0, 0.12, -0.4, -0.32, C_FRAME],
		[-0.9, -0.82, 0.0, 0.12, 0.32, 0.4, C_FRAME],
		[0.82, 0.9, 0.0, 0.12, 0.32, 0.4, C_FRAME],
	])


static func _cabinet() -> ArrayMesh:
	# x derinlik 0.5, y 1.8, z genişlik 0.45; kapılar +x yönüne bakar.
	return _commit([
		[0.0, 0.5, 0.0, 1.8, 0.0, 0.45, C_WOOD],
		[0.5, 0.52, 0.12, 0.85, 0.03, 0.42, C_FRAME],
		[0.5, 0.52, 0.95, 1.68, 0.03, 0.42, C_FRAME],
		[0.0, 0.5, 1.8, 1.84, 0.0, 0.45, C_FRAME],
	])


static func _cubicle() -> ArrayMesh:
	# Soyunma kabini: 1.1 x 2.0 x 1.1, doğuya (x+) bakan perde açıklığı.
	return _commit([
		[-0.55, -0.50, 0.0, 2.0, -0.55, 0.55, C_LIGHT],
		[-0.55, 0.55, 0.0, 2.0, -0.55, -0.50, C_LIGHT],
		[-0.55, 0.55, 0.0, 2.0, 0.50, 0.55, C_LIGHT],
		[-0.55, 0.55, 1.95, 2.0, -0.55, 0.55, C_LIGHT],
		[0.42, 0.55, 0.0, 1.95, -0.55, 0.55, Color(0.30, 0.42, 0.52)],
	])


static func _desk() -> ArrayMesh:
	# Çalışma sırası: 0.55 derinlik (x), 0.75 yükseklik, 0.85 genişlik (z).
	return _commit([
		[-0.275, 0.275, 0.70, 0.75, -0.425, 0.425, C_LIGHT],
		[-0.25, -0.21, 0.0, 0.70, -0.40, -0.36, C_METAL],
		[-0.25, -0.21, 0.0, 0.70, 0.36, 0.40, C_METAL],
		[0.21, 0.25, 0.0, 0.70, -0.40, -0.36, C_METAL],
		[0.21, 0.25, 0.0, 0.70, 0.36, 0.40, C_METAL],
	])


static func _chair() -> ArrayMesh:
	# Sandalye: x'ten oturma yüzü; öne +x bakar.
	return _commit([
		[-0.20, 0.20, 0.40, 0.45, -0.20, 0.20, C_WOOD],
		[-0.20, -0.16, 0.45, 0.85, -0.20, 0.20, C_WOOD],
		[-0.17, -0.13, 0.0, 0.40, -0.18, -0.14, C_FRAME],
		[0.13, 0.17, 0.0, 0.40, -0.18, -0.14, C_FRAME],
		[-0.17, -0.13, 0.0, 0.40, 0.14, 0.18, C_FRAME],
		[0.13, 0.17, 0.0, 0.40, 0.14, 0.18, C_FRAME],
	])


static func _table(size: Vector3, _with_legs: bool) -> ArrayMesh:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var top_y := size.y
	var parts := [
		[-hx, hx, top_y - 0.06, top_y, -hz, hz, C_LIGHT],
		[-hx + 0.06, -hx + 0.12, 0.0, top_y - 0.06, -hz + 0.08, -hz + 0.14, C_METAL],
		[-hx + 0.06, -hx + 0.12, 0.0, top_y - 0.06, hz - 0.14, hz - 0.08, C_METAL],
		[hx - 0.12, hx - 0.06, 0.0, top_y - 0.06, -hz + 0.08, -hz + 0.14, C_METAL],
		[hx - 0.12, hx - 0.06, 0.0, top_y - 0.06, hz - 0.14, hz - 0.08, C_METAL],
		[-hx + 0.12, hx - 0.12, 0.25, top_y - 0.06, -hz + 0.02, -hz + 0.08, C_METAL],
		[-hx + 0.12, hx - 0.12, 0.25, top_y - 0.06, hz - 0.08, hz - 0.02, C_METAL],
	]
	return _commit(parts)


static func _bread_rack() -> ArrayMesh:
	# Ekmek ambarı: ahşap raf (0.5 derinlik, 1.8 yükseklik, 2.4 genişlik).
	var parts := [
		[-0.25, 0.25, 0.0, 1.8, -1.2, -1.15, C_WOOD],
		[-0.25, 0.25, 0.0, 1.8, 1.15, 1.2, C_WOOD],
		[-0.25, -0.20, 0.0, 1.8, -1.15, 1.15, C_WOOD],
		[0.20, 0.25, 0.0, 1.8, -1.15, 1.15, C_WOOD],
		[-0.24, 0.24, 0.0, 0.05, -1.15, 1.15, C_FRAME],
	]
	for i in 6:
		var y := 0.25 + i * 0.27
		parts.append([-0.24, 0.24, y, y + 0.03, -1.15, 1.15, C_LIGHT])
	return _commit(parts)


static func _bookshelf() -> ArrayMesh:
	# Ahşap kitaplık: 0.3 derinlik, 2.0 yükseklik, 0.95 genişlik; ön +x.
	var parts := [
		[-0.15, 0.15, 0.0, 2.0, -0.475, -0.44, C_WOOD],
		[-0.15, 0.15, 0.0, 2.0, 0.44, 0.475, C_WOOD],
		[-0.15, -0.12, 0.0, 2.0, -0.44, 0.44, C_WOOD],
		[-0.15, 0.15, 0.0, 0.05, -0.44, 0.44, C_WOOD],
		[-0.15, 0.15, 1.95, 2.0, -0.44, 0.44, C_WOOD],
	]
	for i in 5:
		var y := 0.05 + i * 0.38
		parts.append([-0.14, 0.14, y, y + 0.03, -0.44, 0.44, C_LIGHT])
		# birkaç kitap
		parts.append([-0.10, 0.09, y + 0.03, y + 0.28, -0.36, -0.05, Color(0.55, 0.22, 0.18)])
		parts.append([-0.10, 0.09, y + 0.03, y + 0.24, 0.02, 0.36, Color(0.20, 0.34, 0.52)])
	return _commit(parts)


static func _radiator() -> ArrayMesh:
	# Kalorifer peteği: 0.14 derinlik, 0.6 yükseklik, 1.5 genişlik; duvara yapışık.
	var parts := [
		[-0.07, 0.07, 0.0, 0.60, -0.75, 0.75, C_METAL],
	]
	for i in 10:
		var z := -0.72 + i * 0.155
		parts.append([0.07, 0.11, 0.06, 0.54, z, z + 0.07, C_WHITE])
	return _commit(parts)


static func _ceil_lamp() -> ArrayMesh:
	# Tavan lambası (parlak kutu; gerçek ışık değil, görsel armatür).
	return _commit([
		[-0.30, 0.30, -0.05, 0.0, -0.15, 0.15, Color(1.0, 0.97, 0.86)],
	])


static func _basin() -> ArrayMesh:
	# Lavabo: 0.5 derinlik, 0.95 yükseklik, 0.5 genişlik.
	return _commit([
		[-0.25, 0.25, 0.0, 0.82, -0.25, 0.25, C_WHITE],
		[-0.21, 0.21, 0.82, 0.95, -0.21, 0.21, C_METAL],
	])


## Bir sepet (transform listesi) için MultiMeshInstance3D üretir.
static func make_multimesh(mesh: ArrayMesh, material: Material, transforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi
