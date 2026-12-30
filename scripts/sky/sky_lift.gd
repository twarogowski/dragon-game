class_name SkyLift
extends SkyCarrier
## Kosz na linie między dwoma poziomami miasta. Mieści dwie osoby i sam wraca na wezwanie.

const FAST := 3.4
const PUSH := 1.6
const WAIT := 1.6  # tyle czeka na drugą osobę
const HOOK := 3.3  # lina nad podłogą kosza
const HALF := 0.85
const SIGHT := 320.0

var line: SkyLayout.Lift
## Który przystanek: 0 to dół, 1 to góra. W drodze liczba pomiędzy.
var place: float = 0.0
var goal: int = 0

var _speed: float = 0.0
var _pause: float = 0.0
var _basket: Node3D
var _creak: AudioStreamPlayer3D


func _init(new_line: SkyLayout.Lift) -> void:
	line = new_line


func _ready() -> void:
	_build_cable()
	_build_basket()
	for i in 2:
		var stop := SkyStop.new(_prompt.bind(i), _use.bind(i))
		stop.ready_when = func(_rider: Rider) -> bool: return is_at(i) or not is_moving()
		stop.position = line.stands[i]
		add_child(stop)


func _physics_process(delta: float) -> void:
	var way := line.docks[0].distance_to(line.docks[1])
	var left := absf(goal - place) * way
	_pause = maxf(_pause - delta, 0.0)
	if left > 0.0 and _pause == 0.0:
		_speed = minf(minf(_speed + PUSH * delta, FAST), sqrt(2.0 * PUSH * left) + 0.08)
		place = move_toward(place, goal, _speed * delta / way)
		if place == goal:
			_arrive()
	_basket.position = line.docks[0].lerp(line.docks[1], place)
	_basket.rotation.x = sin(place * 40.0) * 0.012
	_hold(delta)


func is_at(stop: int) -> bool:
	return place == stop and goal == stop


func is_moving() -> bool:
	return place != goal


func seat(rider: Rider) -> Vector3:
	var side := 0.38 if guests.find(rider) == 1 else -0.38
	return line.docks[0].lerp(line.docks[1], place) + Vector3(side, 0.06, 0)


func refuge() -> Vector3:
	return line.stands[goal]


func _prompt(_rider: Rider, stop: int) -> String:
	if is_at(stop):
		return "wsiądź do kosza: %s" % line.titles[1 - stop]
	if place == stop:
		return "" if guests.size() > 1 else "wsiądź do kosza: %s" % line.titles[goal]
	return "Kosz jest w drodze…" if is_moving() else "przywołaj kosz"


func _use(rider: Rider, stop: int) -> void:
	if place != stop:
		_send(stop, 0.0)
	elif guests.size() < 2:
		take(rider)
		_send(1 - stop, WAIT)


func _send(stop: int, pause: float) -> void:
	goal = stop
	_pause = pause
	_speed = 0.0
	Sounds.play_on(_basket, &"lever", 40.0, -4.0)
	if _creak == null:
		_creak = Sounds.loop_on(_basket, &"boat_creak", 35.0, -4.0)


func _arrive() -> void:
	if _creak:
		_creak.queue_free()
		_creak = null
	Sounds.play_on(_basket, &"land", 35.0, -8.0)
	for i in range(guests.size() - 1, -1, -1):
		var rider := guests[i]
		release(rider)
		var side := (line.docks[1] - line.docks[0]).cross(Vector3.UP).normalized() * 0.5
		rider.global_position = to_global(line.stands[goal] + side * (1 - 2 * i) + Vector3.UP * 0.1)
		rider.reset_physics_interpolation()


func _build_cable() -> void:
	var wood := PlankMesh.new("lift " + line.titles[1])
	var side := (line.docks[1] - line.docks[0]).cross(Vector3.UP).normalized() * 1.25
	var tops: Array[Vector3] = []
	for i in 2:
		var dock := line.docks[i]
		var foot := line.rims[i]
		var arm := Vector3.UP * (HOOK + 0.35)
		tops.append(dock + Vector3.UP * HOOK)
		for hand: float in [-1.0, 1.0]:
			var low := foot + side * hand
			wood.beam(&"timber", low + Vector3.DOWN * 0.4, low + arm, 0.24, 0.24)
			wood.beam(&"timber", low + arm, dock + side * hand * 0.4 + arm, 0.18, 0.2)
			wood.beam(&"timber", low + Vector3.UP * 2.3, low.lerp(dock, 0.6) + arm, 0.13, 0.13)
		wood.beam(&"timber", foot - side + arm, foot + side + arm, 0.2, 0.24)
		wood.beam(&"timber", dock - side * 0.5 + arm, dock + side * 0.5 + arm, 0.18, 0.2)
		wood.beam(&"timber", tops[i], dock + arm, 0.3, 0.3)
	wood.rope(tops[0], tops[1], 0.0, 0.08, 1)
	add_child(paint(wood, SIGHT))


func _build_basket() -> void:
	var wood := PlankMesh.new("basket")
	for i in 4:
		var x := (i - 1.5) * HALF / 2
		wood.beam(&"deck_market", Vector3(x, 0, -HALF), Vector3(x, 0, HALF), 0.4, 0.1)
	var corners: Array[Vector3] = [
		Vector3(-HALF, 0, -HALF),
		Vector3(HALF, 0, -HALF),
		Vector3(HALF, 0, HALF),
		Vector3(-HALF, 0, HALF)
	]
	for i in 4:
		var here := corners[i]
		var next := corners[(i + 1) % 4]
		wood.beam(&"timber", here + Vector3.DOWN * 0.08, here + Vector3.UP * 1.0, 0.12, 0.12)
		for high: float in [0.22, 0.45, 0.68]:
			wood.beam(&"rope", here + Vector3.UP * high, next + Vector3.UP * high, 0.05, 0.17)
		wood.beam(&"timber", here + Vector3.UP * 0.92, next + Vector3.UP * 0.92, 0.12, 0.09)
		wood.rope(here + Vector3.UP, Vector3.UP * (HOOK - 0.15), 0.0, 0.05, 1)
	wood.box(&"timber", Vector3.UP * HOOK, Basis.from_scale(Vector3(0.24, 0.34, 0.24)))
	_basket = paint(wood, SIGHT)
	_basket.position = line.docks[0]
	add_child(_basket)
