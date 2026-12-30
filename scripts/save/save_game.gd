class_name SaveGame
extends Node
## Zapisuje i wczytuje postępy: sam co chwilę, po ważnych wydarzeniach i przy wyjściu z gry.

const EVERY := 30.0  # sekund między zapisami
const SOON := 2.0  # tyle po ukończeniu czegoś ważnego
const ITEMS := "res://resources/items/%s.tres"
const RACES := "res://resources/races/%s.tres"
const SPELLS := "res://resources/spells/%s.tres"

@export var world: Node3D
@export var quests: QuestLog
@export var day: DayCycle
@export var dungeon: Dungeon

## Null oznacza, że gra niczego nie zapisuje, na przykład w testach.
var file: SaveFile
## Nie było czego wczytać, więc gracze dopiero zaczynają przygodę.
var is_new_game: bool = false
## Ilu graczy grało ostatnio.
var player_count: int = 2

var _left: float = EVERY


## Każdy świat ma własny plik. Testy i skrypty pomiarowe nie ruszają zapisu gracza.
static func path_for(tree: SceneTree, world_seed: int) -> String:
	return "" if tree.get_script() else "user://zapis-%d.json" % world_seed


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Wczytuje postępy z pliku, jeśli są. Wywołaj, gdy cały świat jest już zbudowany.
func start(path: String) -> void:
	if path == "":
		return
	file = SaveFile.new(path)
	var data := file.read()
	is_new_game = data.is_empty()
	if not is_new_game:
		_restore(data)
	quests.changed.connect(save_soon)
	var city := SkyCity.of(get_tree())
	if city:
		city.plight.changed.connect(save_soon)
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		isle.colony.changed.connect(save_soon)
		if isle.ruins:
			isle.ruins.changed.connect(save_soon)
	for profile in quests.profiles:
		profile.rider.leveled_up.connect(func(_level: int) -> void: save_soon())
		profile.dragon.leveled_up.connect(func(_level: int) -> void: save_soon())


func save_soon() -> void:
	_left = minf(_left, SOON)


## Prawda, gdy postępy są bezpieczne na dysku albo gdy zapis jest wyłączony.
func save() -> bool:
	_left = EVERY
	if file == null:
		return true
	var done := file.write(_collect())
	if not done:
		push_warning("Nie udało się zapisać gry: %s" % file.path)
	return done


## Porzuca postępy. Potem trzeba wczytać scenę od nowa.
func forget() -> bool:
	if file and not file.retire():
		return false
	file = null
	return true


func _collect() -> Dictionary:
	var torches: Array[String] = []
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		if torch.is_lit:
			torches.append(torch.name)
	var islands: Array[String] = []
	for island: Island in get_tree().get_nodes_in_group("island"):
		if island.discovered:
			islands.append(island.name)
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		if isle.discovered:
			islands.append(isle.name)
	var city := SkyCity.of(get_tree())
	var network := PortalNetwork.of(get_tree())
	var fleet := Fleet.of(get_tree())
	var finds := SeaFinds.of(get_tree())
	return {
		"treasure": finds.to_save() if finds else [],
		"ships": fleet.to_save() if fleet else {},
		"city": city.to_save() if city else {},
		"portals": network.to_save() if network else {},
		"hour": day.hour,
		"quests": quests.to_save(),
		"torches": torches,
		"islands": islands,
		"wild_dragons": _collect_colonies(),
		"ruins": _collect_ruins(),
		"player_count": player_count,
		"players": [_collect_player(1), _collect_player(2)],
	}


## Dzikie smoki każdej podniebnej wyspy, także te, które gracze na niej zostawili.
func _collect_colonies() -> Dictionary:
	var data := {}
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		data[String(isle.name)] = isle.colony.to_save()
	return data


func _collect_ruins() -> Dictionary:
	var data := {}
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		if isle.ruins:
			data[String(isle.name)] = isle.ruins.to_save()
	return data


func _collect_player(id: int) -> Dictionary:
	var rider := _rider(id)
	var dragon := rider.dragon
	var profile := rider.profile
	return {
		"race": String(profile.race.id) if profile.race else "",
		"rider": profile.rider.to_save(),
		"dragon": profile.dragon.to_save(),
		"bag": profile.bag.to_save(),
		"spell": String(rider.magic.selected.id) if rider.magic.selected else "",
		"trust": dragon.taming.trust,
		"look": dragon.look.to_save() if dragon.is_look_chosen else {},
		"power": dragon.powers.find(dragon.breath),
		"boat": _boat_of(rider),
		"rider_place": _rider_place(rider),
		"dragon_place": _place_of(dragon),
		"map": profile.show_map,
		"mounted": rider.mount != null,
		"flying": dragon.is_flying(),
	}


func _restore(data: Dictionary) -> void:
	player_count = clampi(int(data.get("player_count", 2)), 1, 2)
	day.hour = float(data.get("hour", day.hour))
	var city := SkyCity.of(get_tree())
	if city:  # przed graczami, bo ktoś mógł na nim stać
		city.restore(data.get("city", {}))
	var network := PortalNetwork.of(get_tree())
	if network:
		network.restore(data.get("portals", {}))
	var fleet := Fleet.of(get_tree())
	if fleet:  # też przed graczami
		fleet.restore(data.get("ships", {}))
	var finds := SeaFinds.of(get_tree())
	if finds:
		finds.restore(data.get("treasure", []))
	quests.restore(data.get("quests", {}))
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		if String(torch.name) in data.get("torches", []):
			torch.ignite(true)
	for island: Island in get_tree().get_nodes_in_group("island"):
		if String(island.name) in data.get("islands", []):
			island.discovered = true
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		isle.discovered = String(isle.name) in data.get("islands", [])
		isle.colony.restore(data.get("wild_dragons", {}).get(String(isle.name), []))
		if isle.ruins:
			isle.ruins.restore(data.get("ruins", {}).get(String(isle.name), {}))
	var players: Array = data.get("players", [])
	for i in mini(players.size(), 2):
		_restore_player(_rider(i + 1), players[i])


func _restore_player(rider: Rider, data: Dictionary) -> void:
	var dragon := rider.dragon
	var profile := rider.profile
	var race := _load_known(RACES, data.get("race", "")) as Race
	if race:
		profile.race = race
	profile.rider.restore(data.get("rider", {}))
	profile.dragon.restore(data.get("dragon", {}))
	profile.show_map = bool(data.get("map", true))
	_restore_bag(profile.bag, data.get("bag", {}))
	var spell := _load_known(SPELLS, data.get("spell", "")) as Spell
	if spell and profile.bag.knows(spell):
		rider.magic.selected = spell
	dragon.taming.trust = clampi(int(data.get("trust", 0)), 0, dragon.taming.fish_needed)
	dragon.taming.changed.emit()
	var saved_look: Dictionary = data.get("look", {})
	if not saved_look.is_empty():  # starszy zapis go nie ma i gracz wybierze smoka od nowa
		var look: DragonLook = dragon.look.duplicate()
		look.restore(saved_look)
		dragon.wear(look)
		dragon.is_look_chosen = true
	dragon.use_power(int(data.get("power", 0)))
	_put_at(dragon, data.get("dragon_place", []))
	_put_at(rider, data.get("rider_place", []))
	_restore_boat(rider, data.get("boat", {}))
	if data.get("mounted", false) and dragon.taming.is_tame():
		rider.mount_up()
		if data.get("flying", false):
			var here := dragon.global_position
			dragon.start_flying_at(here, here + dragon.forward() * 100.0)


func _restore_bag(bag: Backpack, data: Dictionary) -> void:
	bag.coins = int(data.get("coins", 0))
	var items: Dictionary = data.get("items", {})
	for id: String in items:
		var item := _load_known(ITEMS, id) as Item
		if item:
			bag.put(item, int(items[id]))
	for id: String in data.get("worn", []):
		var item := _load_known(ITEMS, id) as Item
		if item and not bag.is_worn(item):
			bag.wear(item)
	for id: String in data.get("spells", []):
		var spell := _load_known(SPELLS, id) as Spell
		if spell:
			bag.learn(spell)


## Rzecz o podanym id albo null, gdy nowsza gra już jej nie ma.
func _load_known(pattern: String, id: String) -> Resource:
	var path := pattern % id
	return load(path) if id.is_valid_ascii_identifier() and ResourceLoader.exists(path) else null


func _rider(id: int) -> Rider:
	return world.get_node("Rider%d" % id)


## Miejsce i kierunek: x, y, z oraz obrót. Kto stoi na płynącym mieście, ma też piątą liczbę,
## a jego miejsce liczy się od środka rynku. Na statku ta liczba to 2 i więcej, zależnie od statku.
func _place_of(body: Node3D) -> Array[float]:
	var spot := body.global_position
	var city := SkyCity.of(get_tree())
	if city and city.carries(spot):
		spot -= city.global_position
		return [spot.x, spot.y, spot.z, body.global_rotation.y, 1.0]
	var ship := Ship.under(get_tree(), spot)
	if ship:
		var local := ship.to_local(spot)
		var turn := angle_difference(ship.global_rotation.y, body.global_rotation.y)
		return [local.x, local.y, local.z, turn, 2.0 + Fleet.KINDS.find(String(ship.kind.id))]
	return [spot.x, spot.y, spot.z, body.global_rotation.y]


## Łódka, w której siedzi gracz, albo pusty słownik.
func _boat_of(rider: Rider) -> Dictionary:
	var boat := rider.sailor.boat
	if boat == null:
		return {}
	var spot := boat.global_position
	return {"name": String(boat.name), "place": [spot.x, spot.y, spot.z, boat.global_rotation.y]}


## Gdy łódki już nie ma, gracz zostaje na pomoście, a nie na środku morza.
func _restore_boat(rider: Rider, data: Dictionary) -> void:
	var id := str(data.get("name", ""))
	var place: Array = data.get("place", [])
	if not id.is_valid_ascii_identifier() or place.size() != 4:
		return
	var boat := world.get_node_or_null(id) as Boat
	if boat and boat.crew.size() < 2:
		if boat.crew.is_empty():
			var spot := Vector3(place[0], place[1], place[2])
			boat.global_transform = Transform3D(Basis(Vector3.UP, place[3]), spot)
			boat.reset_physics_interpolation()
		rider.sailor.board(boat)


## Kto wyjdzie z gry w lochu, wróci przed jego bramę, a kto w łódce, ten zapisze się przy pomoście.
func _rider_place(rider: Rider) -> Array[float]:
	if rider.sailor.boat:
		return rider.sailor.boat.refuge()
	if rider.carrier:
		var spot := rider.carrier.refuge()
		return [spot.x, spot.y, spot.z, rider.global_rotation.y, 1.0]
	if not rider.fighter.is_underground():
		return _place_of(rider)
	var door := dungeon.gate.doorstep(rider.player_id - 1)
	return [door.origin.x, door.origin.y, door.origin.z, door.basis.get_euler().y]


func _put_at(body: Node3D, place: Array) -> void:
	if place.size() not in [4, 5]:
		return
	var spot := Vector3(place[0], place[1], place[2])
	var city := SkyCity.of(get_tree())
	var turn: float = place[3]
	if place.size() == 5 and place[4] >= 2.0:
		var ship := _saved_ship(int(place[4]) - 2)
		if ship == null:
			return
		spot = ship.to_global(spot) + Vector3.UP * 0.1
		turn += ship.global_rotation.y
	elif place.size() == 5 and city:
		spot += city.global_position + Vector3.UP * 0.1
	# Teren mógł się zmienić w nowej wersji gry, a nikt nie może utknąć pod ziemią.
	for island: Island in get_tree().get_nodes_in_group("island"):
		if island.contains(spot):
			spot.y = maxf(spot.y, island.height_at(spot) + 0.1)
	var sky := SkyIsle.under(get_tree(), spot)
	if sky:
		spot.y = maxf(spot.y, sky.ground_at(spot) + 0.1)
	body.global_transform = Transform3D(Basis(Vector3.UP, turn), spot)
	body.reset_physics_interpolation()


func _saved_ship(index: int) -> Ship:
	var fleet := Fleet.of(get_tree())
	if fleet == null or index >= Fleet.KINDS.size():
		return null
	return fleet.find(StringName(Fleet.KINDS[index]))
