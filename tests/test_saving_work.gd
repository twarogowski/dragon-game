extends TestCase
## Oszczędzanie procesora: to, czego nikt nie widzi, liczy się rzadziej albo wcale.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

var main: Node
var city: SkyCity
var one: Rider


func _start() -> void:
	main = MAIN.instantiate()
	main.save_path = ""
	tree.root.add_child(main)
	city = main.get_node("World/SkyCity")
	one = main.get_node("World/Rider1")
	for rider: Rider in [one, main.get_node("World/Rider2")]:
		rider.dragon.is_look_chosen = true
	main.set_players(1)
	await steps(30)


func _stop() -> void:
	main.free()
	await tree.process_frame


func test_far_people_move_less_often() -> void:
	await _start()
	var person: Villager = (city.get_node("Village") as SkyVillage).villagers[0]
	check(one.model.rhythm == 1, "Postać gracza rusza się w każdej klatce")
	check(person.model.rhythm == 0, "Niewidoczny mieszkaniec się nie animuje")
	one.global_position = person.global_position + Vector3(80, 0, 0)
	person.model._process(0.0)
	check(person.model._wanted_rhythm() == RiderModel.SLOW, "Z daleka rusza się rzadziej")
	one.global_position = person.global_position + Vector3(5, 0, 0)
	check(person.model._wanted_rhythm() == 1, "Z bliska rusza się płynnie")
	await _stop()


func test_far_villager_walks_as_fast_as_near_one() -> void:
	await _start()
	var person: Villager = (city.get_node("Village") as SkyVillage).villagers[0]
	person._time_left = 10.0
	for rhythm: int in [1, RiderModel.SLOW]:
		person.model.set_process(false)
		person.model.rhythm = rhythm
		person.awake = true
		person.set_physics_process(false)
		person._waiting = 0.0
		person._ticks = 0
		person._time_left = 10.0
		for i in 60:
			person._physics_process(1.0 / 60.0)
		check(absf(person._time_left - 9.0) < 0.06, "W sekundę mija sekunda (rytm %d)" % rhythm)
	await _stop()


func test_parked_dragon_still_reacts() -> void:
	await _start()
	var dragon := one.dragon
	await steps(60)
	check(dragon._is_parked(), "Smok bez jeźdźca stoi na ziemi i odpoczywa")
	var before := dragon.global_position
	await steps(30)
	check(dragon.global_position == before, "Zaparkowany smok się nie zsuwa")
	dragon.global_position += Vector3.UP * 3.0
	await steps(90)
	check(dragon.global_position.y < before.y + 1.0, "Przesunięty w górę znowu opada")
	await _stop()


func test_dragon_on_the_city_is_never_parked() -> void:
	await _start()
	var dragon := one.dragon
	dragon.global_position = city.global_position + Vector3(6, -9.6, 70)
	dragon.velocity = Vector3.ZERO
	await steps(60)
	city.route.rest = 0.0
	city.route.speed = SkyRoute.SPEED
	var gap := dragon.global_position - city.global_position
	var start := city.global_position
	await steps(120)
	check(city.global_position.distance_to(start) > 0.5, "Miasto płynie")
	check(not dragon._is_parked(), "Na ruchomym mieście smok liczy zderzenia")
	var slip := (dragon.global_position - city.global_position).distance_to(gap)
	check(slip < 0.6, "Smok płynie razem z miastem (zsunął się o %.2f m)" % slip)
	await _stop()
