extends Control

## Pikselli parçalı çubuk (vücut ısısı). 8 piksel bloklar, yuvarlama yok.

const SEGMENTS := 20
const BLOCK := 8

var value := 100.0
var max_value := 100.0
var _shown := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_value(new_value: float) -> void:
	value = clampf(new_value, 0.0, max_value)
	var step := int(round(value / max_value * SEGMENTS))
	if step != _shown:
		_shown = step
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	# Arka plan ve kalın piksel çerçeve.
	draw_rect(rect, Color(0.02, 0.06, 0.10, 0.95))
	draw_rect(rect, PixelTheme.FROST, false, 3.0)
	if _shown <= 0:
		return
	var inner := rect.grow(-5.0)
	var gap := 2.0
	var seg_w := (inner.size.x - gap * (SEGMENTS - 1)) / SEGMENTS
	var cold := value / max_value  # 1 sıcak, 0 donmuş
	var fill: Color
	if cold > 0.5:
		fill = PixelTheme.ICE.lerp(PixelTheme.SNOW, (cold - 0.5) * 2.0)
	else:
		fill = PixelTheme.DANGER.lerp(PixelTheme.ICE, cold * 2.0)
	var filled := int(round(cold * SEGMENTS))
	for i in SEGMENTS:
		var x := inner.position.x + i * (seg_w + gap)
		var seg := Rect2(x, inner.position.y, seg_w, inner.size.y)
		if i < filled:
			draw_rect(seg, fill)
			# Üstte kar parıltısı (2 piksel).
			draw_rect(Rect2(x, inner.position.y, seg_w, 2.0), Color(1, 1, 1, 0.55))
		else:
			draw_rect(seg, Color(1, 1, 1, 0.10))
