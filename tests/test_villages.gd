extends TestCase

var main: Node
var rider: Rider
var friends: Village
var vikings: Village


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	friends = main.get_node("World/IslanderVillage")
	vikings = main.get_node("World/VikingVillage")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _visit(village: Village, offset: Vector3) -> void:
	rider.global_position = village.global_position + offset
	rider.global_position.y = village.island.height_at(rider.global_position) + 0.2


func test_villages_have_people_and_stand_on_land() -> void:
	await _start()
	for village: Village in [friends, vikings, main.get_node("World/VikingRaiders")]:
		check(village.villagers.size() == village.people, "%s: brak ludzi" % village.name)
		for person in village.villagers:
			var ground := village.island.height_at(person.global_position)
			check(ground > 0.3, "%s stoi w wodzie" % person.name)
			check(
				absf(person.global_position.y - ground) < 0.5, "%s nie stoi na ziemi" % person.name
			)
	await _stop()


func test_far_villages_sleep() -> void:
	await _start()
	await steps(60)
	var before := friends.villagers[0].global_position
	await steps(120)
	check(friends.villagers[0].global_position == before, "wioska żyje, choć nikogo nie ma")
	_visit(friends, Vector3(8, 0, 0))
	await steps(400)
	check(
		friends.villagers.any(func(v: Villager) -> bool: return v.awake), "wioska się nie obudziła"
	)
	await _stop()


func test_islander_greets_and_gives_one_fish() -> void:
	await _start()
	var host := friends.villagers[0]
	main.get_node("World/VikingRaiders").free()
	_visit(friends, Vector3(9, 0, 3))
	host.global_position = rider.global_position + Vector3(2, 0, 0)
	for other in friends.villagers.slice(1):
		other.set_physics_process(false)
	await steps(60)
	check(host.state == Villager.State.GREET, "wyspiarz nie wita gościa")
	check(rider.profile.fish == 1, "ryby po powitaniu: %d" % rider.profile.fish)
	await steps(200)
	check(rider.profile.fish == 1, "wyspiarz rozdaje ryby bez końca")
	await _stop()


func test_viking_chases_hits_and_steals_then_rests() -> void:
	await _start()
	var hits: Array[bool] = []
	rider.was_hit.connect(func(stolen: bool) -> void: hits.append(stolen))
	rider.profile.fish = 2
	_visit(vikings, Vector3(12, 0, 0))
	await steps(420)
	check(not hits.is_empty() and hits[0], "wikingowie nie zaatakowali: %s" % [hits])
	check(rider.profile.fish < 2, "ryba nie zniknęła")
	check(hits.size() <= 2, "gracz nie ma chwili oddechu: %d ciosów" % hits.size())
	await _stop()


func test_vikings_fear_dragons() -> void:
	await _start()
	rider.dragon.taming.tame_now()
	rider.mount_up()
	rider.dragon.global_position = vikings.global_position + Vector3(0, 4, 9)
	var brave := 0
	for i in 20:
		await steps(6)
		for person in vikings.villagers:
			brave += int(person.state == Villager.State.CHASE)
	check(brave == 0, "wiking atakuje gracza na smoku")
	var scared := vikings.villagers.any(
		func(v: Villager) -> bool: return v.state == Villager.State.FLEE
	)
	check(scared, "nikt nie boi się smoka")
	await _stop()


func test_vikings_brawl_about_once_a_minute() -> void:
	await _start()
	var brawls: Array[int] = []
	var clock := [0]
	vikings.brawl_started.connect(func(_a: Villager, _b: Villager) -> void: brawls.append(clock[0]))
	_visit(vikings, Vector3(0, 0, 95))
	for i in 240:
		await steps(60)
		clock[0] += 1
	check(brawls.size() >= 3 and brawls.size() <= 5, "bójki w 4 minuty: %s" % [brawls])
	await _stop()


func test_brawl_ends_with_someone_down_who_gets_up() -> void:
	await _start()
	_visit(vikings, Vector3(0, 0, 95))
	await steps(60)
	var falls := [0]
	for person in vikings.villagers:
		person.knocked_down.connect(func() -> void: falls[0] += 1)
	check(vikings.start_brawl(), "nie ma chętnych do bójki")
	await steps(480)
	check(falls[0] == 1, "przewróconych: %d" % falls[0])
	await steps(300)
	var down := vikings.villagers.any(
		func(v: Villager) -> bool: return v.state == Villager.State.DOWN
	)
	check(not down, "przegrany nie wstał")
	await _stop()


func test_raiders_attack_islanders_who_run_away() -> void:
	await _start()
	var raiders: Village = main.get_node("World/VikingRaiders")
	_visit(friends, Vector3(0, 0, -60))
	await steps(60)
	var prey := friends.villagers[0]
	prey.global_position = raiders.global_position + Vector3(6, 0, 0)
	var fled := false
	var falls := [0]
	prey.knocked_down.connect(func() -> void: falls[0] += 1)
	for i in 100:
		await steps(6)
		fled = fled or prey.state == Villager.State.FLEE
	check(fled or falls[0] > 0, "wyspiarz nie zauważył rabusiów")
	await _stop()


func test_dragon_power_scares_viking() -> void:
	await _start()
	_visit(vikings, Vector3(0, 0, 95))
	await steps(40)
	PowerEffects.allowed = false
	var target := vikings.villagers[0]
	target.receive_power(&"fire")
	await steps(30)
	check(target.effects.is_burned() and target.state == Villager.State.FLEE, "wiking nie ucieka")
	PowerEffects.allowed = true
	await _stop()
