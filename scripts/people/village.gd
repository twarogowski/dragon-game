class_name Village
extends Node3D
## Wioska: stawia domy wokół ogniska, zaludnia je i pilnuje bójek.

signal brawl_started(one: Villager, two: Villager)

const WAKE_DISTANCE := 190.0
const LEASH := 75.0  # dalej od ogniska wikingowie nie gonią

@export var culture: Culture
@export var island: Island
## Środek wioski na mapie wyspy; zero oznacza równinę wyspy.
@export var center: Vector2 = Vector2.ZERO
@export_range(0, 40) var people: int = 8
@export_range(0, 12) var houses: int = 5
@export_range(5, 60) var radius: float = 24.0
## Co ile sekund wrogi lud bije się między sobą (najkrócej i najdłużej).
@export var brawl_pause: Vector2 = Vector2(50, 75)

var villagers: Array[Villager] = []

var _blocks: Array[Vector3] = []  # x i y to miejsce, z to promień
var _next_brawl: float = 0.0
var _check: float = 0.0


func _ready() -> void:
	var middle := (
		center if center != Vector2.ZERO else Vector2(island.shape.meadow.x, island.shape.meadow.y)
	)
	global_position = island.global_position + Vector3(middle.x, 0, middle.y)
	global_position.y = island.height_at(global_position)
	_next_brawl = randf_range(brawl_pause.x, brawl_pause.y)
	_build_fire()
	_build_houses()
	_build_boat()
	for i in people:
		var person := Villager.new()
		person.name = "Person%d" % (i + 1)
		person.setup(self, i)
		add_child(person)
		person.global_position = random_place()
		person.rotation.y = randf() * TAU
		villagers.append(person)


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		var near := near_rider(global_position, WAKE_DISTANCE, true) != null
		for person in villagers:
			person.awake = near
	if not culture.hostile or villagers.is_empty() or not villagers[0].awake:
		return
	_next_brawl -= delta
	if _next_brawl <= 0.0:
		_next_brawl = randf_range(brawl_pause.x, brawl_pause.y)
		start_brawl()


## Dwóch najbliższych sobie, wolnych wikingów zaczyna bójkę.
func start_brawl() -> bool:
	var best: Array[Villager] = []
	var best_gap := INF
	for one in villagers:
		for two in villagers:
			if one == two or not _is_free(one) or not _is_free(two):
				continue
			var gap := one.global_position.distance_to(two.global_position)
			if gap < best_gap:
				best_gap = gap
				best = [one, two]
	if best.is_empty():
		return false
	best[0].start_brawl(best[1])
	best[1].start_brawl(best[0])
	best[0].say("Oddawaj mój miód!")
	best[1].say("Sam oddawaj!")
	brawl_started.emit(best[0], best[1])
	return true


func fire_position() -> Vector3:
	return global_position


func place_by_fire() -> Vector3:
	var turn := randf() * TAU
	return _on_ground(global_position + Vector3(cos(turn), 0, sin(turn)) * randf_range(3.0, 4.6))


func _on_ground(spot: Vector3) -> Vector3:
	return Vector3(spot.x, island.height_at(spot), spot.z)


func random_place() -> Vector3:
	for attempt in 12:
		var turn := randf() * TAU
		var spot := (
			global_position + Vector3(cos(turn), 0, sin(turn)) * randf_range(4.0, radius * 0.95)
		)
		if island.height_at(spot) > 0.8:
			return _on_ground(spot)
	return place_by_fire()


## Wypycha punkt poza domy, żeby nikt nie wchodził w ściany.
func push_out(point: Vector3) -> Vector3:
	for block in _blocks:
		var away := Vector2(point.x - block.x, point.z - block.y)
		if away.length() < block.z:
			var edge := (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * block.z
			return Vector3(block.x + edge.x, point.y, block.y + edge.y)
	return point


func near_rider(point: Vector3, distance: float, even_mounted := false) -> Rider:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.mount and not even_mounted:
			continue
		if rider.global_position.distance_to(point) < distance:
			return rider
	return null


func near_dragon(point: Vector3, distance: float) -> Dragon:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.mount and rider.mount.global_position.distance_to(point) < distance:
			return rider.mount
	return null


func near_enemy(person: Villager, distance: float) -> Villager:
	for other in _strangers(person):
		var foe := other as Villager
		if foe and foe.culture.hostile and foe.state != Villager.State.DOWN:
			if foe.global_position.distance_to(person.global_position) < distance:
				return foe
	return null


## Najbliższy obcy, którego można zaatakować: gracz bez smoka albo ktoś z innego ludu.
func find_victim(person: Villager) -> Node3D:
	var best: Node3D = null
	var best_gap := Villager.SIGHT
	for other in _strangers(person):
		if not other.can_be_hit() or other.global_position.distance_to(global_position) > LEASH:
			continue
		var gap: float = other.global_position.distance_to(person.global_position)
		if gap < best_gap:
			best_gap = gap
			best = other
	return best


func _strangers(person: Villager) -> Array[Node]:
	return get_tree().get_nodes_in_group("person").filter(
		func(other: Node) -> bool: return not other is Villager or other.culture != person.culture
	)


func _is_free(person: Villager) -> bool:
	return person.state in [Villager.State.WANDER, Villager.State.PARTY] and person.can_be_hit()


func _build_fire() -> void:
	var fire: Node3D = preload("res://scenes/campfire.tscn").instantiate()
	add_child(fire)
	_blocks.append(Vector3(global_position.x, global_position.z, 1.7))


func _build_houses() -> void:
	for i in houses:
		var turn := (i + 0.5) * TAU / houses
		var spot := global_position + Vector3(cos(turn), 0, sin(turn)) * radius
		_place(culture.house, spot, atan2(-cos(turn), -sin(turn)), culture.house_size)
		if culture.totem and i % 2 == 0:
			var side := (i + 1.0) * TAU / houses
			var stand := global_position + Vector3(cos(side), 0, sin(side)) * radius * 0.55
			_place(culture.totem, stand, atan2(-cos(side), -sin(side)), Vector3(1.1, 3.4, 1.1))


## Szuka najbliższego brzegu i stawia tam łódź dziobem do morza.
func _build_boat() -> void:
	if culture.boat == null:
		return
	var best := Vector3.INF
	var heading := 0.0
	for i in 32:
		var turn := i * TAU / 32
		var way := Vector3(cos(turn), 0, sin(turn))
		for step in range(6, 220, 2):
			var spot := global_position + way * step
			if island.height_at(spot) < 0.25:
				if best == Vector3.INF or step < best.distance_to(global_position):
					best = Vector3(spot.x, global_position.y, spot.z)
					heading = atan2(-way.x, -way.z)
				break
	if best != Vector3.INF:
		var boat := _place(culture.boat, best, heading, Vector3(2.4, 1.6, 9.0))
		boat.global_position.y = -0.15


func _place(model: PackedScene, spot: Vector3, heading: float, size: Vector3) -> Prop:
	var prop := Prop.create(model, size, culture.paint)
	add_child(prop)
	spot.y = island.height_at(spot)
	prop.global_position = spot
	prop.global_rotation.y = heading
	_blocks.append(Vector3(spot.x, spot.z, maxf(size.x, size.z) * 0.5 + 0.7))
	return prop
