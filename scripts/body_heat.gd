extends Node

## Vücut ısısı: 0..HEAT_MAX. Dışarıda düşer (tipide daha hızlı),
## yanan sobanın yanında yükselir. 0 olunca "frozen" sinyali gelir.

signal changed(value: float)
signal frozen

var value := GameConfig.HEAT_START
var alive := true


func reset() -> void:
	value = GameConfig.HEAT_START
	alive = true
	changed.emit(value)


func update(delta: float, weather_id: String, near_lit_stove: bool, indoors: bool = false) -> void:
	if not alive:
		return
	var rate: float
	if near_lit_stove:
		rate = GameConfig.HEAT_GAIN_NEAR_STOVE
	elif indoors:
		# Pansiyon içinde ısı sistemi çalışır; sobadan uzakta yavaş düşer.
		rate = -GameConfig.INDOOR_HEAT_DRAIN
	else:
		rate = -float(GameConfig.WEATHER[weather_id]["heat_drain"])
	var next := clampf(value + rate * delta, 0.0, GameConfig.HEAT_MAX)
	if next != value:
		value = next
		changed.emit(value)
	if value <= 0.0:
		alive = false
		frozen.emit()
