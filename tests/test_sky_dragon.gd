extends TestCase
## Smok i powietrzne miasto: ratunek w locie, lądowanie na pomoście, zapis i mapa.

const PATH := "user://test-miasto.json"

var main: Node
var city: SkyCity
var rider: Rider
var dragon: Dragon
var rescues: Array[bool] = []


func _start(path: String = "") -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.save_path = path
	tree.root.add_child(main)
	city = main.get_node("World/SkyCity")
	rider = main.get_node("World/Rider1")
	dragon = rider.dragon
	dragon.is_look_chosen = true
	rescues.clear()
	city.rescue.rescued.connect(func(_who: Rider, how: bool) -> void: rescues.append(how))
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _sail() -> void:
	city.route.rest = 0.0
	city.route.speed = SkyRoute.SPEED


func _stand(spot: Vector3) -> void:
	rider.global_position = city.global_position + spot + Vector3.UP * 0.2
	rider.velocity = Vector3.ZERO
	await steps(10)


func _drop(from: SkyLayout.Deck, turn: float) -> void:
	await _stand(from.at + Vector3(2.0, 0, 2.5) if from.outline.size() > 4 else from.at)
	var way := Vector3(cos(turn), 0, sin(turn))
	rider.global_position = city.global_position + from.at + way * (from.radius + 3.0)


func test_tame_dragon_catches_everyone_who_falls() -> void:
	await _start()
	dragon.taming.tame_now()
	_sail()
	for deck: SkyLayout.Deck in city.layout.decks.values():
		if deck.outline.size() == 4:
			continue
		for i in 6:
			var title := "%s, kierunek %d" % [deck.id, i * 60]
			await _drop(deck, i * TAU / 6)
			var lowest := INF
			for step in 240:
				await steps(1)
				lowest = minf(lowest, rider.global_position.y)
				if rider.mount or (rider.is_on_floor() and city.carries(rider.global_position)):
					break
			if rider.is_on_floor() and rider.mount == null:
				continue  # wylądował na niższej platformie
			check(rider.mount == dragon, "%s: smok nie złapał" % title)
			check(lowest > 35.0, "%s: złapał dopiero na %.0f m" % [title, lowest])
			if rider.mount == null:
				continue
			var before := dragon.global_position
			await steps(90)
			var way := (dragon.global_position - before).length()
			check(dragon.is_flying() and way > 12.0, "%s: utknął, %.1f m" % [title, way])
			dragon.pilot = null
			rider.mount = null
			(rider.get_node("Shape") as CollisionShape3D).disabled = false
	check(rescues.size() > 8 and false not in rescues, "ratunki: %s" % [rescues])
	await _stop()


func test_wind_carries_back_when_dragon_is_wary() -> void:
	await _start()
	_sail()
	await _drop(city.layout.decks[&"market"], 0.4)
	await steps(240)
	check(rescues == [false], "wiatr nie pomógł: %s" % [rescues])
	check(rider.is_on_floor() and city.carries(rider.global_position), "nie wrócił na miasto")
	await _stop()


func test_nobody_is_rescued_on_an_island() -> void:
	await _start()
	dragon.taming.tame_now()
	rider.global_position += Vector3.UP * 60.0
	await steps(260)
	check(rescues.is_empty() and rider.mount == null, "smok złapał gracza, który nie był w mieście")
	await _stop()


func test_dragon_lands_on_the_pier_of_a_moving_city() -> void:
	await _start()
	dragon.taming.tame_now()
	_sail()
	for id: StringName in [&"market", &"tower", &"pier_west", &"harbour"]:
		await _stand(city.layout.decks[id].at + Vector3(3.0, 0, 3.0))
		rider.call_dragon()
		check(dragon.autopilot.is_active, "%s: smok nie usłyszał" % id)
		var time := -1.0
		for i in 1500:
			await steps(1)
			if not dragon.autopilot.is_active:
				time = i / 60.0
				break
		check(time > 0.0 and time < 24.0, "%s: leciał %.0f s" % [id, time])
		await steps(60)
		var deck := city.layout.deck_at(dragon.global_position - city.global_position)
		var place := deck.id if deck else &"powietrze"
		check(String(place).begins_with("pier"), "%s: wylądował tu: %s" % [id, place])
		check(not dragon.is_flying(), "%s: nadal leci" % id)
		dragon.global_position = Vector3(0, 60, 0)
		await steps(2)
	await _stop()


func test_city_and_its_guests_survive_restart() -> void:
	await _start(PATH)
	(main.get_node("SaveGame") as SaveGame).forget()
	await _stop()
	await _start(PATH)
	city.route.restore([900.0, 0.0])
	await steps(2)
	await _stand(Vector3(4, 0, 6))
	check(city.is_known, "miasto nieznane, choć gracz na nim stoi")
	var spot := rider.global_position - city.global_position
	(main.get_node("SaveGame") as SaveGame).save()
	await _stop()
	await _start(PATH)
	check(absf(city.route.travelled - 900.0) < 5.0, "miasto zaczęło od nowa")
	check(city.is_known, "miasto zapomniane")
	var now := rider.global_position - city.global_position
	check(now.distance_to(spot) < 0.6, "gracz przesunął się o %.1f m" % now.distance_to(spot))
	await steps(30)
	check(rider.is_on_floor() and city.carries(rider.global_position), "gracz spadł po wczytaniu")
	(main.get_node("SaveGame") as SaveGame).forget()
	await _stop()
	for ending: String in ["", ".kopia", ".stary", ".nowy"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)
