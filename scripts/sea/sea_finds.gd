class_name SeaFinds
extends Node
## Pilnuje, żeby na morzu było co znaleźć: podsuwa żeglarzom skrzynie i butelki z mapą,
## a po otwarciu butelki zakopuje skarb na którejś plaży.

signal announced(text: String, seconds: float)

const CHESTS := 3  # tyle skrzyń pływa naraz w pobliżu żeglarzy
const CHEST_PAUSE := 18.0
const BOTTLE_PAUSE := 45.0
const AHEAD := Vector2(80.0, 190.0)  # w takiej odległości przed dziobem się pojawiają
const FORGET := 420.0  # dalej od wszystkich graczy znikają
const COINS := Vector2i(8, 18)
const POTION_CHANCE := 0.35
const POTIONS: Array[Item] = [
	preload("res://resources/items/potion_jump.tres"),
	preload("res://resources/items/potion_mana.tres"),
	preload("res://resources/items/potion_speed.tres")
]
const TREASURE_COINS := 80
const TREASURE_XP := 40
## Pierwsza rzecz z listy, której gracz jeszcze nie ma. Kto ma wszystkie, dostaje więcej monet.
const RELICS: Array[Item] = [
	preload("res://resources/items/hat_pirate.tres"),
	preload("res://resources/items/amulet_turtle.tres"),
	preload("res://resources/items/hat_bandana.tres")
]
const NEAREST := 3  # skarb leży na jednej z tylu najbliższych wysp

var treasure: Treasure

var _next_chest: float = 6.0
var _next_bottle: float = 25.0
var _look: float = 0.0

@onready var _world: Node3D = get_parent()


func _init() -> void:
	add_to_group("sea_finds")


## Znaleziska w tym świecie albo null, na przykład w testach samych komnat.
static func of(tree: SceneTree) -> SeaFinds:
	return tree.get_first_node_in_group("sea_finds") as SeaFinds


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 1.0
	_clean_up()
	var sailors := _sailors()
	if sailors.is_empty():
		return
	_next_chest -= 1.0
	_next_bottle -= 1.0
	if _next_chest <= 0.0 and _drifting(&"floating_chest") < CHESTS:
		_next_chest = CHEST_PAUSE
		launch_chest(_spot_ahead(sailors.pick_random()))
	if _next_bottle <= 0.0 and treasure == null and _drifting(&"message_bottle") == 0:
		_next_bottle = BOTTLE_PAUSE
		launch_bottle(_spot_ahead(sailors.pick_random()))


func launch_chest(spot: Vector3) -> FloatingChest:
	if spot == Vector3.INF:
		return null
	var chest := FloatingChest.new()
	chest.coins = randi_range(COINS.x, COINS.y)
	if randf() < POTION_CHANCE:
		chest.potion = POTIONS.pick_random()
	chest.collected.connect(_on_chest)
	chest.add_to_group("sea_find")
	_world.add_child(chest)
	chest.global_position = spot
	return chest


func launch_bottle(spot: Vector3) -> MessageBottle:
	if spot == Vector3.INF:
		return null
	var bottle := MessageBottle.new()
	bottle.opened.connect(read_map)
	bottle.add_to_group("sea_find")
	_world.add_child(bottle)
	bottle.global_position = spot
	return bottle


## Gracz przeczytał mapę: skarb leży na plaży jednej z najbliższych wysp.
func read_map(rider: Rider) -> void:
	if treasure:
		return
	var here := rider.global_position
	var isles := get_tree().get_nodes_in_group("island")
	isles.sort_custom(
		func(a: Island, b: Island) -> bool:
			return a.global_position.distance_to(here) < b.global_position.distance_to(here)
	)
	var near := isles.slice(0, NEAREST)
	near.shuffle()
	for isle: Island in near + isles.slice(NEAREST):
		var spot := beach_on(isle)
		if spot != Vector3.INF:
			bury(spot)
			announced.emit("Mapa skarbu! Szukaj krzyżyka: %s" % isle.title, 5.0)
			return


func bury(spot: Vector3) -> void:
	treasure = Treasure.new()
	treasure.dug_up.connect(_on_dug_up)
	_world.add_child(treasure)
	treasure.global_position = spot


## Płaskie, puste miejsce na plaży albo INF. Najchętniej z dala od drzew, żeby krzyż było widać.
func beach_on(isle: Island) -> Vector3:
	for room: float in [6.0, 3.5, 1.5]:
		var spot := _beach_with_room(isle, room)
		if spot != Vector3.INF:
			return spot
	return Vector3.INF


func _beach_with_room(isle: Island, room: float) -> Vector3:
	var taken := PortalSites.taken(_world, isle)
	var from := randf() * TAU
	for i in 90:
		var out := Vector2.from_angle(from + i * TAU / 90.0)
		var far := Island.SIZE * 0.48
		while far > 20.0 and isle.local_height(out.x * far, out.y * far) < 0.9:
			far -= 1.0
		var spot := out * (far - 2.0)
		var top := isle.local_height(spot.x, spot.y)
		if top > 3.2 or far <= 20.0 or isle.distance_to_flow(spot) < 12.0:
			continue
		if taken.any(
			func(other: Vector3) -> bool:
				return spot.distance_to(Vector2(other.x, other.y)) < other.z + 4.0
		):
			continue
		var point := isle.global_position + Vector3(spot.x, top, spot.y)
		if _is_flat(isle, spot, top) and _is_free(point, room):
			return point
	return Vector3.INF


## Skarb, którego nikt jeszcze nie wykopał.
func to_save() -> Array[float]:
	if treasure == null or treasure.digs >= Treasure.DIGS:
		return []
	return [treasure.global_position.x, treasure.global_position.z]


func restore(data: Array) -> void:
	if data.size() != 2:
		return
	var spot := Vector3(data[0], 0, data[1])
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(spot) and isle.height_at(spot) > 0.3:
			bury(Vector3(spot.x, isle.height_at(spot), spot.z))
			return


func _is_flat(isle: Island, spot: Vector2, top: float) -> bool:
	for way: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		if absf(isle.local_height(spot.x + way.x, spot.y + way.y) - top) > 0.9:
			return false
	return true


## Czy nic tu nie stoi: drzewo, skała ani dom.
func _is_free(point: Vector3, room: float) -> bool:
	var column := CylinderShape3D.new()
	column.radius = room
	column.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = column
	query.transform.origin = point + Vector3.UP * (1.6 + room * 0.3)
	query.collision_mask = 1
	return _world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _spot_ahead(rider: Rider) -> Vector3:
	var chart := Fleet.of(get_tree()).chart
	for attempt in 12:
		var way := -rider.sailor.boat.global_basis.z.rotated(Vector3.UP, randf_range(-0.9, 0.9))
		var spot := rider.global_position + way * randf_range(AHEAD.x, AHEAD.y)
		if chart.is_open(spot):
			return spot * Vector3(1, 0, 1)
	return Vector3.INF


## Gracze płynący łódką po otwartym morzu.
func _sailors() -> Array[Rider]:
	var chart := Fleet.of(get_tree()).chart
	var result: Array[Rider] = []
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var boat := rider.sailor.boat
		if (
			rider.playing
			and boat
			and not boat.is_airborne()
			and chart.is_open(rider.global_position)
		):
			result.append(rider)
	return result


func _drifting(group: StringName) -> int:
	return get_tree().get_nodes_in_group(group).size()


func _clean_up() -> void:
	for thing: Drifter in get_tree().get_nodes_in_group("sea_find"):  # skrzyń piratów nie rusza
		var is_far := func(rider: Rider) -> bool:
			return (
				not rider.playing
				or rider.global_position.distance_to(thing.global_position) > FORGET
			)
		if get_tree().get_nodes_in_group("rider").all(is_far):
			thing.queue_free()


func _on_chest(coins: int, potion: Item) -> void:
	var extra := " i %s" % potion.title.to_lower() if potion else ""
	announced.emit("Skrzynia! Monety: %d%s" % [coins, extra], 3.0)


func _on_dug_up() -> void:
	treasure = null
	_next_bottle = BOTTLE_PAUSE
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if not rider.playing:
			continue
		var bag := rider.profile.bag
		var fresh := RELICS.filter(func(item: Item) -> bool: return bag.count(item) == 0)
		bag.coins += TREASURE_COINS if fresh else TREASURE_COINS * 2
		if fresh:
			bag.put(fresh[0], 1)
		rider.profile.gain_xp(TREASURE_XP)
	announced.emit("Skarb wykopany! Zajrzyj do plecaka.", 5.0)
