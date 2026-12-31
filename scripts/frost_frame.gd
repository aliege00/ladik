extends Control

## Ekran kenarında pikselli don/buz çerçevesi. Isı düştükçe kalınlaşır.
## Kar temalı uyarı: 0 = yok, 1 = ısı sıfır (tam don).

const BLOCK := 16
const LAYERS := 6
const SEED := 1337

var _cold := 0.0
var _shown := -1
var _blocks: Array = []  # [{ "col": int, "row": int, "start": int }] kenardan içeri


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	_build_pattern()


func set_cold(amount: float) -> void:
	var step := int(round(clampf(amount, 0.0, 1.0) * 32.0))
	if step == _shown:
		return
	_shown = step
	_cold = step / 32.0
	queue_redraw()


func _build_pattern() -> void:
	# Kenarlardaki bloklar: derinlik (start) 0..LAYERS-1. Sabit tohum ile hep aynı.
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_blocks.clear()
	var cols := 128
	var rows := 80
	for col in cols:
		# Üst ve alt kenar.
		var depth_top := rng.randi_range(0, LAYERS - 1)
		var depth_bottom := rng.randi_range(0, LAYERS - 1)
		_blocks.append({"col": col, "row": 0, "depth": depth_top, "edge": 0})
		_blocks.append({"col": col, "row": 1, "depth": depth_bottom, "edge": 1})
	for row in rows:
		# Sol ve sağ kenar.
		var depth_left := rng.randi_range(0, LAYERS - 1)
		var depth_right := rng.randi_range(0, LAYERS - 1)
		_blocks.append({"col": 0, "row": row, "depth": depth_left, "edge": 2})
		_blocks.append({"col": 1, "row": row, "depth": depth_right, "edge": 3})


func _draw() -> void:
	if _cold <= 0.0:
		return
	var color := Color(0.80, 0.93, 1.0, 0.55)
	var cols := ceili(size.x / BLOCK)
	var rows := ceili(size.y / BLOCK)
	for item in _blocks:
		var depth: int = item["depth"]
		# Soğukluk arttıkça daha derin bloklar görünür.
		if float(depth + 1) / LAYERS > _cold:
			continue
		var alpha: float = clampf(_cold * 1.2 - float(depth) / LAYERS * 0.7, 0.15, 1.0)
		var x := 0.0
		var y := 0.0
		match item["edge"]:
			0:
				x = item["col"] * BLOCK
				y = depth * BLOCK
			1:
				x = item["col"] * BLOCK
				y = size.y - (depth + 1) * BLOCK
			2:
				x = depth * BLOCK
				y = item["row"] * BLOCK
			3:
				x = size.x - (depth + 1) * BLOCK
				y = item["row"] * BLOCK
		if x < -BLOCK or y < -BLOCK or x > cols * BLOCK or y > rows * BLOCK:
			continue
		draw_rect(Rect2(x, y, BLOCK, BLOCK), Color(color, color.a * alpha))
