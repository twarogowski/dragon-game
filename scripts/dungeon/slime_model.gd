class_name SlimeModel
extends RiderModel
## Szlam skacze: przysiada, wyciąga się w locie i rozpłaszcza przy lądowaniu.


func _process(delta: float) -> void:
	_time += delta
	_step += delta * 5.0 if speed > 0.2 else 0.0
	if speed <= 0.2:
		_step = lerpf(_step, roundf(_step / PI) * PI, 1.0 - exp(-8.0 * delta))
	var hop := absf(sin(_step))
	var tall := 0.94 + 0.05 * sin(_time * 3.0) + hop * 0.22
	if strike >= 0.0:  # przysiad i skok na gracza
		tall = lerpf(0.55, 1.45, smoothstep(0.25, 0.6, strike))
	var goal := Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))
	_root.scale = _root.scale.lerp(goal, 1.0 - exp(-18.0 * delta))
	_root.position.y = hop * 0.35
