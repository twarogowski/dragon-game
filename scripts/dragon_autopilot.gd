class_name DragonAutopilot
extends Node
## Prowadzi smoka bez jeźdźca do miejsca, w którym stoi gracz, i ląduje obok niego.

signal arrived
## Smok złapał spadającego gracza i już go niesie.
signal caught

## Dalej niż tyle metrów smok nie leci całej drogi, tylko nadlatuje z pobliża.
const FAR := 260.0
const ENTRY_DISTANCE := 150.0
const ENTRY_HEIGHT := 45.0
const LANDING_DISTANCE := 4.4
const CLEARANCE := 13.0  # zapas nad terenem w trakcie lotu
const TIME_LIMIT := 45.0
const CATCH_TIME := 0.85  # tyle sekund smok pikuje po spadającego
const CATCH_FROM := Vector3(0, -7, 30)  # stąd nadlatuje: z dołu i z tyłu
## Miejsca na pomoście miasta, licząc od jego środka: najpierw krąg ze smoczą łapą.
const PIER_SPOTS: Array[float] = [0.0, -8.5, 8.5]
const PIER_ENTRY := Vector3(90, 26, 40)  # nadlot od zewnętrznej strony miasta

var is_active: bool = false
## Co smok ma teraz zrobić; te same znaczenia co klawisze gracza.
var move: Vector2 = Vector2.ZERO
var climb: float = 0.0
var is_catching: bool = false

var _rider: Rider
var _spot: Vector3
var _time: float = 0.0
var _city: SkyCity  # miasto, na którym smok ma wylądować, albo null
var _catch_turn: float = 0.0
var _catch_lift: float = 0.0

@onready var _dragon: Dragon = get_parent()


## Czy smok siedzi na wyspie, która się nie rusza, i nigdzie się nie wybiera.
func is_settled() -> bool:
	return false


func call_to(rider: Rider) -> void:
	_rider = rider
	_time = 0.0
	is_active = true
	_choose_spot()
	if _city:
		if _city.carries(_dragon.global_position) and _flat_distance(_spot) < 6.0:
			_finish()  # już czeka na właściwym pomoście
		else:
			_fly_in_to_pier()
	elif _flat_distance(_spot) > FAR or _is_below_isle():
		_fly_in_from_nearby()


func cancel() -> void:
	is_active = false
	is_catching = false


## Pikuje po gracza i zabiera go na grzbiet: spadającego z miasta lub podniebnej wyspy
## albo stojącego na statku.
func catch(rider: Rider, city: Node3D) -> void:
	_rider = rider
	_time = 0.0
	_city = null
	is_active = true
	is_catching = true
	_catch_lift = -1.2
	if city:
		_catch_turn = _free_way(rider.global_position, city)
	else:  # nad burtą, w bok od masztów
		var ship := Ship.under(get_tree(), rider.global_position)
		var side := 1.0 if ship.to_local(rider.global_position).x > 0.0 else -1.0
		_catch_turn = ship.global_rotation.y - side * PI / 2
		_catch_lift = 2.4
	_dragon.start_flying_at(_catch_place(0.0), rider.global_position)
	_dragon.rotation.y = _catch_turn
	_dragon.reset_physics_interpolation()


func distance() -> float:
	return _dragon.global_position.distance_to(_rider.global_position) if _rider else 0.0


## Wylicza ruch na ten krok. Smok wywołuje to tylko wtedy, gdy nikt na nim nie siedzi.
func steer(delta: float) -> void:
	_time += delta
	if is_catching:
		_swoop()
		return
	if _city:  # leci razem z miastem, więc lądowanie wygląda tak jak na ziemi
		_spot += _city.drift
		if _dragon.is_flying():
			_dragon.global_position += _city.drift
	# Gracz mógł odejść, więc smok poprawia miejsce lądowania, dopóki jest w locie.
	if _city != _city_of_rider():
		call_to(_rider)
	elif _city == null and _spot.distance_to(_rider.global_position) > 14.0:
		_spot = _find_landing_spot()
	if _time > TIME_LIMIT:
		_dragon.global_position = _spot + Vector3.UP * 1.0
		_finish()
		return
	if not _dragon.is_flying():
		move = Vector2.ZERO
		climb = 1.0
		if _flat_distance(_spot) < 6.0:
			_finish()
		return
	_glide()


## Leci do wybranego miejsca, zwalnia nad nim i siada.
func _glide() -> void:
	var gap := _flat_distance(_spot)
	var angle := _angle_to(_spot)
	var turn := clampf(angle * 2.2, -1.0, 1.0)
	if gap < 3.5:  # nad celem: zawisa i siada
		move = Vector2(0.0, 1.0)
		climb = -0.7
		return
	# Z daleka leci pełną prędkością, a przy celu zwalnia, żeby go nie minąć.
	var push := clampf(remap(gap, 14.0, 60.0, 0.55, -1.0), -1.0, 0.72)
	if absf(angle) > 0.9:
		push = maxf(push, 0.6)
	move = Vector2(turn, push)
	var height := _approach_height(gap)
	if gap > 25.0 and _city == null:
		height = maxf(height, _highest_ground_ahead(gap) + CLEARANCE)
	climb = clampf((height - _dragon.global_position.y) / 6.0, -0.8, 1.0)
	if _dragon.is_on_wall():
		climb = 1.0


func _approach_height(gap: float) -> float:
	return _spot.y + clampf(gap * 0.35, 2.5, 26.0)


## O ile radianów trzeba skręcić w prawo, żeby patrzeć na punkt.
func _angle_to(point: Vector3) -> float:
	var way := point - _dragon.global_position
	var ahead := _dragon.forward()
	return Vector2(ahead.x, ahead.z).angle_to(Vector2(way.x, way.z))


func _finish() -> void:
	is_active = false
	move = Vector2.ZERO
	climb = 0.0
	arrived.emit()


## Leci po łuku prosto pod spadającego; przy końcu siedzi on już na grzbiecie.
func _swoop() -> void:
	var part := minf(_time / CATCH_TIME, 1.0)
	_dragon.global_position = _catch_place(part)
	_dragon.rotation.y = _catch_turn
	move = Vector2(0.0, -1.0)
	climb = 0.0
	if part < 1.0:
		return
	is_active = false
	is_catching = false
	_dragon.velocity = _dragon.forward() * _dragon.flight.max_speed
	_rider.mount_up()
	caught.emit()


func _catch_place(part: float) -> Vector3:
	var away := CATCH_FROM.rotated(Vector3.UP, _catch_turn) * (1.0 - smoothstep(0.0, 1.0, part))
	if _catch_lift > 0.0:
		away.y = absf(away.y)  # znad statku, a nie spod wody
	return _rider.global_position + away + Vector3.UP * _catch_lift


## Kierunek lotu, w którym najmniej platform stoi na drodze, najlepiej od środka miasta.
func _free_way(point: Vector3, city: Node3D) -> float:
	var out := (point - city.global_position) * Vector3(1, 0, 1)
	var best := 0.0
	var best_score := INF
	for i in 16:
		var turn := i * TAU / 16
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn)
		var score := -way.dot(out.normalized())
		for step in range(-30, 70, 5):
			if city.ground_at(point + way * step) > -INF:
				score += 1.0
		if score < best_score:
			best_score = score
			best = turn
	return best


## Smok spod podniebnej wyspy uderzałby w jej spód, więc nadlatuje z góry.
func _is_below_isle() -> bool:
	return (
		SkyIsle.under(get_tree(), _rider.global_position) != null
		and _dragon.global_position.y < _rider.global_position.y - 12.0
	)


func _city_of_rider() -> SkyCity:
	var city := SkyCity.of(get_tree())
	return city if city and city.carries(_rider.global_position) else null


func _choose_spot() -> void:
	_city = _city_of_rider()
	_spot = _find_pier_spot() if _city else _find_landing_spot()


## Najbliższe wolne miejsce na pomoście: między balonami i linami smok by się nie zmieścił.
func _find_pier_spot() -> Vector3:
	var best := Vector3.ZERO
	var best_score := INF
	for id: StringName in [&"pier_west", &"pier_east"]:
		for i in PIER_SPOTS.size():
			var local := _city.layout.decks[id].at + Vector3.RIGHT * PIER_SPOTS[i]
			var spot := _city.global_position + local
			var score := spot.distance_to(_rider.global_position) + i * 12.0
			for body: Node3D in get_tree().get_nodes_in_group("power_target"):
				var near := body.global_position.distance_to(spot)
				if body != _dragon and near < 5.0:
					score += 500.0
			if score < best_score:
				best_score = score
				best = spot
	return best


func _fly_in_to_pier() -> void:
	var side := signf(_spot.x - _city.global_position.x - _city.layout.decks[&"harbour"].at.x)
	_dragon.start_flying_at(_spot + PIER_ENTRY * Vector3(side, 1, 1), _spot)


func _flat_distance(point: Vector3) -> float:
	var way := point - _dragon.global_position
	return Vector2(way.x, way.z).length()


func _highest_ground_ahead(gap: float) -> float:
	var top := -INF
	var way := (_spot - _dragon.global_position) * Vector3(1, 0, 1)
	for step: float in [0.0, 12.0, 25.0, 40.0, 60.0, 85.0]:
		if step > gap:
			break
		top = maxf(top, _ground(_dragon.global_position + way.normalized() * step))
		top = maxf(top, _ground(_dragon.global_position + _dragon.forward() * step))
	return top


func _ground(point: Vector3) -> float:
	var sky := SkyIsle.under(get_tree(), _rider.global_position)
	if sky:  # za krawędzią wyspy nie ma gdzie usiąść
		return sky.ground_at(point)
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(point):
			return maxf(isle.height_at(point), -0.7)
	return -0.7


## Najrówniejsze wolne miejsce obok gracza: bez domów, drzew i głębokiej wody.
func _find_landing_spot() -> Vector3:
	var middle := _rider.global_position
	var best := middle + _rider.global_basis.x * LANDING_DISTANCE
	var best_score := INF
	for ring: float in [LANDING_DISTANCE, 8.0, 12.0]:
		for i in 12:
			var turn := i * TAU / 12
			var spot := middle + Vector3(cos(turn), 0, sin(turn)) * ring
			spot.y = _ground(spot)
			var score := absf(spot.y - middle.y) * 0.6 + ring * 0.35
			for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				score += absf(_ground(spot + side * 2.0) - spot.y)
			if spot.y < 0.2:
				score += 4.0
			if score < best_score and _is_free(spot):
				best_score = score
				best = spot
	return best


func _is_free(spot: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = spot + Vector3.UP * 3.2
	query.collision_mask = 1 | Island.TREE_LAYER
	query.exclude = [_dragon.get_rid(), _rider.get_rid()]
	return _dragon.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Bardzo daleki smok pojawia się za plecami gracza, wysoko, i stamtąd nadlatuje.
func _fly_in_from_nearby() -> void:
	var way := (_dragon.global_position - _rider.global_position) * Vector3(1, 0, 1)
	var entry := _rider.global_position + way.normalized() * ENTRY_DISTANCE
	entry.y = maxf(_ground(entry), _rider.global_position.y) + ENTRY_HEIGHT
	_dragon.start_flying_at(entry, _spot)
