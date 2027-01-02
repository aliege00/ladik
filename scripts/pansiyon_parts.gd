class_name PansiyonParts
extends RefCounted

## Pansiyon modüler parçaları: kapı/pencere boşluklu duvar, pencere, kapı kasası,
## açık kapı kanadı, korkuluk. Hepsi PansiyonGeometry'ye ekler.

const C_FRAME_WHITE := Color(0.92, 0.92, 0.90)
const C_DARK_WOOD := Color(0.20, 0.13, 0.08)
const C_BORDO := Color(0.42, 0.10, 0.14)
const C_BORDO_DARK := Color(0.32, 0.07, 0.10)
const C_WHITE := Color(0.93, 0.93, 0.91)
const C_STEEL := Color(0.64, 0.67, 0.70)
const FLOOR_HEIGHT := 3.2


## Boşluğun alt kenarı bir kat kotunda mı (kapı/açıklık)? Pencere değilse kapıdır.
static func _is_door_bottom(v0: float) -> bool:
	var lvl := roundf(v0 / FLOOR_HEIGHT) * FLOOR_HEIGHT
	return absf(v0 - lvl) <= 0.06


## Dış/boşluklu duvar (z boyunca uzanır; x aralığı x0..x1).
## openings: [[u0, u1, v0, v1], ...] (u = z, v = mutlak y).
## Görsel parçalar tam yükseklikte; çarpışma kat kat (her kat kotunda) hesaplanır:
## pencereler geçilmez, kat kotundaki kapı/açıklıklar açıktır.
static func wall_z(geo: PansiyonGeometry, key: String, x0: float, x1: float, z0: float, z1: float,
		y0: float, y1: float, openings: Array = [], band_key: String = "", band_h: float = 0.0,
		base_y: float = 0.0, collide: bool = true) -> void:
	var ops := _prepare(openings, z0, z1, y0, y1)
	for col in _columns(z0, z1, ops):
		var a: float = col[0]
		var b: float = col[1]
		for span_y in _solid_spans(y0, y1, _covering_y(ops, a, b)):
			_piece_z(geo, key, band_key, band_h, base_y, x0, x1, a, b, span_y[0], span_y[1], collide)


## Duvar (x boyunca uzanır; z aralığı z0..z1).
static func wall_x(geo: PansiyonGeometry, key: String, z0: float, z1: float, x0: float, x1: float,
		y0: float, y1: float, openings: Array = [], band_key: String = "", band_h: float = 0.0,
		base_y: float = 0.0, collide: bool = true) -> void:
	var ops := _prepare(openings, x0, x1, y0, y1)
	for col in _columns(x0, x1, ops):
		var a: float = col[0]
		var b: float = col[1]
		for span_y in _solid_spans(y0, y1, _covering_y(ops, a, b)):
			_piece_x(geo, key, band_key, band_h, base_y, z0, z1, a, b, span_y[0], span_y[1], collide)


## U eksenindeki bütün boşluk sınırlarıyla sütunlar: [[u0,u1], ...].
static func _columns(u_min: float, u_max: float, ops: Array) -> Array:
	var cuts: Array = [u_min, u_max]
	for op in ops:
		if op[0] > u_min + 0.001 and op[0] < u_max - 0.001:
			cuts.append(op[0])
		if op[1] > u_min + 0.001 and op[1] < u_max - 0.001:
			cuts.append(op[1])
	cuts.sort()
	var uniq: Array = []
	for v in cuts:
		if uniq.is_empty() or v - uniq[-1] > 0.001:
			uniq.append(v)
	var cols: Array = []
	for i in range(uniq.size() - 1):
		if uniq[i + 1] > uniq[i] + 0.001:
			cols.append([uniq[i], uniq[i + 1]])
	return cols


## Verilen u aralığını tamamen kaplayan boşlukların dikey aralıkları.
static func _covering_y(ops: Array, a: float, b: float) -> Array:
	var ys: Array = []
	for op in ops:
		if op[0] <= a + 0.001 and op[1] >= b - 0.001:
			ys.append([op[2], op[3]])
	ys.sort_custom(func(p, q): return p[0] < q[0])
	return ys


## y0..y1 aralığında boşluklar dışında kalan dolu dikey aralıklar.
static func _solid_spans(y0: float, y1: float, holes: Array) -> Array:
	var out: Array = []
	var cur := y0
	for h in holes:
		var v0: float = clampf(h[0], y0, y1)
		var v1: float = clampf(h[1], y0, y1)
		if v1 <= cur + 0.001:
			continue
		if v0 > cur + 0.001:
			out.append([cur, v0])
		cur = maxf(cur, v1)
		if cur >= y1 - 0.001:
			break
	if cur < y1 - 0.001:
		out.append([cur, y1])
	return out


## Kat kat çarpışma aralıkları: [[u0, u1, v0, v1], ...]. Pencere dolu, kapı boş.
static func _colliders(u_min: float, u_max: float, y0: float, y1: float, ops: Array) -> Array:
	var out: Array = []
	var k0 := int(floor(y0 / FLOOR_HEIGHT))
	var k1 := int(ceil(y1 / FLOOR_HEIGHT))
	for k in range(k0, k1):
		var b0 := maxf(y0, k * FLOOR_HEIGHT)
		var b1 := minf(y1, (k + 1) * FLOOR_HEIGHT)
		if b1 <= b0 + 0.001:
			continue
		var gaps: Array = []
		for op in ops:
			if op[2] < b1 - 0.001 and op[3] > b0 + 0.001 and _is_door_bottom(op[2]) and absf(op[2] - k * FLOOR_HEIGHT) <= 0.06:
				gaps.append([op[0], op[1]])
		gaps.sort_custom(func(a, b): return a[0] < b[0])
		var cur := u_min
		for g in gaps:
			if g[0] > cur + 0.001:
				out.append([cur, g[0], b0, b1])
			cur = maxf(cur, g[1])
		if cur < u_max - 0.001:
			out.append([cur, u_max, b0, b1])
	return out


static func _prepare(openings: Array, u_min: float, u_max: float, y0: float, y1: float) -> Array:
	var out: Array = []
	for o in openings:
		var u0: float = clampf(o[0], u_min, u_max)
		var u1: float = clampf(o[1], u_min, u_max)
		var v0: float = clampf(o[2], y0, y1)
		var v1: float = clampf(o[3], y0, y1)
		if u1 > u0 + 0.001 and v1 > v0 + 0.001:
			out.append([u0, u1, v0, v1])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


static func _piece_z(geo: PansiyonGeometry, key: String, band_key: String, band_h: float, base_y: float,
		x0: float, x1: float, u0: float, u1: float, v0: float, v1: float, collide: bool) -> void:
	if band_h > 0.0 and band_key != "":
		var cut := base_y + band_h
		if v0 < cut and v1 > cut:
			geo.add_box(band_key, x0, x1, v0, cut, u0, u1)
			geo.add_box(key, x0, x1, cut, v1, u0, u1)
		elif v1 <= cut + 0.001:
			geo.add_box(band_key, x0, x1, v0, v1, u0, u1)
		else:
			geo.add_box(key, x0, x1, v0, v1, u0, u1)
	else:
		geo.add_box(key, x0, x1, v0, v1, u0, u1)
	if collide:
		geo.add_collider(x0, x1, v0, v1, u0, u1)


static func _piece_x(geo: PansiyonGeometry, key: String, band_key: String, band_h: float, base_y: float,
		z0: float, z1: float, u0: float, u1: float, v0: float, v1: float, collide: bool) -> void:
	if band_h > 0.0 and band_key != "":
		var cut := base_y + band_h
		if v0 < cut and v1 > cut:
			geo.add_box(band_key, u0, u1, v0, cut, z0, z1)
			geo.add_box(key, u0, u1, cut, v1, z0, z1)
		elif v1 <= cut + 0.001:
			geo.add_box(band_key, u0, u1, v0, v1, z0, z1)
		else:
			geo.add_box(key, u0, u1, v0, v1, z0, z1)
	else:
		geo.add_box(key, u0, u1, v0, v1, z0, z1)
	if collide:
		geo.add_collider(u0, u1, v0, v1, z0, z1)


## Z yönündeki duvarda pencere: cam + beyaz kanat/çerçeve + dış kasa + denizlik.
static func window_z(geo: PansiyonGeometry, wx0: float, wx1: float, u0: float, u1: float,
		v0: float, v1: float, key_frame: String = "flat") -> void:
	var xm := (wx0 + wx1) * 0.5
	# Cam ve hareketli kanat ayrı etkileşimli düğümde üretilir; burada kasa/denizlik var.
	var f := 0.07
	var a := xm - 0.045
	var b := xm + 0.045
	geo.add_box(key_frame, a, b, v0, v0 + f, u0, u1, C_FRAME_WHITE)
	geo.add_box(key_frame, a, b, v1 - f, v1, u0, u1, C_FRAME_WHITE)
	geo.add_box(key_frame, a, b, v0, v1, u0, u0 + f, C_FRAME_WHITE)
	geo.add_box(key_frame, a, b, v0, v1, u1 - f, u1, C_FRAME_WHITE)
	var mid := (u0 + u1) * 0.5
	geo.add_box(key_frame, a, b, v0, v1, mid - 0.03, mid + 0.03, C_FRAME_WHITE)
	geo.add_box(key_frame, a, b, v0 + (v1 - v0) * 0.64 - 0.015, v0 + (v1 - v0) * 0.64 + 0.015, u0, u1, C_FRAME_WHITE)
	# dış kasa (her iki yüzde 2 cm taşar)
	var ca := xm - 0.17
	var cb := xm + 0.17
	geo.add_box(key_frame, ca, cb, v0, v1 + 0.09, u0 - 0.09, u0, C_FRAME_WHITE)
	geo.add_box(key_frame, ca, cb, v0, v1 + 0.09, u1, u1 + 0.09, C_FRAME_WHITE)
	geo.add_box(key_frame, ca, cb, v1, v1 + 0.09, u0 - 0.09, u1 + 0.09, C_FRAME_WHITE)
	# denizlik
	geo.add_box(key_frame, xm - 0.22, xm + 0.22, v0 - 0.05, v0 + 0.02, u0 - 0.10, u1 + 0.10, C_FRAME_WHITE)


## X yönündeki duvarda pencere: cam + çerçeve + dış kasa + denizlik.
static func window_x(geo: PansiyonGeometry, wz0: float, wz1: float, u0: float, u1: float,
		v0: float, v1: float, key_frame: String = "flat") -> void:
	var zm := (wz0 + wz1) * 0.5
	# Cam ve hareketli kanat ayrı etkileşimli düğümde üretilir; burada kasa/denizlik var.
	var f := 0.07
	var a := zm - 0.045
	var b := zm + 0.045
	geo.add_box(key_frame, u0, u1, v0, v0 + f, a, b, C_FRAME_WHITE)
	geo.add_box(key_frame, u0, u1, v1 - f, v1, a, b, C_FRAME_WHITE)
	geo.add_box(key_frame, u0, u0 + f, v0, v1, a, b, C_FRAME_WHITE)
	geo.add_box(key_frame, u1 - f, u1, v0, v1, a, b, C_FRAME_WHITE)
	var mid := (u0 + u1) * 0.5
	geo.add_box(key_frame, mid - 0.03, mid + 0.03, v0, v1, a, b, C_FRAME_WHITE)
	geo.add_box(key_frame, u0, u1, v0 + (v1 - v0) * 0.64 - 0.015, v0 + (v1 - v0) * 0.64 + 0.015, a, b, C_FRAME_WHITE)
	var ca := zm - 0.17
	var cb := zm + 0.17
	geo.add_box(key_frame, u0 - 0.09, u0, v0, v1 + 0.09, ca, cb, C_FRAME_WHITE)
	geo.add_box(key_frame, u1, u1 + 0.09, v0, v1 + 0.09, ca, cb, C_FRAME_WHITE)
	geo.add_box(key_frame, u0 - 0.09, u1 + 0.09, v1, v1 + 0.09, ca, cb, C_FRAME_WHITE)
	geo.add_box(key_frame, u0 - 0.10, u1 + 0.10, v0 - 0.05, v0 + 0.02, zm - 0.22, zm + 0.22, C_FRAME_WHITE)


## Z yönündeki pencerenin iç pervazı + iç denizliği (gerçek geometri).
static func window_trim_z(geo: PansiyonGeometry, face_x: float, inward: float, u0: float, u1: float,
		v0: float, v1: float, key_frame: String = "flat") -> void:
	var xa := minf(face_x, face_x + inward * 0.030)
	var xb := maxf(face_x, face_x + inward * 0.030)
	var f := 0.085
	geo.add_box(key_frame, xa, xb, v0, v1, u0 - f, u0, C_FRAME_WHITE)
	geo.add_box(key_frame, xa, xb, v0, v1, u1, u1 + f, C_FRAME_WHITE)
	geo.add_box(key_frame, xa, xb, v1, v1 + f, u0 - f, u1 + f, C_FRAME_WHITE)
	# İç denizlik tahtası (odaya 10 cm taşar).
	geo.add_box(key_frame, minf(face_x, face_x + inward * 0.10), maxf(face_x, face_x + inward * 0.10),
		v0 - 0.035, v0 + 0.015, u0 - 0.09, u1 + 0.09, C_FRAME_WHITE)


## X yönündeki pencerenin iç pervazı + iç denizliği (gerçek geometri).
static func window_trim_x(geo: PansiyonGeometry, face_z: float, inward: float, u0: float, u1: float,
		v0: float, v1: float, key_frame: String = "flat") -> void:
	var za := minf(face_z, face_z + inward * 0.030)
	var zb := maxf(face_z, face_z + inward * 0.030)
	var f := 0.085
	geo.add_box(key_frame, u0 - f, u0, v0, v1, za, zb, C_FRAME_WHITE)
	geo.add_box(key_frame, u1, u1 + f, v0, v1, za, zb, C_FRAME_WHITE)
	geo.add_box(key_frame, u0 - f, u1 + f, v1, v1 + f, za, zb, C_FRAME_WHITE)
	geo.add_box(key_frame, u0 - 0.09, u1 + 0.09, v0 - 0.035, v0 + 0.015,
		minf(face_z, face_z + inward * 0.10), maxf(face_z, face_z + inward * 0.10), C_FRAME_WHITE)


## Z yönündeki duvarda kapı kasası (boşluk zaten duvarda açık).
static func door_frame_z(geo: PansiyonGeometry, x0: float, x1: float, u0: float, u1: float,
		v1: float, color: Color = C_DARK_WOOD, base_y: float = 0.0) -> void:
	var f := 0.07
	var a := x0 - 0.02
	var b := x1 + 0.02
	var key := "flat" if color == C_FRAME_WHITE else "wood"
	geo.add_box(key, a, b, base_y, base_y + v1, u0 - f, u0, color)
	geo.add_box(key, a, b, base_y, base_y + v1, u1, u1 + f, color)
	geo.add_box(key, a, b, base_y + v1, base_y + v1 + f, u0 - f, u1 + f, color)


## X yönündeki duvarda kapı kasası.
static func door_frame_x(geo: PansiyonGeometry, z0: float, z1: float, u0: float, u1: float,
		v1: float, color: Color = C_DARK_WOOD, base_y: float = 0.0) -> void:
	var f := 0.07
	var a := z0 - 0.02
	var b := z1 + 0.02
	var key := "flat" if color == C_FRAME_WHITE else "wood"
	geo.add_box(key, u0 - f, u0, base_y, base_y + v1, a, b, color)
	geo.add_box(key, u1, u1 + f, base_y, base_y + v1, a, b, color)
	geo.add_box(key, u0 - f, u1 + f, base_y + v1, base_y + v1 + f, a, b, color)


## Kapı kanadı (duvar z yönünde; duvarın x0..x1'i). Kanat, hinge_u'dan
## open_sign yönüne (+x/-x) doğru 90 derece açık durur. İki yüzde kolu vardır.
static func open_leaf_z(geo: PansiyonGeometry, wall_x_face: float, open_sign: float, hinge_u: float,
		leaf_len: float, v_top: float, color: Color = C_DARK_WOOD, y0: float = 0.0) -> void:
	var xa := wall_x_face
	var xb := wall_x_face + open_sign * leaf_len
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var key := "flat" if color == C_FRAME_WHITE else "wood"
	geo.add_box(key, x0, x1, y0 + 0.02, y0 + v_top, hinge_u - 0.025, hinge_u + 0.025, color)
	# kapı kolu: serbest kenara yakın, iki yüzde rozet + kol
	var hx := xb - open_sign * 0.09
	for s in [-1.0, 1.0]:
		var z_face: float = hinge_u + s * 0.025
		var z_out: float = hinge_u + s * 0.035
		geo.add_box("flat", hx - 0.025, hx + 0.025, y0 + 0.92, y0 + 1.14, minf(z_face, z_out), maxf(z_face, z_out), C_STEEL)
		geo.add_box("flat", hx - 0.085, hx + 0.045, y0 + 1.01, y0 + 1.05, minf(z_face, z_face + s * 0.055), maxf(z_face, z_face + s * 0.055), C_STEEL)


## Z yönünde korkuluk (düz): bordo küpeşte + beyaz dikmeler.
static func railing_z(geo: PansiyonGeometry, x: float, z0: float, z1: float, y: float,
		height: float = 1.05, collide: bool = true, color: Color = C_BORDO) -> void:
	geo.add_box("flat", x - 0.045, x + 0.045, y + height - 0.06, y + height, z0, z1, color)
	geo.add_box("flat", x - 0.025, x + 0.025, y + 0.06, y + 0.10, z0, z1, C_WHITE)
	var n := maxi(int(ceil((z1 - z0) / 0.16)), 1)
	for i in n + 1:
		var z := z0 + (z1 - z0) * float(i) / float(n)
		geo.add_box("flat", x - 0.02, x + 0.02, y, y + height - 0.06, z - 0.02, z + 0.02, C_WHITE)
	if collide:
		geo.add_collider(x - 0.05, x + 0.05, y - 0.05, y + height, z0, z1)


## X yönünde korkuluk (düz).
static func railing_x(geo: PansiyonGeometry, z: float, x0: float, x1: float, y: float,
		height: float = 1.05, collide: bool = true, color: Color = C_BORDO) -> void:
	geo.add_box("flat", x0, x1, y + height - 0.06, y + height, z - 0.045, z + 0.045, color)
	geo.add_box("flat", x0, x1, y + 0.06, y + 0.10, z - 0.025, z + 0.025, C_WHITE)
	var n := maxi(int(ceil((x1 - x0) / 0.16)), 1)
	for i in n + 1:
		var x := x0 + (x1 - x0) * float(i) / float(n)
		geo.add_box("flat", x - 0.02, x + 0.02, y, y + height - 0.06, z - 0.02, z + 0.02, C_WHITE)
	if collide:
		geo.add_collider(x0, x1, y - 0.05, y + height, z - 0.05, z + 0.05)


## Eğimli merdiven korkuluğu (z boyunca yükselir; x sabit).
static func sloped_railing_z(geo: PansiyonGeometry, x: float, z0: float, z1: float, y0: float, y1: float,
		height: float = 0.95, collide: bool = true, color: Color = C_BORDO) -> void:
	var a := x - 0.045
	var b := x + 0.045
	var h0 := y0 + height
	var h1 := y1 + height
	# küpeşte (eğimli kiriş)
	geo.add_quad("flat", Vector3(b, h0 - 0.07, z0), Vector3(b, h0, z0), Vector3(b, h1, z1), Vector3(b, h1 - 0.07, z1),
		Vector3(1, 0, 0), [Vector2(z0, h0), Vector2(z0, h0), Vector2(z1, h1), Vector2(z1, h1)], color)
	geo.add_quad("flat", Vector3(a, h0, z0), Vector3(a, h0 - 0.07, z0), Vector3(a, h1 - 0.07, z1), Vector3(a, h1, z1),
		Vector3(-1, 0, 0), [Vector2(z0, h0), Vector2(z0, h0), Vector2(z1, h1), Vector2(z1, h1)], color)
	var nrm := Vector3(0, (z1 - z0), -(y1 - y0)).normalized()
	geo.add_quad("flat", Vector3(a, h0, z0), Vector3(b, h0, z0), Vector3(b, h1, z1), Vector3(a, h1, z1),
		nrm, [Vector2(z0, h0), Vector2(z0, h0), Vector2(z1, h1), Vector2(z1, h1)], color)
	# beyaz dikmeler
	var n := maxi(int(ceil((z1 - z0) / 0.16)), 1)
	for i in n + 1:
		var t := float(i) / float(n)
		var z := lerpf(z0, z1, t)
		var y := lerpf(y0, y1, t)
		geo.add_box("flat", x - 0.02, x + 0.02, y, y + height - 0.07, z - 0.02, z + 0.02, C_WHITE)
	# eğik alt kayıt
	var zc := (z0 + z1) * 0.5
	var yc := (y0 + y1) * 0.5
	geo.add_box("flat", x - 0.02, x + 0.02, yc + 0.06, yc + 0.12, zc - 0.05, zc + 0.05, C_WHITE)
	if collide:
		geo.add_collider(x - 0.06, x + 0.06, minf(y0, y1) - 0.1, maxf(y0, y1) + height, z0, z1)
