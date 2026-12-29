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
## Sprzedawca ze straganem; puste oznacza wioskę bez sklepu.
@export var trader: PackedScene
## Co ile sekund wrogi lud bije się między sobą (najkrócej i najdłużej).
@export var brawl_pause: Vector2 = Vector2(50, 75)

## Jak długo wioska jest zła na gracza, który ją zaatakował.
@export_range(1, 300) var grudge: float = 30.0

var villagers: Array[Villager] = []

var _blocks: Array[Vector3] = []  # x i y to miejsce, z to promień
var _next_brawl: float = 0.0
var _music: AudioStreamPlayer3D
var _check: float = 0.0
var _next_talk: float = 3.0
var _angry: Dictionary[Rider, float] = {}
var _boat_place := Vector3.INF
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_next_brawl = randf_range(brawl_pause.x, brawl_pause.y)
	_rng.seed = hash(name)
	_settle()
	for i in people:
		var person := Villager.new()
		person.name = "Person%d" % (i + 1)
		person.setup(self, i)
		add_child(person)
		person.global_position = random_place()
		person.rotation.y = randf() * TAU
		villagers.append(person)


## Zajmuje miejsce na wyspie i stawia budynki.
func _settle() -> void:
	var middle := (
		center if center != Vector2.ZERO else Vector2(island.shape.meadow.x, island.shape.meadow.y)
	)
	global_position = island.global_position + Vector3(middle.x, 0, middle.y)
	global_position.y = island.height_at(global_position)
	_build_fire()
	_build_houses()
	_build_boat()
	_build_items()
	_build_fence()
	_place_trader()


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		var near := near_rider(global_position, WAKE_DISTANCE, true) != null
		for person in villagers:
			person.awake = near
		if _music:
			_music.stream_paused = not near
	if villagers.is_empty() or not villagers[0].awake:
		return
	for rider: Rider in _angry.keys():
		_angry[rider] -= delta
		if _angry[rider] <= 0.0:
			_angry.erase(rider)
	_next_talk -= delta
	if _next_talk <= 0.0:
		_next_talk = randf_range(5.0, 9.0)
		start_talk()
	if not culture.hostile:
		return
	_next_brawl -= delta
	if _next_brawl <= 0.0:
		_next_brawl = randf_range(brawl_pause.x, brawl_pause.y)
		start_brawl()


## Dwóch najbliższych sobie, wolnych wikingów zaczyna bójkę.
func start_brawl() -> bool:
	var pair := _closest_pair(INF)
	if pair.is_empty():
		return false
	pair[0].start_brawl(pair[1])
	pair[1].start_brawl(pair[0])
	pair[0].say("Oddawaj mój miód!")
	pair[1].say("Sam oddawaj!")
	brawl_started.emit(pair[0], pair[1])
	return true


## Dwoje sąsiadów zamienia kilka słów, jeśli ktoś może je usłyszeć.
func start_talk() -> bool:
	if culture.talks.is_empty() or near_rider(global_position, 60.0, true) == null:
		return false
	var pair := _closest_pair(9.0)
	if pair.is_empty():
		return false
	var lines := culture.talks[randi() % culture.talks.size()].split("|")
	pair[0].chat(pair[1], lines[0], 0.0)
	pair[1].chat(pair[0], lines[1], 2.8)
	return true


func anger(rider: Rider) -> void:
	_angry[rider] = grudge


func forgive(rider: Rider) -> void:
	_angry.erase(rider)


func is_angry_at(rider: Rider) -> bool:
	return _angry.has(rider)


## Kogo ma przegonić wojownik: wikinga w pobliżu albo gracza, który zaatakował wioskę.
func find_intruder(person: Villager) -> Node3D:
	for rider: Rider in _angry:
		if rider.can_be_hit() and rider.global_position.distance_to(global_position) < LEASH:
			return rider
	var foe := near_enemy(person, Villager.SIGHT + 6.0)
	if foe and foe.can_be_hit() and foe.global_position.distance_to(global_position) < LEASH:
		return foe
	return null


func _closest_pair(max_gap: float) -> Array[Villager]:
	var best: Array[Villager] = []
	var best_gap := max_gap
	for one in villagers:
		for two in villagers:
			if one == two or not _is_free(one) or not _is_free(two):
				continue
			var gap := one.global_position.distance_to(two.global_position)
			if gap < best_gap:
				best_gap = gap
				best = [one, two]
	return best


func fire_position() -> Vector3:
	return global_position


func place_by_fire() -> Vector3:
	var turn := randf() * TAU
	return _on_ground(global_position + Vector3(cos(turn), 0, sin(turn)) * randf_range(3.0, 4.6))


## Wysokość podłogi pod punktem; poniżej zera nie ma po czym chodzić.
func ground_at(spot: Vector3) -> float:
	return island.height_at(spot)


## O ile wioska przesunęła się w ostatnim kroku. Zwykła stoi w miejscu.
func drift() -> Vector3:
	return Vector3.ZERO


## Dokąd teraz iść, żeby dojść do celu. Po ziemi idzie się prosto.
func way_to(_from: Vector3, goal: Vector3) -> Vector3:
	return goal


func _on_ground(spot: Vector3) -> Vector3:
	return Vector3(spot.x, ground_at(spot), spot.z)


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
	if culture.music != &"" and houses > 0:
		_music = Sounds.loop_on(self, culture.music, 85.0, -5.0)


func _build_houses() -> void:
	for i in houses:
		var turn := (i + 0.5) * TAU / houses + _rng.randf_range(-0.1, 0.1)
		var away := radius * _rng.randf_range(0.92, 1.12)
		var spot := global_position + Vector3(cos(turn), 0, sin(turn)) * away
		var model := culture.house
		var size := culture.house_size
		if i % 2 == 0 and not culture.other_houses.is_empty():
			var kind := culture.other_houses[(i / 2) % culture.other_houses.size()]
			model = kind.model
			size = kind.size
		var house := _place(model, spot, _facing(spot), size)
		house.scale = Vector3.ONE * _rng.randf_range(0.88, 1.12)


## Rozstawia sprzęty tam, gdzie jest jeszcze wolne miejsce.
func _build_items() -> void:
	if houses == 0:
		return
	for item in culture.items:
		for i in item.count:
			var spot := _free_spot(item)
			if spot == Vector3.INF:
				continue
			var heading := _facing(spot)
			if item.facing == VillageItem.Facing.AWAY:
				heading += PI
			elif item.facing == VillageItem.Facing.ANY:
				heading = _rng.randf() * TAU
			var prop := _place(item.model, spot, heading, item.size, item.room)
			if item.smoke_height > 0.0:
				var smoke: Node3D = preload("res://scenes/chimney_smoke.tscn").instantiate()
				prop.add_child(smoke)
				smoke.position = Vector3(item.smoke_spot.x, item.smoke_height, item.smoke_spot.y)


func _free_spot(item: VillageItem) -> Vector3:
	for attempt in 60:
		var turn := _rng.randf() * TAU
		var spot := global_position
		if item.by_boat:
			if _boat_place == Vector3.INF:
				return Vector3.INF
			var inland := (global_position - _boat_place).normalized()
			spot = _boat_place + inland * _rng.randf_range(9.0, 30.0)
			spot += Vector3(cos(turn), 0, sin(turn)) * _rng.randf_range(0.0, 14.0)
		else:
			spot += (
				Vector3(cos(turn), 0, sin(turn)) * radius * _rng.randf_range(item.near, item.far)
			)
		if island.height_at(spot) < 0.9:
			continue
		var is_free := func(block: Vector3) -> bool:
			return Vector2(spot.x - block.x, spot.z - block.y).length() > block.z + item.room
		if _blocks.all(is_free):
			return spot
	return Vector3.INF


## Stragan stoi przodem do ogniska, w połowie drogi do domów.
func _place_trader() -> void:
	if trader == null:
		return
	var place := VillageItem.new()
	place.room = 2.4
	place.near = 0.3
	place.far = 1.2
	var spot := _free_spot(place)
	if spot == Vector3.INF:
		push_warning("%s: nie ma miejsca na stragan" % name)
		return
	var merchant: Merchant = trader.instantiate()
	add_child(merchant)
	merchant.global_position = _on_ground(spot)
	merchant.global_rotation.y = _facing(spot)
	_blocks.append(Vector3(spot.x, spot.z, place.room))


## Palisada z czterema bramami.
func _build_fence() -> void:
	if culture.fence == null or houses == 0:
		return
	var ring := radius * 1.5
	var pieces := int(TAU * ring / 4.1)
	for i in pieces:
		if i % (pieces / 4) < 3:
			continue
		var turn := i * TAU / pieces
		var spot := global_position + Vector3(cos(turn), 0, sin(turn)) * ring
		if island.height_at(spot) > 0.9:
			_place(culture.fence, spot, _facing(spot), Vector3(4.2, 3.0, 0.6), 1.4)


## Kąt, pod którym przód budynku patrzy na ognisko.
func _facing(spot: Vector3) -> float:
	var way := global_position - spot
	return atan2(-way.x, -way.z)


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
				if _is_dock_near(spot):
					break
				if best == Vector3.INF or step < best.distance_to(global_position):
					best = Vector3(spot.x, global_position.y, spot.z)
					_boat_place = best
					heading = atan2(-way.x, -way.z)
				break
	if best != Vector3.INF:
		var boat := _place(culture.boat, best, heading, Vector3(2.4, 1.6, 9.0))
		boat.global_position.y = -0.15


## Pomost gracza ma mieć wolny dostęp z obu stron.
func _is_dock_near(spot: Vector3) -> bool:
	return get_tree().get_nodes_in_group("dock").any(
		func(dock: Dock) -> bool: return dock.global_position.distance_to(spot) < 26.0
	)


func _place(model: PackedScene, spot: Vector3, heading: float, size: Vector3, room := 0.0) -> Prop:
	var hue := _rng.randf_range(-0.05, 0.05)
	var paint := Color.from_hsv(
		fposmod(culture.paint.h + hue, 1.0), culture.paint.s, culture.paint.v
	)
	var prop := Prop.create(model, size, paint, culture.tapa)
	add_child(prop)
	spot.y = island.height_at(spot)
	prop.global_position = spot
	prop.global_rotation.y = heading
	var taken := room if room > 0.0 else maxf(size.x, size.z) * 0.5 + 0.7
	_blocks.append(Vector3(spot.x, spot.z, taken))
	return prop
