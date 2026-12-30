class_name Raid
extends Node3D
## Kapitan piratów: goni łódki i nisko lecące smoki i strzela, a po trzech trafieniach ucieka.

## Kula trafiła gracza i zabrała mu tyle monet.
signal robbed(rider: Rider, coins: int)
## Smok gracza trafił statek; hits mówi, który to raz.
signal wounded(rider: Rider, hits: int)
## Gracz wyleciał za burtę.
signal thrown(rider: Rider)

enum Mood { CALM, CHASE, FLEE }

const SIGHT := 120.0  # z tak daleka zaczyna gonić
const LOST := 175.0  # a tak daleki cel przestaje widzieć
const PATIENCE := 60.0  # tyle sekund goni
const REST := 75.0  # tyle czeka, zanim znów kogoś zaczepi
const DOUBT := 3.0  # tyle sekund cel musi być przy brzegu, żeby odpuścił
const LOW := 26.0  # wyżej lecącego smoka armaty nie sięgają
const BROADSIDE := 34.0  # w takiej odległości płynie bokiem do celu
const RANGE := Vector2(9.0, 78.0)
const LOAD := 5.0  # sekund między strzałami
const HURT_PAUSE := 1.5  # jeden długi oddech smoka to nie trzy trafienia
const HITS := 3
const MEMORY := 45.0  # po tylu spokojnych sekundach zapomina o trafieniach
const FLEE := 180.0
const HASTE := 1.35  # tyle razy szybciej ucieka
const BOARDING := 4.0  # tyle sekund obcy może stać na pokładzie
const LOOT := Vector2i(5, 10)
const TREASURE := 40
const GUNS: Array[Vector3] = [
	Vector3(3.9, 2.7, 1.7), Vector3(3.9, 2.7, -0.7), Vector3(3.9, 2.7, -3.1)
]
const BOW := Vector3(0, 4.9, -9.6)
const SHOUTS: Dictionary[StringName, Array] = {
	chase = ["Łódka na horyzoncie! Za nimi!", "Cała naprzód! Złoto ucieka!"],
	dragon = ["Smok! Zestrzelić mu skarpetki!", "Nisko lecisz, jaszczurko!"],
	fire = ["Ognia!", "Pal!", "Armaty, ognia!"],
	hit = ["Trafiony! Dawać monety!", "Ha! Prosto w kieszeń!"],
	lost = ["Eee, i tak mieli mało monet.", "Za płytko! Zawracamy!"],
	hurt = ["Au! Gorące!", "Kapitanie, dymi mi się broda!"],
	flee = ["Odwrót! Zostawcie skrzynię!", "Mamo! Smok nas bije!"],
	throw = ["Za burtę z nim!", "Miłej kąpieli!"],
}

var mood := Mood.CALM
var prey: Rider
var hits: int = 0
## Monety zabrane graczom; wrócą w skrzyni.
var loot: int = 0

var _ship: Ship
var _chart: SeaChart
var _left: float = 0.0  # koniec pogoni albo ucieczki
var _sulk: float = 6.0
var _load: float = 0.0
var _hurt: float = 0.0
var _memory: float = 0.0
var _doubt: float = 0.0
var _detour := Vector3.INF
var _next_look: float = 0.0
var _boarding: Dictionary[Rider, float] = {}
var _bow_gun: MeshInstance3D


func _init(ship: Ship, chart: SeaChart) -> void:
	_ship = ship
	_chart = chart


func _ready() -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 0.15
	tube.bottom_radius = 0.22
	tube.height = 1.5
	tube.radial_segments = 8
	tube.rings = 1
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("2b2d33")
	iron.roughness = 0.5
	tube.material = iron
	_bow_gun = MeshInstance3D.new()
	_bow_gun.mesh = tube
	_bow_gun.position = BOW
	_bow_gun.rotation.x = -PI / 2
	_bow_gun.visibility_range_end = ShipModel.NEAR
	add_child(_bow_gun)


## Wywołuje to statek w każdym kroku, zanim popłynie.
func think(delta: float) -> void:
	_sulk = maxf(_sulk - delta, 0.0)
	_load = maxf(_load - delta, 0.0)
	_hurt = maxf(_hurt - delta, 0.0)
	_left = maxf(_left - delta, 0.0)
	_memory = maxf(_memory - delta, 0.0)
	if _memory == 0.0:
		hits = 0
	match mood:
		Mood.CALM:
			if _sulk == 0.0 and _ship.is_lively:
				var found := _find_prey()
				if found:
					chase(found)
		Mood.CHASE:
			_follow(delta)
		Mood.FLEE:
			if _left == 0.0:
				_calm_down(REST)
	_mind_guests(delta)


func chase(rider: Rider) -> void:
	mood = Mood.CHASE
	prey = rider
	_left = PATIENCE
	_doubt = 0.0
	_load = 3.0
	_next_look = 0.0
	_shout(&"dragon" if rider.mount else &"chase", rider.global_position)


## Punkt, do którego statek ma teraz płynąć, albo INF, gdy trzyma się swojej trasy.
func course() -> Vector3:
	if mood != Mood.CHASE:
		return Vector3.INF
	var here := _ship.global_position * Vector3(1, 0, 1)
	var goal := prey.global_position * Vector3(1, 0, 1)
	var way := goal - here
	if way.length() < BROADSIDE + 8.0:
		var ahead := -_ship.global_basis.z
		var beside := way.normalized().rotated(Vector3.UP, PI / 2)
		beside *= 1.0 if beside.dot(ahead) >= 0.0 else -1.0
		goal = here + beside * 30.0 + way.normalized() * (way.length() - BROADSIDE)
	if _chart.is_clear(here, goal):
		_detour = Vector3.INF
		return goal
	if _next_look <= 0.0:  # szukanie drogi kosztuje, więc robi to co dwie sekundy
		_next_look = 2.0
		var path := _chart.way(here, prey.global_position)
		_detour = path[0] if not path.is_empty() else Vector3.INF
	return _detour if _detour != Vector3.INF else here - _ship.global_basis.z * 5.0


## Gracz trafił w statek: mocą smoka albo kulą z latającej łódki.
func burn(by: Rider) -> void:
	if by == null or mood == Mood.FLEE or _hurt > 0.0:
		return
	_hurt = HURT_PAUSE
	hits += 1
	_memory = MEMORY
	wounded.emit(by, hits)
	DustBurst.at(_ship, _ship.to_global(Vector3(0, 4.0, 1.0)), 2.2, Color("ff9a3c"))
	if hits >= HITS:
		_flee()
		return
	_shout(&"hurt", by.global_position)
	if mood == Mood.CALM:
		chase(by)


func _follow(delta: float) -> void:
	_next_look -= delta
	_doubt = 0.0 if _is_fair(prey, LOST) else _doubt + delta
	if _left == 0.0 or _doubt > DOUBT:
		_shout(&"lost", prey.global_position)
		_calm_down(REST)
		return
	_aim_bow()
	if _load == 0.0 and _doubt == 0.0:
		_fire()


func _flee() -> void:
	mood = Mood.FLEE
	_left = FLEE
	FloatingChest.drop(_ship, TREASURE + loot)
	loot = 0
	_memory = 0.0
	_shout(&"flee", _ship.global_position)
	var far := 0
	for i in _ship.stops.size():
		if _gap(_ship.stops[i]) > _gap(_ship.stops[far]):
			far = i
	_ship.haste = HASTE
	_ship.change_course(far)
	prey = null


func _calm_down(rest: float) -> void:
	mood = Mood.CALM
	prey = null
	_sulk = rest
	_ship.haste = 1.0
	_ship.change_course(-1)


func _find_prey() -> Rider:
	var best: Rider = null
	var best_gap := SIGHT
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if _is_fair(rider, best_gap):
			best = rider
			best_gap = _gap(rider.global_position)
	return best


## Czy wolno go gonić: płynie łódką albo nisko leci, i to na głębokiej wodzie.
func _is_fair(rider: Rider, reach: float) -> bool:
	if not rider.playing or rider.fighter.is_underground() or _gap(rider.global_position) > reach:
		return false
	if rider.global_position.y > LOW:
		return false
	var is_flying := rider.mount and rider.mount.is_flying()
	return (rider.sailor.boat or is_flying) and _chart.is_open(rider.global_position)


func _aim_bow() -> void:
	var local := _ship.to_local(prey.global_position) - BOW
	if local.z < 0.0:
		var turn := clampf(atan2(-local.x, -local.z), -1.1, 1.1)
		_bow_gun.rotation.y = lerp_angle(_bow_gun.rotation.y, turn, 0.05)


func _fire() -> void:
	var muzzle := _muzzle(_ship.to_local(prey.global_position))
	var gap := _gap(prey.global_position)
	if muzzle == Vector3.INF or gap < RANGE.x or gap > RANGE.y:
		_load = 0.4
		return
	_load = LOAD
	# Celuje tam, gdzie cel dopłynie, jeśli nie skręci. Dlatego skręt ratuje.
	var body: CharacterBody3D = prey.sailor.boat if prey.sailor.boat else prey.mount
	var point := body.global_position + body.velocity * Vector3(1, 0, 1) * Cannonball.WARNING
	var miss := Vector2.from_angle(randf() * TAU) * randf_range(0.0, 2.6)
	point += Vector3(miss.x, 0, miss.y)
	var ball := Cannonball.fire(_ship, muzzle, point)
	ball.landed.connect(_on_landed)
	_shout(&"fire", prey.global_position)


## Armata, która widzi cel. Za rufą nie ma żadnej, więc tam jest bezpiecznie.
func _muzzle(local: Vector3) -> Vector3:
	if absf(local.x) > absf(local.z) * 0.55:
		return GUNS.pick_random() * Vector3(signf(local.x), 1, 1)
	return BOW + Vector3(0, 0, -0.9) if local.z < 0.0 else Vector3.INF


func _on_landed(point: Vector3) -> void:
	var is_hit := false
	for boat: Boat in get_tree().get_nodes_in_group("boat"):
		if not boat.crew.is_empty() and boat.gap_to(point) < Cannonball.RADIUS:
			boat.jolt()
			for rider in boat.crew:
				_rob(rider)
			is_hit = true
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing and rider.mount and rider.mount.is_flying():
			var middle := rider.mount.global_position
			if middle.distance_to(point) < Cannonball.RADIUS + 1.5:
				rider.mount.speed *= 0.5
				rider.mount.effects.apply(&"fire", 1.5, true)
				_rob(rider)
				is_hit = true
	if is_hit:
		_shout(&"hit", point)


func _rob(rider: Rider) -> void:
	if rider.magic.is_shielded():
		return
	var coins := mini(randi_range(LOOT.x, LOOT.y), rider.profile.bag.coins)
	rider.profile.bag.coins -= coins
	loot += coins
	robbed.emit(rider, coins)


## Obcego na pokładzie wyrzucają za burtę. Smoków się boją, a uciekając, mają co innego na głowie.
func _mind_guests(delta: float) -> void:
	for rider: Rider in _boarding.keys():
		if rider not in _ship.guests:
			_boarding.erase(rider)
	if mood == Mood.FLEE:
		_boarding.clear()
		return
	for rider in _ship.guests:
		if rider.mount:
			continue
		_boarding[rider] = _boarding.get(rider, 0.0) + delta
		if _boarding[rider] > BOARDING:
			_boarding.erase(rider)
			_throw(rider)


func _throw(rider: Rider) -> void:
	var local := _ship.to_local(rider.global_position)
	var side := signf(local.x) if local.x != 0.0 else 1.0
	_shout(&"throw", rider.global_position)
	rider.global_position = _ship.to_global(
		Vector3(side * (_ship.kind.half_width + 2.2), 3.4, clampf(local.z, -7.0, 7.0))
	)
	rider.velocity = _ship.global_basis.x * side * 5.0 + Vector3.UP * 4.0
	rider.reset_physics_interpolation()
	thrown.emit(rider)


func _shout(what: StringName, point: Vector3) -> void:
	_ship.crew.speak(SHOUTS[what], point)


func _gap(point: Vector3) -> float:
	var way := point - _ship.global_position
	return Vector2(way.x, way.z).length()
