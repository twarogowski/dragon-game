extends TestCase
## Powietrzne miasto: trasa nad wyspami, platformy w ruchu i mieszkańcy.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var main: Node
var city: SkyCity
var village: SkyVillage
var rider: Rider


func _start() -> void:
	main = MAIN.instantiate()
	tree.root.add_child(main)
	city = main.get_node("World/SkyCity")
	village = city.get_node("Village")
	rider = main.get_node("World/Rider1")
	rider.dragon.is_look_chosen = true
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


## Miasto rusza od razu pełną prędkością.
func _sail() -> void:
	city.route.rest = 0.0
	city.route.speed = SkyRoute.SPEED


func _stand(spot: Vector3) -> void:
	rider.global_position = city.global_position + spot + Vector3.UP * 0.2
	rider.velocity = Vector3.ZERO


func test_route_visits_every_stop_and_closes() -> void:
	var route := SkyRoute.new(SkyCity.WAY, SkyCity.STOPS)
	var start := route.place()
	var stops := 0
	var was_resting := true
	for i in 40000:
		route.advance(0.1)
		var is_resting := route.rest > 0.0
		stops += int(is_resting and not was_resting)
		was_resting = is_resting
		if stops == SkyCity.STOPS.size():
			break
	check(stops == SkyCity.STOPS.size(), "postojów: %d" % stops)
	check(route.place().distance_to(start) < 1.0, "pętla się nie domyka")


func test_saved_route_goes_on_from_the_same_place() -> void:
	var route := SkyRoute.new(SkyCity.WAY, SkyCity.STOPS)
	for i in 6000:
		route.advance(0.1)
	var copy := SkyRoute.new(SkyCity.WAY, SkyCity.STOPS)
	copy.restore(JSON.parse_string(JSON.stringify(route.to_save())))
	check(copy.place().distance_to(route.place()) < 0.5, "miasto zmieniło miejsce")
	check(copy.next_stop == route.next_stop, "miasto płynie gdzie indziej")


func test_city_never_touches_the_mountains() -> void:
	for number in [0, 7]:
		main = MAIN.instantiate()
		main.world_seed = number
		tree.root.add_child(main)
		await steps(2)
		city = main.get_node("World/SkyCity")
		var top := -INF
		var isles := tree.get_nodes_in_group("island")
		for far in range(0, int(city.route.length()), 40):
			for x in range(-60, 61, 30):
				for z in range(-70, 71, 35):
					var spot := city.route.at(far) + Vector3(x, 0, z)
					for isle: Island in isles:
						if isle.contains(spot):
							top = maxf(top, isle.height_at(spot))
		check(top < 65.0, "świat %d: góra ma %d m" % [number, int(top)])
		await _stop()


func test_rider_walks_and_jumps_on_moving_city() -> void:
	await _start()
	for person in village.villagers:  # nikt nie zastąpi drogi na schodach
		person.collision_layer = 0
	_sail()
	_stand(Vector3(0, 0, 6))
	await steps(20)
	var before := rider.global_position - city.global_position
	set_key(KEY_SPACE, true)
	await steps(3)
	set_key(KEY_SPACE, false)
	await steps(90)
	var after := rider.global_position - city.global_position
	check(rider.is_on_floor(), "nie wylądował")
	check(before.distance_to(after) < 0.3, "zniosło go o %.2f m" % before.distance_to(after))
	for link in city.layout.links:
		if link.is_seam:
			continue
		var way := (link.end - link.start) * Vector3(1, 0, 1)
		_stand(link.start - way.normalized())
		rider.rotation.y = atan2(-way.x, -way.z)
		set_key(KEY_W, true)
		var gap := INF
		for i in 400:
			await steps(1)
			gap = (rider.global_position - city.global_position).distance_to(link.end)
			if gap < 1.5:
				break
		set_key(KEY_W, false)
		check(gap < 1.5, "nie wszedł z %s na %s" % [link.one.id, link.two.id])
	await _stop()


func test_people_live_on_the_boards() -> void:
	await _start()
	_sail()
	_stand(Vector3(0, 0, 6))
	check(village.villagers.size() >= 12, "za mało mieszkańców")
	check(village.culture.stories.size() >= 6, "mało opowieści")
	for line in village.culture.talks:
		check(line.split("|").size() == 2, "zła rozmowa: %s" % line)
	for i in 30:
		await steps(30)
		for person in village.villagers:
			var ground := city.ground_at(person.global_position)
			var gap := absf(person.global_position.y - ground)
			check(gap < 0.7, "%s jest %.1f m od desek" % [person.name, gap])
	await _stop()


func test_people_find_their_way_between_platforms() -> void:
	await _start()
	_sail()
	_stand(Vector3(0, 0, 6))
	var trips: Array[Array] = [
		[&"harbour", &"market"],
		[&"market", &"harbour"],
		[&"market", &"homes"],
		[&"homes", &"market"],
		[&"market", &"mayor"],
		[&"mayor", &"market"],
		[&"mayor", &"tower"],
		[&"tower", &"mayor"],
		[&"homes", &"mayor"]
	]
	var walkers := village.villagers.slice(0, trips.size())  # każdy idzie swoją drogą
	for i in trips.size():
		var from: SkyLayout.Deck = city.layout.decks[trips[i][0]]
		walkers[i].global_position = city.global_position + from.at + Vector3(-1, 0, 4)
	var arrived: Array[int] = []
	for step in 3600:
		for i in trips.size():
			var to: SkyLayout.Deck = city.layout.decks[trips[i][1]]
			var person: Villager = walkers[i]
			person.state = Villager.State.WANDER
			person._time_left = 5.0
			person._think = 1.0
			person._goal = city.global_position + to.at + Vector3(-1, 0, 4)
			var here := city.layout.deck_at(person.global_position - city.global_position)
			if here == to and i not in arrived:
				arrived.append(i)
		if arrived.size() == trips.size():
			break
		await steps(1)
	for i in trips.size():
		check(i in arrived, "nie doszedł z %s do %s" % trips[i])
	await _stop()


func test_nothing_blocks_stairs_and_piers() -> void:
	await _start()
	for link in city.layout.links:
		for spot: Vector3 in [link.start, link.end]:
			for block in city.furniture.blocks:
				var gap := Vector2(spot.x - block.x, spot.z - block.y).length()
				check(gap > block.z + 0.8, "coś stoi przy przejściu %s" % spot.round())
	await _stop()
