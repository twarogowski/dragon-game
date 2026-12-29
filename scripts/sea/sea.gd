class_name Sea
extends Node
## Morze, które zna gra: wysokość fal, głębokość i wiatr.
## Fale liczy tym samym wzorem co shaders/sea.gdshader. Zmieniasz jedno, zmień też drugie.

const DEEP := 9.0
## Fala: kierunek x i y, długość oraz wysokość, w metrach.
const WAVES: Array[Vector4] = [
	Vector4(0.80, 0.60, 41.0, 0.34),
	Vector4(-0.34, 0.94, 27.0, 0.21),
	Vector4(0.98, -0.20, 18.0, 0.13)
]
const WIND_CHANGE := 0.012  # radianów na sekundę, najwyżej

## Wspólny zegar fal dla gry i karty graficznej.
var clock: float = 0.0
## Dokąd wieje: kąt w poziomie, zero to -Z.
var wind_angle: float = 0.9

var _islands: Array[Island] = []
var _storm: float = 0.0


func _init() -> void:
	add_to_group("sea")
	process_priority = -10


## Morze w tym świecie albo null, na przykład w testach samych komnat.
static func of(tree: SceneTree) -> Sea:
	return tree.get_first_node_in_group("sea") as Sea


func _process(delta: float) -> void:
	clock += delta
	RenderingServer.global_shader_parameter_set("sea_time", clock)


func _physics_process(delta: float) -> void:
	# Dwa powolne sinusy: wiatr skręca płynnie i nigdy nie kręci się w kółko.
	wind_angle += (sin(clock * 0.021) + sin(clock * 0.0083 + 1.0)) * 0.5 * WIND_CHANGE * delta
	var weather := get_parent().get_node_or_null("World/Weather") as Weather
	_storm = maxf(weather.fall - 0.5, 0.0) * 2.0 if weather else 0.0


## Kierunek, w którym wieje wiatr.
func wind() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, wind_angle)


## Ile metrów wody jest pod punktem; na lądzie liczba ujemna.
func depth(point: Vector3) -> float:
	var isle := _island_at(point)
	return -isle.height_at(point) if isle else DEEP


## Wysokość powierzchni wody w tym miejscu, razem z falą.
func height(point: Vector3) -> float:
	var power := _power(point)
	if power < 0.01:
		return 0.0
	var spot := Vector2(point.x, point.z)
	# Fala przesuwa wodę także w bok, więc najpierw szuka, skąd przypłynęła woda z tego miejsca.
	var from := spot
	var offset := Vector3.ZERO
	for i in 3:
		offset = _offset(from) * power
		from = spot - Vector2(offset.x, offset.z)
	return offset.y


func _offset(p: Vector2) -> Vector3:
	var sum := Vector3.ZERO
	for wave in WAVES:
		var way := Vector2(wave.x, wave.y)
		var k := TAU / wave.z
		var phase := k * way.dot(p) - sqrt(9.8 * k) * clock
		var push := wave.w * 0.8 * cos(phase)
		sum += Vector3(way.x * push, wave.w * sin(phase), way.y * push)
	return sum


func _power(point: Vector3) -> float:
	var power := 1.0
	var isle := _island_at(point)
	if isle:
		var local := point - isle.global_position
		var rim := (
			smoothstep(0.5, 0.42, absf(local.x / Island.SIZE))
			* smoothstep(0.5, 0.42, absf(local.z / Island.SIZE))
		)
		var near := smoothstep(0.3, 6.0, -isle.height_at(point)) * isle.sea.wave_height
		power = lerpf(1.0, near, rim)
	return power * (1.0 + _storm * 0.7)


func _island_at(point: Vector3) -> Island:
	if _islands.is_empty():  # flota pyta o głębokość, zanim morze jest gotowe
		for isle: Island in get_tree().get_nodes_in_group("island"):
			_islands.append(isle)
	for isle in _islands:
		if isle.contains(point):
			return isle
	return null
