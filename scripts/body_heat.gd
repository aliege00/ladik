extends Node

## Vücut ısısı: 0..HEAT_MAX. Dışarıda düşer (tipide daha hızlı).
## Pansiyon içinde hiç düşmez; yavaşça dolar, yanan sobanın yanında daha
## hızlı dolar. Yalnız dışarıda 0 olunca "frozen" sinyali gelir.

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
	if indoors:
		# Pansiyon içinde ısı asla düşmez: sobadan uzakta yavaş, yanında hızlı dolar.
		rate = GameConfig.HEAT_GAIN_NEAR_STOVE if near_lit_stove else GameConfig.INDOOR_HEAT_RECOVERY
	else:
		# Dışarıdaki soğuk aynı: hava durumuna göre ısı kaybı.
		rate = -float(GameConfig.WEATHER[weather_id]["heat_drain"])
	var next := clampf(value + rate * delta, 0.0, GameConfig.HEAT_MAX)
	if next != value:
		value = next
		changed.emit(value)
	if not indoors and value <= 0.0:
		alive = false
		frozen.emit()
