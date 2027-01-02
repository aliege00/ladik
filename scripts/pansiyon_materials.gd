class_name PansiyonMaterials
extends RefCounted

## Pansiyon materyalleri: az sayıda ortak StandartMaterial3D.
## Dokular kodla üretilmiş 512x512 (veya 256x256) PNG'lerden gelir; Godot içe
## aktarımında mipmap ve mobil VRAM sıkıştırması (ETC2/ASTC) açıktır.
## UV'ler metre cinsindendir; uv1_scale = 1 / dokunun kapladığı fiziksel boyut.

const TEX_DIR := "res://assets/textures/pansiyon/"


static func build() -> Dictionary:
	var d := {}

	# Boyalı sıva duvarlar (plaster dokusu renkle çarpılır).
	d["white"] = _textured("plaster", Color(1.0, 0.99, 0.95), 2.0, 0.92)
	d["orange"] = _textured("plaster", Color(0.96, 0.56, 0.28), 2.0, 0.92)
	d["cream"] = _textured("plaster", Color(1.0, 0.95, 0.82), 2.0, 0.92)
	d["beige"] = _textured("plaster", Color(0.91, 0.87, 0.76), 2.0, 0.92)
	d["ext"] = _textured("plaster", Color(0.88, 0.84, 0.75), 2.2, 0.95)
	d["concrete"] = _plain(Color(0.55, 0.55, 0.54))
	d["roof"] = _plain(Color(0.32, 0.34, 0.38))

	# Dış cephe tuğlası ve kar (albedo + normal + roughness).
	d["brick"] = _textured("brick", Color.WHITE, 1.4, 0.88)
	d["snow"] = _textured("snow", Color.WHITE, 3.0, 0.86)

	# Karolar (kırmızı, gri, bej, beyaz duvar fayansı).
	d["tile_red"] = _textured("tile_red", Color.WHITE, 1.6, 0.62)
	d["tile_beige"] = _textured("tile_beige", Color.WHITE, 1.6, 0.42)
	d["tile_gray"] = _textured("tile_gray", Color.WHITE, 1.6, 0.40)
	d["tile_white"] = _textured("tile_white", Color.WHITE, 1.2, 0.30)

	# Giriş duvarı damalı kaplama, yeşil halı, merdiven mermeri.
	d["checker"] = _textured("checker", Color.WHITE, 1.0, 0.78)
	d["carpet"] = _textured("carpet", Color.WHITE, 1.6, 0.98)
	d["marble"] = _textured("marble", Color.WHITE, 1.2, 0.28)

	# Ahşap (dolap, kapı, masa, kitaplık): köşe rengiyle tonlanır.
	d["wood"] = _textured("wood", Color.WHITE, 1.0, 0.70, 0.0, true)

	# Yatak kumaşı: dokuma dokusu köşe rengiyle tonlanır.
	d["fabric"] = _textured("fabric", Color.WHITE, 0.5, 0.98, 0.0, true)

	# Gökyüzü boyalı tavan (giriş).
	d["sky"] = _textured("sky", Color.WHITE, 6.0, 0.9)
	var sky: StandardMaterial3D = d["sky"]
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Renkli düz parçalar (kollar, tabela çerçevesi, metal, plastik...)
	var flat := StandardMaterial3D.new()
	flat.vertex_color_use_as_albedo = true
	flat.roughness = 0.85
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["flat"] = flat

	# Tavan aydınlatma panelleri (gerçek ışık yok, parlak yüzey).
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.vertex_color_use_as_albedo = true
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

	# Pencere kanadı: tek geçişte çerçeve (opak) + cam (yarı saydam).
	var sash := StandardMaterial3D.new()
	sash.vertex_color_use_as_albedo = true
	sash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sash.roughness = 0.25
	sash.metallic = 0.0
	sash.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["sash"] = sash

	# Ayna / parlak yüzey.
	var mirror := StandardMaterial3D.new()
	mirror.albedo_color = Color(0.68, 0.76, 0.82)
	mirror.roughness = 0.15
	mirror.metallic = 0.4
	mirror.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["mirror"] = mirror
	return d


static func _texture(name: String) -> Texture2D:
	var tex := load(TEX_DIR + name + ".png") as Texture2D
	if tex == null:
		push_warning("Pansiyon dokusu bulunamadı: " + name)
	return tex


static func _textured(name: String, tint: Color, uv_m: float, rough: float,
		metallic: float = 0.0, vertex_color: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = _texture(name)
	m.metallic = metallic
	m.vertex_color_use_as_albedo = vertex_color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# UV'ler metre; doku uv_m metrede bir tekrar eder.
	m.uv1_scale = Vector3(1.0 / uv_m, 1.0 / uv_m, 1.0)
	var ntex := _texture_optional(name + "_n")
	if ntex != null:
		m.normal_enabled = true
		m.normal_texture = ntex
		m.normal_scale = 1.0
	var rtex := _texture_optional(name + "_r")
	if rtex != null:
		m.roughness_texture = rtex
		m.roughness = 1.0
	else:
		m.roughness = rough
	return m


static func _texture_optional(name: String) -> Texture2D:
	var path := TEX_DIR + name + ".png"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
