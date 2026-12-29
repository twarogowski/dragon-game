extends TestCase
## Przygody na morzu: łowienie, skrzynie, butelki z mapą i zakopane skarby.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const SAVE := "user://test-skarb.json"

var main: Node
var finds: SeaFinds
var rider: Rider
var other: Rider
var boat: Boat


func _start(number: int = 0, save: String = "") -> void:
	main = MAIN.instantiate()
	main.world_seed = number
	main.save_path = save
	tree.root.add_child(main)
	for id in [1, 2]:
		(main.get_node("World/Rider%d" % id) as Rider).dragon.is_look_chosen = true
	finds = SeaFinds.of(tree)
	rider = main.get_node("World/Rider1")
	other = main.get_node("World/Rider2")
	boat = main.get_node("World/DockIslandRow")
	Fleet.of(tree).find(&"pirate").raid._sulk = 9999.0
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


## Płynie na środek morza, z dala od wysp.
func _go_to_sea() -> void:
	rider.sailor.board(boat)
	boat.global_position = Fleet.of(tree).chart.open_spot(Vector3(330, 0, -160))
	await steps(5)


func test_fishing_with_one_key() -> void:
	await _start()
	rider.sailor.board(boat)
	var angler := rider.sailor.angler
	await steps(5)
	await _tap(KEY_F)
	check(angler.mood == Angler.Mood.WAIT, "wędka się nie zarzuciła")
	await steps(60)
	angler._left = 0.0
	await steps(2)
	check(angler.mood == Angler.Mood.BITE, "nic nie bierze")
	check(angler.visible, "nie widać wędki")
	await _tap(KEY_F)
	check(not angler.is_fishing(), "wędka nadal w wodzie")
	var fish := rider.profile.fish
	angler._land(0.5)
	check(rider.profile.fish == fish + 1, "ryba nie trafiła do gracza")
	angler._land(0.95)
	check(rider.profile.fish == fish + 3, "wielka ryba nie liczy się za dwie")
	await _stop()


func test_too_early_pull_and_rowing_end_fishing() -> void:
	await _start()
	rider.sailor.board(boat)
	var angler := rider.sailor.angler
	var said: Array[String] = []
	angler.caught.connect(func(text: String) -> void: said.append(text))
	await steps(5)
	var fish := rider.profile.fish
	await _tap(KEY_F)
	await steps(60)
	await _tap(KEY_F)
	check(not angler.is_fishing() and rider.profile.fish == fish, "ryba za nic")
	check(said.size() == 1, "gra nie mówi, że za wcześnie")
	await _tap(KEY_F)
	check(angler.is_fishing(), "nie da się zarzucić drugi raz")
	boat.speed = 5.0
	await steps(2)
	check(not angler.is_fishing(), "łowi w pełnym biegu")
	check(not angler.can_cast(), "może zarzucić w biegu")
	await _stop()


func test_sailors_meet_chests_and_bottles() -> void:
	await _start()
	finds._next_chest = 0.0
	finds._next_bottle = 0.0
	await steps(180)
	check(tree.get_nodes_in_group("drifter").is_empty(), "skrzynie bez żeglarzy")
	await _go_to_sea()
	for i in 6:
		finds._next_chest = 0.0
		finds._next_bottle = 0.0
		await steps(62)
	var chests := tree.get_nodes_in_group("floating_chest")
	check(chests.size() == SeaFinds.CHESTS, "skrzyń: %d" % chests.size())
	check(tree.get_nodes_in_group("message_bottle").size() == 1, "butelek nie jest jedna")
	for thing: Drifter in tree.get_nodes_in_group("drifter"):
		check(Fleet.of(tree).chart.is_open(thing.global_position), "znalezisko na mieliźnie")
	var before := [rider.profile.bag.coins, other.profile.bag.coins]
	var chest: FloatingChest = chests[0]
	var coins := chest.coins
	boat.global_position = chest.global_position + Vector3(2, 0, 0)
	await steps(3)
	check(rider.profile.bag.coins == before[0] + coins, "żeglarz nie dostał monet")
	check(other.profile.bag.coins == before[1] + coins, "drugi gracz nie dostał monet")
	await _stop()


func test_every_island_has_beaches_for_treasure() -> void:
	for number: int in [0, 7, 2024]:
		await _start(number)
		for isle: Island in tree.get_nodes_in_group("island"):
			for i in 4:
				var spot := finds.beach_on(isle)
				check(spot != Vector3.INF, "świat %d, %s: brak plaży" % [number, isle.title])
				if spot == Vector3.INF:
					break
				check(isle.height_at(spot) > 0.5, "%s: skarb w wodzie" % isle.title)
		await _stop()


func test_map_leads_to_treasure_that_can_be_dug_up() -> void:
	await _start()
	await _go_to_sea()
	var bottle := finds.launch_bottle(boat.global_position + Vector3(2, 0, 0))
	check(bottle != null, "brak butelki")
	await steps(3)
	var treasure := finds.treasure
	check(treasure != null, "mapa nie pokazuje skarbu")
	if treasure == null:
		await _stop()
		return
	rider.sailor.abandon()
	rider.global_position = treasure.global_position + Vector3(0.5, 0.3, 0.5)
	rider.velocity = Vector3.ZERO
	await steps(40)
	check(Usable.nearest(rider) == treasure, "nie da się kopać")
	check(rider.is_on_floor(), "gracz nie stoi przy skarbie")
	var before := [rider.profile.bag.coins, other.profile.bag.coins]
	for i in Treasure.DIGS:
		await _tap(KEY_E)
	check(finds.treasure == null, "skarb nadal zakopany")
	var hat: Item = SeaFinds.RELICS[0]
	check(rider.profile.bag.count(hat) == 1, "brak rzeczy ze skarbu")
	check(rider.profile.bag.coins == before[0] + SeaFinds.TREASURE_COINS, "złe monety")
	check(other.profile.bag.coins == before[1] + SeaFinds.TREASURE_COINS, "drugi bez monet")
	await _stop()


func test_treasure_survives_the_save() -> void:
	DirAccess.remove_absolute(SAVE)
	await _start(0, SAVE)
	finds.read_map(rider)
	var spot := finds.treasure.global_position
	check((main.get_node("SaveGame") as SaveGame).save(), "zapis się nie udał")
	await _stop()
	await _start(0, SAVE)
	check(finds.treasure != null, "mapa przepadła")
	if finds.treasure:
		check(finds.treasure.global_position.distance_to(spot) < 0.5, "skarb się przesunął")
	finds.restore([99999.0, 0.0])
	await _stop()
	for file in [SAVE, SAVE + ".kopia"]:
		DirAccess.remove_absolute(file)
