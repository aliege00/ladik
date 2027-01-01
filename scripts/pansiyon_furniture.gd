class_name PansiyonFurniture
extends RefCounted

## Tekrarlayan mobilyaların basit kutu meshleri. Hepsi vertex renkli ortak bir
## materyalle (ahşap, kumaş, düz veya ışık) MultiMesh ile kat/bölüm bazında
## çoğaltılır. Mesh birimi: x derinlik, y yükseklik, z genişlik; taban y = 0.
## "Ön" yüz +x yönüne bakar.

const C_FRAME := Color(0.30, 0.19, 0.11)      # koyu ahşap
const C_WOOD := Color(0.56, 0.36, 0.18)       # ahşap
const C_LIGHT := Color(0.76, 0.66, 0.46)      # açık ahşap / krem
const C_METAL := Color(0.82, 0.84, 0.86)      # beyaz/gri metal
const C_GRAY := Color(0.46, 0.48, 0.50)       # koyu gri metal
const C_MATTRESS := Color(0.88, 0.86, 0.80)   # yatak
const C_SHEET := Color(0.94, 0.92, 0.86)      # çarşaf
const C_PILLOW := Color(0.96, 0.96, 0.94)
const C_BLANKET := Color(0.30, 0.42, 0.58)    # battaniye
const C_BLANKET_TOP := Color(0.40, 0.52, 0.68)
const C_BORDO := Color(0.44, 0.10, 0.14)      # bordo
const C_BORDO_LIGHT := Color(0.54, 0.14, 0.18)
const C_BORDO_DARK := Color(0.30, 0.06, 0.09)
const C_STEEL := Color(0.66, 0.69, 0.72)      # paslanmaz çelik
const C_WHITE := Color(0.93, 0.93, 0.91)
const C_CLOCK_FACE := Color(0.95, 0.93, 0.86)
const C_RED := Color(0.72, 0.10, 0.08)        # yangın tüpü
const C_RED_DARK := Color(0.48, 0.05, 0.04)
const C_BIN := Color(0.22, 0.30, 0.27)
const C_BIN_DARK := Color(0.12, 0.15, 0.14)
const C_TRAY := Color(0.72, 0.70, 0.64)
const C_TRAY_RIM := Color(0.56, 0.57, 0.58)
const C_GLASS_BODY := Color(0.66, 0.80, 0.88)
const C_WATER := Color(0.44, 0.66, 0.82)
const BOOK_COLORS := [
	Color(0.55, 0.20, 0.16), Color(0.20, 0.34, 0.52), Color(0.24, 0.42, 0.28),
	Color(0.66, 0.52, 0.22), Color(0.38, 0.24, 0.46), Color(0.74, 0.66, 0.52),
	Color(0.16, 0.38, 0.40), Color(0.62, 0.30, 0.20),
]


static func build_meshes() -> Dictionary:
	var d := {}
	d["bed"] = _bed()
	d["cabinet"] = _cabinet()
	d["cubicle"] = _cubicle()
	d["desk"] = _desk()
	d["chair"] = _chair()
	d["dining_table"] = _table(Vector3(0.8, 0.75, 2.0))
	d["long_table"] = _table(Vector3(0.9, 0.8, 3.0))
	d["bread_rack"] = _bread_rack()
	d["bookshelf"] = _bookshelf()
	d["radiator"] = _radiator()
	d["ceil_lamp"] = _ceil_lamp()
	d["counter_basin"] = _basin()
	d["corridor_cabinet"] = _corridor_cabinet()
	d["wall_clock"] = _wall_clock()
	d["fire_extinguisher"] = _fire_extinguisher()
	d["trash_bin"] = _trash_bin()
	d["tray"] = _tray()
	d["pitcher"] = _pitcher()
	d["serving_counter"] = _serving_counter()
	return d


static func _commit(parts: Array) -> ArrayMesh:
	var g := PansiyonGeometry.new()
	for p in parts:
		# p = [x0,x1,y0,y1,z0,z1,Color]
		g.add_box("flat", p[0], p[1], p[2], p[3], p[4], p[5], p[6])
	return g._tool("flat").commit()


static func _bed() -> ArrayMesh:
	# Tek kişilik yatak: ahşap kasa, çarşaf, battaniye (kenarlardan sarkar), yastık.
	return _commit([
		# kasa ve ayaklar
		[-1.0, 1.0, 0.18, 0.30, -0.47, -0.41, C_FRAME],
		[-1.0, 1.0, 0.18, 0.30, 0.41, 0.47, C_FRAME],
		[-0.9, -0.82, 0.0, 0.18, -0.44, -0.36, C_FRAME],
		[0.82, 0.9, 0.0, 0.18, -0.44, -0.36, C_FRAME],
		[-0.9, -0.82, 0.0, 0.18, 0.36, 0.44, C_FRAME],
		[0.82, 0.9, 0.0, 0.18, 0.36, 0.44, C_FRAME],
		# başlık ve ayakucu
		[-1.0, -0.92, 0.12, 0.96, -0.47, 0.47, C_FRAME],
		[-1.02, -0.92, 0.90, 1.0, -0.49, 0.49, C_FRAME],
		[0.93, 1.0, 0.12, 0.62, -0.47, 0.47, C_FRAME],
		# yatak ve çarşaf
		[-0.95, 0.95, 0.30, 0.48, -0.42, 0.42, C_MATTRESS],
		[-0.95, 0.95, 0.46, 0.50, -0.43, 0.43, C_SHEET],
		# battaniye: yatak üstü + iki yana sarkma + ayakucu
		[-0.36, 0.86, 0.48, 0.57, -0.44, 0.44, C_BLANKET],
		[-0.36, 0.86, 0.24, 0.55, -0.455, -0.44, C_BLANKET],
		[-0.36, 0.86, 0.24, 0.55, 0.44, 0.455, C_BLANKET],
		[0.86, 0.875, 0.26, 0.56, -0.44, 0.44, C_BLANKET],
		# battaniyenin devrik üst kenarı
		[-0.44, -0.30, 0.49, 0.59, -0.45, 0.45, C_BLANKET_TOP],
		# yastık (alt ve üst kat)
		[-0.90, -0.52, 0.49, 0.57, -0.31, 0.31, C_PILLOW],
		[-0.86, -0.56, 0.57, 0.62, -0.26, 0.26, C_PILLOW],
	])


static func _cabinet() -> ArrayMesh:
	# x derinlik 0.5, y 1.8, z genişlik 0.45; kapılar +x yönüne bakar.
	var parts := [
		[0.0, 0.5, 0.0, 1.8, 0.0, 0.45, C_WOOD],
		[0.0, 0.52, 1.8, 1.84, 0.0, 0.45, C_FRAME],
		[0.0, 0.52, 0.0, 0.08, 0.0, 0.45, C_FRAME],
		[0.5, 0.52, 0.12, 0.86, 0.025, 0.215, C_LIGHT],
		[0.5, 0.52, 0.12, 0.86, 0.235, 0.425, C_LIGHT],
		[0.5, 0.52, 0.96, 1.70, 0.025, 0.215, C_LIGHT],
		[0.5, 0.52, 0.96, 1.70, 0.235, 0.425, C_LIGHT],
		# kollar
		[0.52, 0.56, 0.78, 0.94, 0.175, 0.205, C_STEEL],
		[0.52, 0.56, 0.78, 0.94, 0.245, 0.275, C_STEEL],
		[0.52, 0.56, 1.00, 1.16, 0.175, 0.205, C_STEEL],
		[0.52, 0.56, 1.00, 1.16, 0.245, 0.275, C_STEEL],
	]
	return _commit(parts)


static func _cubicle() -> ArrayMesh:
	# Soyunma kabini: 1.1 x 2.0 x 1.1, doğuya (x+) bakan perde açıklığı.
	return _commit([
		[-0.55, -0.50, 0.0, 2.0, -0.55, 0.55, C_LIGHT],
		[-0.55, 0.55, 0.0, 2.0, -0.55, -0.50, C_LIGHT],
		[-0.55, 0.55, 0.0, 2.0, 0.50, 0.55, C_LIGHT],
		[-0.55, 0.55, 1.95, 2.0, -0.55, 0.55, C_LIGHT],
		[0.42, 0.55, 0.0, 1.95, -0.55, 0.55, Color(0.30, 0.42, 0.52)],
		# içte küçük oturak
		[-0.48, 0.20, 0.40, 0.45, -0.42, 0.42, C_WOOD],
		[-0.46, -0.40, 0.0, 0.40, -0.38, -0.32, C_FRAME],
		[-0.46, -0.40, 0.0, 0.40, 0.32, 0.38, C_FRAME],
		[0.14, 0.20, 0.0, 0.40, -0.38, -0.32, C_FRAME],
		[0.14, 0.20, 0.0, 0.40, 0.32, 0.38, C_FRAME],
	])


static func _desk() -> ArrayMesh:
	# Çalışma sırası: 0.55 derinlik (x), 0.75 yükseklik, 0.85 genişlik (z).
	return _commit([
		[-0.275, 0.275, 0.70, 0.75, -0.425, 0.425, C_LIGHT],
		[-0.25, 0.25, 0.58, 0.70, -0.40, 0.40, C_WOOD],
		[-0.25, -0.21, 0.0, 0.70, -0.40, -0.36, C_METAL],
		[-0.25, -0.21, 0.0, 0.70, 0.36, 0.40, C_METAL],
		[0.21, 0.25, 0.0, 0.70, -0.40, -0.36, C_METAL],
		[0.21, 0.25, 0.0, 0.70, 0.36, 0.40, C_METAL],
		# çekmece kolu
		[0.25, 0.28, 0.61, 0.67, -0.12, 0.12, C_STEEL],
	])


static func _chair() -> ArrayMesh:
	# Sandalye: x'ten oturma yüzü; öne +x bakar.
	return _commit([
		[-0.20, 0.20, 0.40, 0.45, -0.20, 0.20, C_WOOD],
		[-0.20, -0.17, 0.45, 0.88, -0.19, -0.15, C_FRAME],
		[-0.20, -0.17, 0.45, 0.88, 0.15, 0.19, C_FRAME],
		[-0.19, -0.16, 0.66, 0.86, -0.15, 0.15, C_WOOD],
		[-0.19, -0.16, 0.84, 0.90, -0.20, 0.20, C_FRAME],
		[-0.17, -0.13, 0.0, 0.40, -0.18, -0.14, C_FRAME],
		[0.13, 0.17, 0.0, 0.40, -0.18, -0.14, C_FRAME],
		[-0.17, -0.13, 0.0, 0.40, 0.14, 0.18, C_FRAME],
		[0.13, 0.17, 0.0, 0.40, 0.14, 0.18, C_FRAME],
	])


static func _table(size: Vector3) -> ArrayMesh:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var top_y := size.y
	var parts := [
		[-hx, hx, top_y - 0.06, top_y, -hz, hz, C_LIGHT],
		[-hx + 0.04, hx - 0.04, top_y - 0.13, top_y - 0.06, -hz + 0.05, -hz + 0.10, C_WOOD],
		[-hx + 0.04, hx - 0.04, top_y - 0.13, top_y - 0.06, hz - 0.10, hz - 0.05, C_WOOD],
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
		[-0.26, 0.26, 1.8, 1.86, -1.24, 1.24, C_FRAME],
	]
	for i in 6:
		var y := 0.25 + i * 0.27
		parts.append([-0.24, 0.24, y, y + 0.03, -1.15, 1.15, C_LIGHT])
		parts.append([0.24, 0.26, y + 0.03, y + 0.07, -1.15, 1.15, C_WOOD])
	return _commit(parts)


static func _bookshelf() -> ArrayMesh:
	# Bölmeli ahşap kitaplık: 0.3 derinlik, 2.0 yükseklik, 0.95 genişlik; ön +x.
	# 3 dikey bölme x 5 raf; her bölmede farklı boy ve renkte kitaplar.
	var parts := [
		[-0.15, 0.15, 0.0, 2.0, -0.475, -0.44, C_WOOD],
		[-0.15, 0.15, 0.0, 2.0, 0.44, 0.475, C_WOOD],
		[-0.15, -0.12, 0.0, 2.0, -0.44, 0.44, C_WOOD],
		[-0.15, 0.15, 0.0, 0.05, -0.44, 0.44, C_WOOD],
		[-0.15, 0.15, 1.95, 2.0, -0.44, 0.44, C_WOOD],
		[-0.17, 0.17, 1.98, 2.06, -0.49, 0.49, C_FRAME],
	]
	# bölmeler
	for dz in [-0.147, 0.147]:
		parts.append([-0.14, 0.14, 0.05, 1.95, dz - 0.012, dz + 0.012, C_WOOD])
	# raflar
	for i in 5:
		var y := 0.05 + i * 0.38
		parts.append([-0.14, 0.14, y, y + 0.03, -0.44, 0.44, C_LIGHT])
		var base_y := y + 0.03
		var sec_lo := [-0.425, -0.127, 0.171]
		for sec in 3:
			var z := float(sec_lo[sec])
			var z_end := z + 0.262
			var bi := 0
			while z + 0.032 <= z_end:
				var bw := 0.032 + float((i * 7 + sec * 11 + bi * 5) % 5) * 0.006
				var bh := 0.20 + float((i * 3 + sec * 5 + bi * 7) % 7) * 0.015
				if z + bw > z_end:
					break
				# bazı yerlerde kitap yerine boşluk
				if (i * 3 + sec * 2 + bi) % 7 != 3:
					var c: Color = BOOK_COLORS[(i * 5 + sec * 7 + bi * 3) % BOOK_COLORS.size()]
					parts.append([-0.11, 0.125, base_y, base_y + bh, z, z + bw, c])
					# kitap sırtındaki ince etiket çizgisi
					if (bi + i + sec) % 3 == 0:
						parts.append([0.125, 0.127, base_y + bh * 0.55, base_y + bh * 0.72, z + 0.006, z + bw - 0.006, C_WHITE])
				z += bw + 0.004
				bi += 1
	return _commit(parts)


static func _radiator() -> ArrayMesh:
	# Kalorifer peteği: 0.19 derinlik, 0.60 yükseklik, 1.56 genişlik; duvara yapışık.
	# Arka panel, 14 dilim, üst ızgara, ayaklar ve vana.
	var parts := [
		[-0.07, -0.03, 0.10, 0.54, -0.72, 0.72, C_GRAY],
		[-0.05, 0.12, 0.56, 0.61, -0.76, 0.76, C_METAL],
		[-0.05, 0.09, 0.06, 0.10, -0.72, 0.72, C_METAL],
	]
	for i in 14:
		var z := -0.70 + i * 0.105
		parts.append([0.0, 0.10, 0.08, 0.56, z, z + 0.06, C_WHITE])
		parts.append([0.10, 0.115, 0.10, 0.54, z + 0.01, z + 0.05, C_METAL])
	# ayaklar
	parts.append([-0.02, 0.08, 0.0, 0.06, -0.58, -0.52, C_GRAY])
	parts.append([-0.02, 0.08, 0.0, 0.06, 0.52, 0.58, C_GRAY])
	# vana ve boru
	parts.append([0.02, 0.08, 0.0, 0.16, -0.80, -0.76, C_STEEL])
	parts.append([0.01, 0.09, 0.14, 0.18, -0.84, -0.74, C_STEEL])
	return _commit(parts)


static func _ceil_lamp() -> ArrayMesh:
	# Tavan armatürü: gri kasa + sıcak beyaz difüzör (gerçek ışık değil).
	return _commit([
		[-0.33, 0.33, -0.04, 0.0, -0.17, 0.17, C_GRAY],
		[-0.29, 0.29, -0.065, -0.04, -0.13, 0.13, Color(1.0, 0.97, 0.86)],
		[-0.35, 0.35, -0.02, 0.0, -0.19, -0.17, C_METAL],
		[-0.35, 0.35, -0.02, 0.0, 0.17, 0.19, C_METAL],
	])


static func _basin() -> ArrayMesh:
	# Lavabo: 0.5 derinlik, 0.95 yükseklik, 0.5 genişlik.
	return _commit([
		[-0.25, 0.25, 0.0, 0.82, -0.25, 0.25, C_WHITE],
		[-0.21, 0.21, 0.82, 0.95, -0.18, 0.18, C_METAL],
		[-0.02, 0.02, 0.88, 1.06, 0.18, 0.22, C_STEEL],
		[-0.02, 0.02, 1.02, 1.06, 0.10, 0.22, C_STEEL],
	])


static func _corridor_cabinet() -> ArrayMesh:
	# Bordo koridor dolabı: 0.42 derinlik, 1.12 yükseklik, 1.0 genişlik; ön +x.
	var parts := [
		[0.0, 0.40, 0.08, 1.06, -0.50, 0.50, C_BORDO_DARK],
		[-0.01, 0.43, 1.06, 1.12, -0.52, 0.52, C_FRAME],
		[0.02, 0.40, 0.0, 0.08, -0.48, 0.48, C_FRAME],
	]
	# üç kapak
	var edges := [-0.485, -0.165, 0.155, 0.485]
	for i in 3:
		var z0: float = edges[i]
		var z1: float = edges[i + 1]
		parts.append([0.40, 0.425, 0.10, 1.04, z0, z1, C_BORDO_LIGHT])
		parts.append([0.425, 0.434, 0.20, 0.94, z0 + 0.035, z1 - 0.035, C_BORDO])
		var hz := z1 - 0.075 if i < 2 else z0 + 0.075
		parts.append([0.434, 0.462, 0.58, 0.70, hz - 0.012, hz + 0.012, C_STEEL])
	return _commit(parts)


static func _wall_clock() -> ArrayMesh:
	# Duvar saati: 0.36 x 0.36, ön +x; duvara monte, merkez y = 0.
	var parts := [
		[0.0, 0.035, -0.18, 0.18, -0.18, 0.18, C_FRAME],
		[0.0, 0.030, -0.155, 0.155, -0.155, 0.155, C_BORDO_DARK],
		[0.030, 0.042, -0.145, 0.145, -0.145, 0.145, C_CLOCK_FACE],
		# saat çizgileri (12, 3, 6, 9)
		[0.042, 0.045, 0.115, 0.140, -0.008, 0.008, C_FRAME],
		[0.042, 0.045, -0.140, -0.115, -0.008, 0.008, C_FRAME],
		[0.042, 0.045, -0.008, 0.008, 0.115, 0.140, C_FRAME],
		[0.042, 0.045, -0.008, 0.008, -0.140, -0.115, C_FRAME],
		# akrep ve yelkovan
		[0.045, 0.050, -0.010, 0.085, -0.012, 0.012, C_FRAME],
		[0.050, 0.055, -0.012, 0.012, -0.010, 0.115, C_FRAME],
		[0.045, 0.058, -0.018, 0.018, -0.018, 0.018, C_STEEL],
	]
	return _commit(parts)


static func _fire_extinguisher() -> ArrayMesh:
	# Yangın tüpü: duvar askısı, kırmızı gövde, hortum, vana, etiket. Taban y = 0.
	var parts := [
		[0.0, 0.025, 0.56, 0.76, -0.05, 0.05, C_GRAY],
		[0.03, 0.20, 0.0, 0.09, -0.08, 0.08, C_RED_DARK],
		[0.025, 0.205, 0.09, 0.46, -0.085, 0.085, C_RED],
		[0.045, 0.185, 0.46, 0.52, -0.065, 0.065, C_RED],
		[0.08, 0.15, 0.52, 0.58, -0.03, 0.03, C_STEEL],
		[0.06, 0.17, 0.58, 0.62, -0.01, 0.09, C_GRAY],
		# basınç göstergesi
		[0.095, 0.115, 0.50, 0.54, -0.075, -0.04, C_CLOCK_FACE],
		# etiket
		[0.205, 0.208, 0.18, 0.36, -0.045, 0.045, C_WHITE],
		[0.208, 0.210, 0.24, 0.30, -0.03, 0.03, C_RED_DARK],
		# hortum ve nozul
		[0.205, 0.245, 0.22, 0.48, -0.025, 0.025, C_BIN_DARK],
		[0.24, 0.28, 0.46, 0.54, -0.015, 0.015, C_GRAY],
		[0.27, 0.32, 0.44, 0.50, -0.02, 0.02, C_BIN_DARK],
	]
	return _commit(parts)


static func _trash_bin() -> ArrayMesh:
	# Çöp kovası: 0.30 x 0.42 x 0.30, taban y = 0.
	return _commit([
		[-0.13, 0.13, 0.0, 0.38, -0.13, 0.13, C_BIN],
		[-0.15, 0.15, 0.38, 0.42, -0.15, 0.15, C_BIN_DARK],
		[-0.11, 0.11, 0.42, 0.425, -0.11, 0.11, Color(0.06, 0.07, 0.07)],
		[-0.16, 0.16, 0.30, 0.34, -0.17, -0.145, C_GRAY],
		[-0.16, 0.16, 0.30, 0.34, 0.145, 0.17, C_GRAY],
		[0.13, 0.162, 0.04, 0.22, -0.055, 0.055, C_GRAY],
		[0.14, 0.20, 0.0, 0.04, -0.05, 0.05, C_BIN_DARK],
	])


static func _tray() -> ArrayMesh:
	# Tepsi yığını (4 tepsi): 0.32 x 0.13 x 0.44, taban y = 0.
	var parts: Array = []
	for i in 4:
		var y := float(i) * 0.03
		parts.append([-0.16, 0.16, y, y + 0.012, -0.22, 0.22, C_TRAY])
		parts.append([-0.16, 0.16, y + 0.012, y + 0.034, -0.22, -0.20, C_TRAY_RIM])
		parts.append([-0.16, 0.16, y + 0.012, y + 0.034, 0.20, 0.22, C_TRAY_RIM])
		parts.append([-0.16, -0.14, y + 0.012, y + 0.034, -0.20, 0.20, C_TRAY_RIM])
		parts.append([0.14, 0.16, y + 0.012, y + 0.034, -0.20, 0.20, C_TRAY_RIM])
	return _commit(parts)


static func _pitcher() -> ArrayMesh:
	# Sürahi: 0.13 x 0.29 x 0.13, taban y = 0.
	return _commit([
		[-0.055, 0.055, 0.0, 0.05, -0.055, 0.055, C_GLASS_BODY],
		[-0.05, 0.05, 0.05, 0.19, -0.05, 0.05, C_GLASS_BODY],
		[-0.052, 0.052, 0.06, 0.16, -0.052, 0.052, C_WATER],
		[-0.035, 0.035, 0.19, 0.25, -0.035, 0.035, C_GLASS_BODY],
		[-0.042, 0.042, 0.25, 0.275, -0.042, 0.042, C_WHITE],
		# kulp (+x tarafı)
		[0.05, 0.095, 0.06, 0.085, -0.014, 0.014, C_GLASS_BODY],
		[0.05, 0.095, 0.18, 0.205, -0.014, 0.014, C_GLASS_BODY],
		[0.08, 0.102, 0.06, 0.205, -0.014, 0.014, C_GLASS_BODY],
		# ağız
		[-0.035, 0.035, 0.20, 0.215, 0.035, 0.06, C_GLASS_BODY],
	])


static func _serving_counter() -> ArrayMesh:
	# Servis tezgâhı modülü: 0.68 derinlik, 0.95 yükseklik, 2.2 genişlik; ön +x.
	var parts := [
		[0.0, 0.60, 0.08, 0.86, -1.10, 1.10, C_WOOD],
		[-0.02, 0.68, 0.86, 0.95, -1.12, 1.12, C_STEEL],
		[0.04, 0.58, 0.0, 0.08, -1.08, 1.08, C_FRAME],
		[0.60, 0.625, 0.10, 0.84, -1.09, -0.75, C_BORDO],
		[0.60, 0.625, 0.10, 0.84, -0.70, 0.70, C_BORDO],
		[0.60, 0.625, 0.10, 0.84, 0.75, 1.09, C_BORDO],
		[0.625, 0.638, 0.18, 0.76, -1.02, -0.82, C_BORDO_LIGHT],
		[0.625, 0.638, 0.18, 0.76, -0.63, 0.63, C_BORDO_LIGHT],
		[0.625, 0.638, 0.18, 0.76, 0.82, 1.02, C_BORDO_LIGHT],
	]
	for hz in [-0.785, 0.005, 0.785]:
		parts.append([0.638, 0.665, 0.50, 0.62, hz - 0.012, hz + 0.012, C_STEEL])
	# alt raf ve tekerlek ayakları
	parts.append([0.06, 0.56, 0.16, 0.20, -1.05, 1.05, C_WOOD])
	for pz in [-0.95, 0.95]:
		parts.append([0.10, 0.16, 0.0, 0.08, pz - 0.04, pz + 0.04, C_GRAY])
		parts.append([0.44, 0.50, 0.0, 0.08, pz - 0.04, pz + 0.04, C_GRAY])
	return _commit(parts)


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
