class_name DragonColony
extends Node3D
## Dzikie smoki jednej podniebnej wyspy: miejsca, w których żyją, i ich zapis.
## Gdy nikogo nie ma w pobliżu, smoki znikają i nic nie kosztują.

## Ktoś nakarmił smoka albo się na niego przesiadł.
signal changed

const DRAGON := "res://scenes/dragon.tscn"
const FISH := "res://scenes/fish.tscn"
const SIGHT := 430.0  # z tak daleka widać krążące smoki
const CHECK_TIME := 0.5
const ROOM := 9.0  # najmniejszy odstęp między odpoczywającymi smokami
const TREE_ROOM := 4.6
const PERCH := 7.0  # wzgórze o tak małym szczycie to skała na gniazdo
const LOW := 6.0
const FISH_COUNT := 4

var isle: SkyIsle
var dragons: Array[WildDragon] = []
## Miejsca względem środka wyspy: skały, brzeg stawu i polany.
var perches := PackedVector3Array()
var shore := PackedVector3Array()
var glades := PackedVector3Array()

var _check: float = 0.0


func _init(new_isle: SkyIsle) -> void:
	isle = new_isle
	name = "Dragons"


func _ready() -> void:
	_find_spots()
	for i in isle.style.dragons.size():
		_add_dragon(i)
	for i in FISH_COUNT:
		var fish: Node3D = load(FISH).instantiate()
		fish.position = _shore_spot(i * TAU / FISH_COUNT + 0.4, 1.0)
		add_child(fish)
	_watch()


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_TIME
		_watch()


## Punkt na kręgu, po którym lata ten smok; ahead to ile radianów przed nim.
func flight_point(dragon: Dragon, ahead: float) -> Vector3:
	var index := maxi(_index_of(dragon), 0)
	var way := dragon.global_position - global_position
	var side := 1.0 if index % 2 == 0 else -1.0
	var angle := atan2(way.z, way.x) + ahead * side
	if ahead == 0.0 and not is_over_isle(dragon.global_position):
		angle = index * TAU / 4 + 0.6
	var far := isle.style.radius * (1.0 + index * 0.14)
	return global_position + Vector3(cos(angle) * far, 27.0 + index * 6.0, sin(angle) * far)


func is_over_isle(point: Vector3) -> bool:
	var way := point - global_position
	return Vector2(way.x, way.z).length() < isle.style.radius * 2.0 and absf(way.y) < 90.0


func pond() -> Vector3:
	return to_global(Vector3(isle.style.pond.x, 0.0, isle.style.pond.y))


## Miejsce na dany nastrój, którego nie zajął inny smok.
func free_spot(mood: WildAutopilot.Mood, who: Dragon) -> Vector3:
	var spots := glades
	if mood == WildAutopilot.Mood.SIT:
		spots = perches
	elif mood == WildAutopilot.Mood.DRINK:
		spots = shore
	var best := Vector3.ZERO
	var best_room := -INF
	for local in spots:
		var spot := to_global(local)
		var room := randf() * 3.0
		for body: Node3D in get_tree().get_nodes_in_group("power_target"):
			if body != who and body.global_position.distance_to(spot) < ROOM:
				room -= 100.0
		for other in dragons:
			var brain := other.dragon.autopilot as WildAutopilot
			if other.dragon != who and brain.goal.distance_to(spot) < ROOM:
				room -= 100.0
		if room > best_room:
			best_room = room
			best = spot
	return best


func to_save() -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for wild in dragons:
		data.append(wild.to_save())
	return data


func restore(data: Array) -> void:
	for i in mini(data.size(), dragons.size()):
		if data[i] is Dictionary:
			dragons[i].restore(data[i])


func _add_dragon(index: int) -> void:
	var dragon: Dragon = load(DRAGON).instantiate()
	dragon.name = "Wild%d" % (index + 1)
	dragon.look = isle.style.dragons[index]
	var mind := dragon.get_node("Autopilot")
	mind.set_script(WildAutopilot)
	(mind as WildAutopilot).colony = self
	var wild := WildDragon.new()
	wild.name = "Wild"
	wild.reach = 5.0
	dragon.add_child(wild)
	add_child(dragon)
	wild.changed.connect(changed.emit)
	dragons.append(wild)
	(mind as WildAutopilot).start(index)


func _index_of(dragon: Dragon) -> int:
	return dragons.find_custom(func(wild: WildDragon) -> bool: return wild.dragon == dragon)


func _watch() -> void:
	var is_seen := get_tree().get_nodes_in_group("rider").any(
		func(rider: Rider) -> bool:
			return rider.playing and rider.global_position.distance_to(global_position) < SIGHT
	)
	for wild in dragons:
		wild.dragon.visible = is_seen
		wild.dragon.process_mode = PROCESS_MODE_INHERIT if is_seen else PROCESS_MODE_DISABLED


func _find_spots() -> void:
	for hill in isle.style.hills:
		if hill.w < PERCH:
			perches.append(_on_ground(Vector2(hill.x, hill.y)))
	for i in 24:
		var spot := _shore_spot(i * TAU / 24, 3.6)
		if _is_open(Vector2(spot.x, spot.z), 3.0):
			shore.append(spot)
	for i in 400:
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 400.0) * isle.style.radius * 0.95
		if _is_open(spot, 6.0) and _is_apart(spot):
			glades.append(_on_ground(spot))


## Miejsce tyle metrów od wody, w danym kierunku od stawu.
func _shore_spot(angle: float, away: float) -> Vector3:
	var middle := Vector2(isle.style.pond.x, isle.style.pond.y)
	return _on_ground(middle + Vector2.from_angle(angle) * (isle.style.pond.z + away))


func _on_ground(spot: Vector2) -> Vector3:
	return Vector3(spot.x, isle.ground.height(spot.x, spot.y), spot.y)


func _is_apart(spot: Vector2) -> bool:
	for other in glades:
		if Vector2(other.x, other.z).distance_to(spot) < ROOM:
			return false
	return true


## Równo, sucho, bez drzew, nie na skraju i nie w środku łąki, na której się ląduje.
func _is_open(spot: Vector2, dry: float) -> bool:
	var ground := isle.ground
	if ground.reach(spot.x, spot.y) > 0.84 or ground.water_gap(spot) < dry:
		return false
	if ground.height(spot.x, spot.y) > LOW or ground.normal(spot.x, spot.y).y < 0.93:
		return false
	for gap in isle.style.clearings:
		if spot.distance_to(Vector2(gap.x, gap.y)) < gap.z * 0.55:
			return false
	if isle.ruins:
		for tablet in isle.ruins.tablets:
			if Vector2(tablet.position.x, tablet.position.z).distance_to(spot) < TREE_ROOM:
				return false
	return isle.trees.all(func(tree: Vector2) -> bool: return tree.distance_to(spot) > TREE_ROOM)
