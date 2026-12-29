extends TestCase
## Piraci: pogoń, armaty, ucieczka, skrzynia, wyrzucanie za burtę oraz zapis statków.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const SAVE := "user://test-statki.json"

var main: Node
var pirates: Ship
var rider: Rider
var boat: Boat


func _start(save: String = "") -> void:
	main = MAIN.instantiate()
	main.save_path = save
	tree.root.add_child(main)
	for id in [1, 2]:
		(main.get_node("World/Rider%d" % id) as Rider).dragon.is_look_chosen = true
	pirates = (main.get_node("World/Fleet") as Fleet).find(&"pirate")
	rider = main.get_node("World/Rider1")
	boat = main.get_node("World/DockIslandRow")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


## Sadza gracza w łódce na głębokiej wodzie obok piratów.
func _sail_near(gap: float) -> void:
	rider.sailor.board(boat)
	for i in 16:
		var spot := (
			pirates.global_position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16) * gap
		)
		if pirates._chart.is_clear(pirates.global_position, spot):
			boat.global_position = spot
			break
	pirates.raid._sulk = 0.0
	await steps(3)


func test_pirates_chase_shoot_and_rob_a_boat() -> void:
	await _start()
	rider.profile.bag.coins = 100
	var robbed: Array[int] = []
	pirates.raid.robbed.connect(func(_who: Rider, coins: int) -> void: robbed.append(coins))
	await _sail_near(100.0)
	check(pirates.raid.mood == Raid.Mood.CHASE, "piraci nie gonią łódki")
	check(pirates.raid.prey == rider, "gonią kogoś innego")
	var from := pirates.global_position.distance_to(boat.global_position)
	for i in 30:
		await steps(60)
		if not robbed.is_empty():
			break
	var gap := pirates.global_position.distance_to(boat.global_position)
	check(gap < from - 15.0, "nie zbliżyli się: %.0f m" % gap)
	check(not robbed.is_empty(), "stojąca łódka nie oberwała przez 30 s")
	if not robbed.is_empty():
		check(robbed[0] in range(5, 11), "zabrali %d monet" % robbed[0])
		check(rider.profile.bag.coins == 100 - pirates.raid.loot, "monety się nie zgadzają")
	check(rider.sailor.boat == boat, "gracz wypadł z łódki")
	await _stop()


func test_turning_away_after_the_warning_helps() -> void:
	await _start()
	await _sail_near(50.0)
	var landed: Array[Vector3] = []
	var shot := Cannonball.fire(pirates, Raid.BOW, boat.global_position)
	shot.landed.connect(func(point: Vector3) -> void: landed.append(point))
	shot.landed.connect(pirates.raid._on_landed)
	pirates.raid._load = 100.0
	set_key(KEY_W, true)
	await steps(roundi(Cannonball.WARNING * 60.0) + 3)
	set_key(KEY_W, false)
	check(landed.size() == 1, "kula nie doleciała")
	check(pirates.raid.loot == 0, "kula trafiła, choć łódka odpłynęła")
	if landed.size() == 1:
		check(boat.gap_to(landed[0]) > Cannonball.RADIUS, "za mało czasu na ucieczkę")
	await _stop()


func test_pirates_give_up_near_the_shore() -> void:
	await _start()
	await _sail_near(100.0)
	var dock: Dock = main.get_node("World").find_children("*", "Dock", true, false)[0]
	boat.global_position = dock.to_global(Vector3(4, 0, -3))
	boat.global_position.y = 0.0
	await steps(roundi(Raid.DOUBT * 60.0) + 30)
	check(pirates.raid.mood == Raid.Mood.CALM, "gonią przy samym brzegu")
	await steps(120)
	check(pirates.raid.mood == Raid.Mood.CALM, "zaczepiają od razu znowu")
	await _stop()


func test_three_breaths_make_pirates_flee_and_drop_a_chest() -> void:
	await _start()
	pirates.raid.loot = 7
	rider.dragon.pilot = rider
	var coins := rider.profile.bag.coins
	for i in 3:
		pirates.receive_power(&"fire", rider.dragon)
		pirates.receive_power(&"fire", rider.dragon)  # ten sam oddech
		check(pirates.raid.hits == i + 1 or i == 2, "trafień: %d" % pirates.raid.hits)
		await steps(roundi(Raid.HURT_PAUSE * 60.0) + 3)
	rider.dragon.pilot = null
	check(pirates.raid.mood == Raid.Mood.FLEE, "piraci nie uciekają")
	var chests := tree.get_nodes_in_group("floating_chest")
	check(chests.size() == 1, "skrzyń: %d" % chests.size())
	var fastest := 0.0
	for i in 30:  # najpierw musi zawrócić
		await steps(60)
		fastest = maxf(fastest, pirates.speed)
	check(fastest > pirates.kind.speed * 1.1, "uciekają za wolno: %.1f" % fastest)
	if chests.size() == 1:
		rider.global_position = (chests[0] as Node3D).global_position + Vector3.UP
		await steps(3)
		check(rider.profile.bag.coins == coins + Raid.TREASURE + 7, "skarb się nie zgadza")
	await _stop()


func test_stranger_is_thrown_overboard_unless_pirates_flee() -> void:
	await _start()
	rider.global_position = pirates.ladder_place(pirates.to_global(Vector3(5, 0, 0)))
	await steps(60)
	check(rider in pirates.guests, "gracz nie jest na pokładzie")
	await steps(roundi(Raid.BOARDING * 60.0) + 90)
	check(rider not in pirates.guests, "gracz nadal stoi na pokładzie")
	check(rider.sailor.is_swimming, "gracz nie wpadł do wody")
	pirates.raid._flee()
	rider.global_position = pirates.ladder_place(pirates.to_global(Vector3(5, 0, 0)))
	await steps(roundi(Raid.BOARDING * 60.0) + 90)
	check(rider in pirates.guests, "uciekający piraci kogoś wyrzucili")
	await _stop()


func test_ship_and_guest_come_back_from_the_save() -> void:
	DirAccess.remove_absolute(SAVE)
	await _start(SAVE)
	var merchant := Fleet.of(tree).find(&"merchant")
	merchant.rest = 0.0
	await steps(300)
	rider.global_position = merchant.ladder_place(merchant.to_global(Vector3(5, 0, 0)))
	await steps(60)
	check(rider in merchant.guests, "gracz nie jest na pokładzie")
	var place := merchant.global_position
	var local := merchant.to_local(rider.global_position)
	check((main.get_node("SaveGame") as SaveGame).save(), "zapis się nie udał")
	await _stop()
	await _start(SAVE)
	merchant = Fleet.of(tree).find(&"merchant")
	check(merchant.global_position.distance_to(place) < 3.0, "statek jest gdzie indziej")
	await steps(30)
	var gap := merchant.to_local(rider.global_position).distance_to(local)
	check(gap < 1.0, "gracz jest %.1f m od swojego miejsca" % gap)
	check(rider in merchant.guests, "gracz nie wrócił na pokład")
	await _stop()
	for file in [SAVE, SAVE + ".kopia"]:
		DirAccess.remove_absolute(file)


func test_old_save_without_ships_still_works() -> void:
	await _start()
	var fleet := Fleet.of(tree)
	var before := fleet.ships.map(func(ship: Ship) -> Vector3: return ship.global_position)
	fleet.restore({})
	fleet.restore({"pirate": [1.0, 2.0], "merchant": [0.0, 0.0, 0.0, 0.0, 0.0]})  # wyspa
	for i in fleet.ships.size():
		check(fleet.ships[i].global_position == before[i], "%s się przesunął" % fleet.ships[i].name)
	await _stop()
