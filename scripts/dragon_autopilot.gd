class_name DragonAutopilot
extends Node
## Prowadzi smoka bez jeźdźca do miejsca, w którym stoi gracz, i ląduje obok niego.

signal arrived

## Dalej niż tyle metrów smok nie leci całej drogi, tylko nadlatuje z pobliża.
const FAR := 260.0
const ENTRY_DISTANCE := 150.0
const ENTRY_HEIGHT := 45.0
const LANDING_DISTANCE := 4.4
const CLEARANCE := 13.0  # zapas nad terenem w trakcie lotu
const TIME_LIMIT := 45.0

var is_active: bool = false
## Co smok ma teraz zrobić; te same znaczenia co klawisze gracza.
var move: Vector2 = Vector2.ZERO
var climb: float = 0.0

var _rider: Rider
var _spot: Vector3
var _time: float = 0.0

@onready var _dragon: Dragon = get_parent()


func call_to(rider: Rider) -> void:
	_rider = rider
	_time = 0.0
	_spot = _find_landing_spot()
	is_active = true
	if _flat_distance(_spot) > FAR:
		_fly_in_from_nearby()


func cancel() -> void:
	is_active = false


func distance() -> float:
	return _dragon.global_position.distance_to(_rider.global_position) if _rider else 0.0


## Wylicza ruch na ten krok. Smok wywołuje to tylko wtedy, gdy nikt na nim nie siedzi.
func steer(delta: float) -> void:
	_time += delta
	# Gracz mógł odejść, więc smok poprawia miejsce lądowania, dopóki jest w locie.
	if _spot.distance_to(_rider.global_position) > 14.0:
		_spot = _find_landing_spot()
	if _time > TIME_LIMIT:
		_dragon.global_position = _spot + Vector3.UP * 1.0
		_finish()
		return
	var gap := _flat_distance(_spot)
	if not _dragon.is_flying():
		move = Vector2.ZERO
		climb = 1.0
		if gap < 6.0:
			_finish()
		return

	var way := _spot - _dragon.global_position
	var ahead := _dragon.forward()
	var angle := Vector2(ahead.x, ahead.z).angle_to(Vector2(way.x, way.z))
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
	var height := _spot.y + clampf(gap * 0.35, 2.5, 26.0)
	if gap > 25.0:
		height = maxf(height, _highest_ground_ahead(gap) + CLEARANCE)
	climb = clampf((height - _dragon.global_position.y) / 6.0, -0.8, 1.0)
	if _dragon.is_on_wall():
		climb = 1.0


func _finish() -> void:
	is_active = false
	move = Vector2.ZERO
	climb = 0.0
	arrived.emit()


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
