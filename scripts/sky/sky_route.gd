class_name SkyRoute
extends RefCounted
## Pętla, po której płynie miasto: nad morzem, obok każdej wyspy.

const SPEED := 4.0
const PAUSE := 120.0  # postój przy wyspie, w sekundach
const PUSH := 0.12  # jak szybko miasto rusza i hamuje

## Ile metrów pętli miasto już przepłynęło i ile sekund jeszcze stoi.
var travelled: float = 0.0
var rest: float = PAUSE
var speed: float = 0.0
var next_stop: int = 1

var _curve := Curve3D.new()
var _stops: Array[float] = []


## Miejsca postojów to numery punktów trasy; pozostałe tylko omijają góry.
func _init(points: PackedVector2Array, stops: PackedInt32Array) -> void:
	var count := points.size()
	for i in count + 1:
		var here := points[i % count]
		var pull := (points[(i + 1) % count] - points[(i - 1 + count) % count]) / 6.0
		var bend := Vector3(pull.x, 0, pull.y)
		_curve.add_point(Vector3(here.x, 0, here.y), -bend, bend)
	for i in stops:
		var spot := points[i]
		_stops.append(0.0 if i == 0 else _curve.get_closest_offset(Vector3(spot.x, 0, spot.y)))


func length() -> float:
	return _curve.get_baked_length()


func place() -> Vector3:
	return _curve.sample_baked(travelled)


func at(offset: float) -> Vector3:
	return _curve.sample_baked(fposmod(offset, length()))


func advance(delta: float) -> void:
	if rest > 0.0:
		rest -= delta
		speed = 0.0
		return
	var goal := _stops[next_stop] if next_stop > 0 else length()
	var left := goal - travelled
	speed = minf(minf(speed + PUSH * delta, SPEED), sqrt(2.0 * PUSH * maxf(left, 0.0)) + 0.05)
	travelled += speed * delta
	if travelled >= goal - 0.02:
		travelled = goal if next_stop > 0 else 0.0
		next_stop = (next_stop + 1) % _stops.size()
		rest = PAUSE
		speed = 0.0


func to_save() -> Array[float]:
	return [travelled, maxf(rest, 0.0)]


func restore(data: Array) -> void:
	if data.size() != 2:
		return
	travelled = clampf(float(data[0]), 0.0, length() - 0.1)
	rest = clampf(float(data[1]), 0.0, PAUSE)
	next_stop = 0
	for i in range(1, _stops.size()):
		if _stops[i] > travelled + 0.02:
			next_stop = i
			break
