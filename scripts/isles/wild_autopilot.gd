class_name WildAutopilot
extends DragonAutopilot
## Decyduje za dzikiego smoka: krąży nad wyspą, śpi, pije ze stawu i siada na skałach.
## Przy kimś, kto podchodzi spokojnie, zostaje na ziemi.

enum Mood { SLEEP, DRINK, SIT, FLY }

const WAKE_DISTANCE := 11.0
const STAY_DISTANCE := 24.0  # bliżej kogoś na ziemi smok nie odlatuje
const LONGEST_STAY := 150.0
const REST_TIME := Vector2(40, 80)
const FLIGHT_TIME := Vector2(22, 42)
const SCARED_TIME := 14.0
const RISE := 9.0  # tyle metrów wznosi się prosto w górę, zanim poleci
## Zajęcia na ziemi; między nimi smok zawsze trochę lata.
const PLAN: Array[Mood] = [Mood.SLEEP, Mood.DRINK, Mood.SIT]

var colony: DragonColony
var mood := Mood.FLY
## Miejsce, na którym smok siedzi albo do którego leci. Inne smoki go nie zajmą.
var goal: Vector3

var _step: int = 0
var _left: float = 0.0
var _rested: float = 0.0
var _is_landing: bool = false
var _is_rising: bool = false
var _look_at: Vector3


## Zaczyna dzień od kolejnego punktu planu, żeby smoki nie robiły wszystkiego razem.
func start(index: int) -> void:
	is_active = true
	_dragon.taming.scared.connect(_flee)
	_step = index % PLAN.size()
	mood = PLAN[index] if index < PLAN.size() else Mood.FLY
	if mood == Mood.FLY:
		_dragon.start_flying_at(colony.flight_point(_dragon, 0.0), colony.global_position)
		_begin_flight(randf_range(FLIGHT_TIME.x, FLIGHT_TIME.y))
	else:
		_pick_goal()
		_dragon.global_position = goal + Vector3.UP * 0.3
		_dragon.rotation.y = randf() * TAU
		_begin_rest()


## Smok, którego gracz właśnie zostawił, czeka tam, gdzie stał, albo wraca na wyspę.
func move_in(was_flying: bool) -> void:
	is_active = true
	if colony.isle.carries(_dragon.global_position) and not was_flying:
		mood = Mood.SIT
		goal = _dragon.global_position
		_begin_rest()
		return
	mood = Mood.FLY
	if not colony.is_over_isle(_dragon.global_position):
		_dragon.global_position = colony.flight_point(_dragon, 0.0)
	_dragon.start_flying_at(_dragon.global_position, colony.global_position)
	_begin_flight(FLIGHT_TIME.x)


## Dzikim smokiem nikt nie steruje i nikt go nie woła.
func cancel() -> void:
	pass


func is_settled() -> bool:
	return is_active and mood != Mood.FLY and not _dragon.is_flying()


func steer(delta: float) -> void:
	_left -= delta
	_time += delta
	move = Vector2.ZERO
	climb = 0.0
	_watch_runners()
	if _dragon.is_flying():
		_fly()
	elif _is_landing:
		_is_landing = false
		_begin_rest()
	elif mood == Mood.FLY:
		climb = 1.0
	else:
		_rest(delta)


func _fly() -> void:
	move = Vector2(0.0, 1.0)
	if _is_rising:
		climb = 1.0
		var floor_height := _ground(_dragon.global_position)
		_is_rising = _dragon.global_position.y < floor_height + RISE
	elif _is_landing:
		_glide()
		if _time > TIME_LIMIT:  # coś stanęło na drodze, więc próbuje gdzie indziej
			_pick_goal()
			_time = 0.0
	elif _left <= 0.0 or mood != Mood.FLY:
		if mood == Mood.FLY:
			_step = (_step + 1) % PLAN.size()
			mood = PLAN[_step]
		_pick_goal()
		_is_landing = true
		_time = 0.0
	else:
		_steer_to(colony.flight_point(_dragon, 0.45), 0.0)


func _rest(delta: float) -> void:
	_rested += delta
	var guest := _nearest_guest()
	var gap := guest.global_position.distance_to(_dragon.global_position) if guest else INF
	var is_awake := gap < WAKE_DISTANCE
	_dragon.model.resting = mood == Mood.SLEEP and not is_awake
	_dragon.model.drinking = mood == Mood.DRINK and not is_awake
	if is_awake:
		_turn_to(guest.global_position)
	elif mood == Mood.DRINK:
		_turn_to(_look_at)
	var is_held := gap < STAY_DISTANCE and _rested < LONGEST_STAY
	if _left <= 0.0 and not is_held:
		_begin_flight(randf_range(FLIGHT_TIME.x, FLIGHT_TIME.y))


func _begin_rest() -> void:
	_left = randf_range(REST_TIME.x, REST_TIME.y)
	_rested = 0.0
	_is_landing = false
	_look_at = colony.pond()


func _begin_flight(seconds: float) -> void:
	mood = Mood.FLY
	_left = seconds
	_is_rising = not _dragon.is_flying()
	_is_landing = false
	_dragon.model.resting = false
	_dragon.model.drinking = false


## Spłoszony odlatuje, a potem wraca do kolejnego zajęcia.
func _flee() -> void:
	_begin_flight(SCARED_TIME)


func _pick_goal() -> void:
	goal = colony.free_spot(mood, _dragon)
	_spot = goal


## Kto biegnie za blisko nieufnego smoka, ten go płoszy.
func _watch_runners() -> void:
	if _dragon.is_flying() or _dragon.taming.is_tame() or _dragon.taming.is_scared():
		return
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var gap := rider.global_position.distance_to(_dragon.global_position)
		if rider.is_sprinting and gap < _dragon.taming.scare_distance:
			_dragon.taming.scare()


func _nearest_guest() -> Rider:
	var best: Rider = null
	var best_gap := INF
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var gap := rider.global_position.distance_to(_dragon.global_position)
		if rider.playing and rider.mount == null and gap < best_gap:
			best_gap = gap
			best = rider
	return best


func _turn_to(point: Vector3) -> void:
	var angle := _angle_to(point)
	move.x = clampf(angle * 1.5, -0.7, 0.7) if absf(angle) > 0.12 else 0.0


func _steer_to(point: Vector3, push: float) -> void:
	move = Vector2(clampf(_angle_to(point) * 2.0, -1.0, 1.0), push)
	climb = clampf((point.y - _dragon.global_position.y) / 7.0, -0.7, 1.0)


## Pod górę i między drzewa schodzi stromo, bo wyspa jest mała.
func _approach_height(gap: float) -> float:
	return _spot.y + clampf(gap * 0.8, 2.5, 26.0)


func _ground(point: Vector3) -> float:
	return colony.isle.ground_at(point)
