class_name PansiyonMaterials
extends RefCounted

## Pansiyon materyalleri: az sayıda ortak StandartMaterial3D.
## Karo/halı/gökyüzü dokuları kodla küçük bir resim olarak üretilir.


static func build() -> Dictionary:
	var d := {}
	d["white"] = _plain(Color(0.90, 0.89, 0.86))
	d["orange"] = _plain(Color(0.88, 0.50, 0.24))
	d["cream"] = _plain(Color(0.90, 0.86, 0.72))
	d["beige"] = _plain(Color(0.82, 0.78, 0.68))
	d["ext"] = _plain(Color(0.83, 0.79, 0.71))
	d["concrete"] = _plain(Color(0.55, 0.55, 0.54))
	d["roof"] = _plain(Color(0.32, 0.34, 0.38))

	d["tile_red"] = _tiled(Color(0.56, 0.20, 0.15), Color(0.70, 0.63, 0.56), 0.4)
	d["tile_beige"] = _tiled(Color(0.78, 0.70, 0.55), Color(0.87, 0.82, 0.72), 0.4)
	d["tile_gray"] = _tiled(Color(0.60, 0.60, 0.58), Color(0.44, 0.44, 0.44), 0.4)
	d["tile_white"] = _tiled(Color(0.86, 0.88, 0.85), Color(0.68, 0.70, 0.68), 0.2)
	d["checker"] = _checker(Color(0.36, 0.26, 0.16), Color(0.74, 0.66, 0.52), 0.6)
	d["carpet"] = _carpet(Color(0.12, 0.32, 0.20), Color(0.32, 0.56, 0.36), 0.5)
	d["sky"] = _sky()

	# Renkli düz parçalar (kapılar, korkuluk, mobilya, tabela çerçevesi...)
	var flat := StandardMaterial3D.new()
	flat.vertex_color_use_as_albedo = true
	flat.roughness = 0.9
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["flat"] = flat

	# Tavan aydınlatma panelleri (gerçek ışık yok, parlak yüzey).
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(1.0, 0.97, 0.86)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["light"] = light

	# Cam (pencere içi yarı saydam).
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.72, 0.84, 0.96, 0.30)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["glass"] = glass

	# Ayna / parlak yüzey.
	var mirror := StandardMaterial3D.new()
	mirror.albedo_color = Color(0.68, 0.76, 0.82)
	mirror.roughness = 0.15
	mirror.metallic = 0.4
	mirror.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["mirror"] = mirror
	return d


static func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _tiled(base: Color, grout: Color, tile_m: float) -> StandardMaterial3D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 32:
			var g := x == 0 or y == 0
			var c := grout if g else base.lightened(0.04 * (((x * 7 + y * 13) % 5) - 2) * 0.25)
			img.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(1.0 / tile_m, 1.0 / tile_m, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func _checker(a: Color, b: Color, tile_m: float) -> StandardMaterial3D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 32:
			var cell := ((x / 16) + (y / 16)) % 2
			var c := a if cell == 0 else b
			if x % 16 == 0 or y % 16 == 0:
				c = c.darkened(0.25)
			img.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(1.0 / tile_m, 1.0 / tile_m, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func _carpet(a: Color, b: Color, tile_m: float) -> StandardMaterial3D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 32:
			var r := (x * 374761393 + y * 668265263) & 0x7fffffff
			var c := a
			if (x + y) % 8 < 2 and (x - y + 32) % 8 < 2:
				c = b
			elif r % 11 == 0:
				c = a.lightened(0.12)
			img.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.98
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(1.0 / tile_m, 1.0 / tile_m, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


## Giriş koridorunun gökyüzü boyalı tavanı (fotoğraftaki mavi/bulutlu tavan).
static func _sky() -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var clouds := [Vector2(14, 12), Vector2(24, 14), Vector2(44, 40), Vector2(52, 42), Vector2(30, 58), Vector2(8, 50)]
	for y in 64:
		for x in 64:
			var t := float(y) / 63.0
			var c := Color(0.16, 0.38, 0.82).lerp(Color(0.42, 0.66, 0.95), t)
			for cc in clouds:
				var dx := absf(x - cc.x)
				dx = minf(dx, 64.0 - dx)
				var dy := absf(y - cc.y)
				dy = minf(dy, 64.0 - dy)
				var dist := sqrt(dx * dx + dy * dy)
				var w := clampf(1.0 - dist / 9.0, 0.0, 1.0)
				c = c.lerp(Color(0.97, 0.98, 1.0), w)
			img.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(1.0 / 9.0, 1.0 / 9.0, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m
