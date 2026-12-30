extends TestCase
## Kosze i liny powietrznego miasta oraz quest burmistrza z palnikami.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-palniki.json"

var main: Node
var city: SkyCity
var one: Rider
var two: Rider
var quests: QuestLog


func _start(path: String = "", players: int = 1) -> void:
	main = MAIN.instantiate()
	main.save_path = path
	tree.root.add_child(main)
	city = main.get_node("World/SkyCity")
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	quests = main.get_node("Quests")
	for rider: Rider in [one, two]:
		rider.dragon.is_look_chosen = true
	main.set_players(players)
	for person in (city.get_node("Village") as SkyVillage).villagers:
		person.collision_layer = 0
	await steps(3)


func _stop() -> void:
	for key: Key in [KEY_E, KEY_SPACE, KEY_F]:
		set_key(key, false)
	main.free()
	await tree.process_frame


func _sail() -> void:
	city.route.rest = 0.0
	city.route.speed = SkyRoute.SPEED


func _stand(rider: Rider, spot: Vector3) -> void:
	rider.global_position = city.global_position + spot + Vector3.UP * 0.2
	rider.velocity = Vector3.ZERO
	rider.reset_physics_interpolation()
	await steps(20)


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _rides(kind: Variant) -> Array:
	return city.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind))


func _deck_of(rider: Rider) -> StringName:
	var deck := city.layout.deck_at(rider.global_position - city.global_position)
	return deck.id if deck else &""


func _local(rider: Rider) -> Vector3:
	return rider.global_position - city.global_position


func test_every_zip_line_carries_to_the_lower_deck() -> void:
	await _start()
	_sail()
	var lines := _rides(SkyZip)
	check(lines.size() == 3, "lin jest %d" % lines.size())
	for zip: SkyZip in lines:
		var foot := zip.line.start + Vector3.DOWN * SkyLayout.ZIP_START
		await _stand(one, foot + Vector3(0.9, 0, 0.9))
		var goal := city.layout.deck_at(zip.line.end).id
		check(_deck_of(one) != goal, "lina nie prowadzi na inną platformę")
		await _tap(KEY_E)
		check(one.carrier == zip, "gracz nie złapał liny z %s" % foot)
		var space := city.get_world_3d().direct_space_state
		var ray := PhysicsRayQueryParameters3D.new()
		var last := one.global_position + Vector3.UP
		for i in 1500:
			await steps(1)
			var here := one.global_position + Vector3.UP
			ray.from = last + city.drift
			ray.to = here
			ray.collision_mask = 1
			var hit := space.intersect_ray(ray)
			check(hit.is_empty(), "lina do %s przechodzi przez %s" % [goal, _local(one).round()])
			last = here
			if one.carrier == null or not hit.is_empty():
				break
		await steps(60)
		check(one.is_on_floor(), "gracz nie stoi po zjeździe")
		check(_deck_of(one) == goal, "koniec w %s, nie w %s" % [_deck_of(one), goal])
	await _stop()


func test_letting_go_calls_the_dragon() -> void:
	await _start()
	one.dragon.taming.tame_now()
	var zip: SkyZip = _rides(SkyZip)[0]
	await _stand(one, zip.line.start + Vector3.DOWN * SkyLayout.ZIP_START + Vector3(0.9, 0, 0.9))
	await _tap(KEY_E)
	await steps(150)
	check(one.carrier == zip and one.mount == null, "gracz nie jedzie po linie")
	await _tap(KEY_SPACE)
	check(one.carrier == null, "skok nie puszcza liny")
	await steps(240)
	check(one.mount == one.dragon, "smok nie złapał gracza, który puścił linę")
	await _stop()


func test_lifts_go_both_ways_with_two_riders() -> void:
	await _start("", 2)
	_sail()
	var lifts := _rides(SkyLift)
	check(lifts.size() == 2, "koszy jest %d" % lifts.size())
	for lift: SkyLift in lifts:
		for stop: int in [0, 1]:
			await _stand(one, lift.line.stands[stop])
			await _stand(two, lift.line.stands[stop] + Vector3(0.5, 0, 0.5))
			await _tap(KEY_E)
			lift._use(two, stop)
			check(one.carrier == lift and two.carrier == lift, "nie wsiedli obaj")
			for i in 1500:
				await steps(1)
				if one.carrier == null:
					break
			await steps(30)
			var there := city.layout.deck_at(lift.line.stands[1 - stop]).id
			for rider: Rider in [one, two]:
				check(rider.is_on_floor(), "%s nie stoi" % rider.name)
				check(_deck_of(rider) == there, "%s jest w: %s" % [rider.name, _deck_of(rider)])
	await _stop()


func test_empty_basket_comes_when_called() -> void:
	await _start()
	var lift: SkyLift = _rides(SkyLift)[1]
	await _stand(one, lift.line.stands[1])
	check(Usable.nearest(one) != null, "nie da się przywołać kosza")
	await _tap(KEY_E)
	check(one.carrier == null and lift.goal == 1, "kosz nie rusza na wezwanie")
	await steps(1200)
	check(lift.is_at(1), "kosz nie przyjechał")
	await _stop()


func test_ways_and_bellows_are_free() -> void:
	await _start()
	var spots: Array[Vector3] = []
	for one_bellows in city.plight.bellows:
		spots.append(one_bellows.position)
	for line in city.layout.lifts:
		spots.append_array(line.stands)
	for line in city.layout.zips:
		spots.append(line.start + Vector3.DOWN * SkyLayout.ZIP_START)
		spots.append(line.end + Vector3.DOWN * SkyLayout.ZIP_END)
	spots.append(city.mayor.position)
	for spot in spots:
		check(
			is_equal_approx(city.layout.height_at(spot, 0.6), spot.y), "poza platformą: %s" % spot
		)
		for block in city.furniture.blocks:
			var gap := Vector2(spot.x - block.x, spot.z - block.y).length()
			var is_free := gap < 0.1 or gap > block.z + 0.6
			check(is_free, "%s: za blisko %s" % [spot.round(), block.round()])
	await _stop()


func test_mayor_starts_the_trouble_and_bellows_save_the_city() -> void:
	await _start()
	var plight := city.plight
	check(plight.bellows.size() == 5, "miechów jest %d" % plight.bellows.size())
	await _stand(one, city.mayor.position + Vector3(0.5, 0, 2.0))
	check(Usable.nearest(one) == city.mayor, "burmistrz nie rozmawia")
	await _tap(KEY_E)
	check(plight.mood == SkyPlight.Mood.SINKING and plight.left() == 5, "palniki nie zgasły")
	check(quests.current().id == &"balloons", "nie widać questa burmistrza")
	var before := city.global_position.y
	await steps(300)
	check(city.global_position.y < before - 0.1, "miasto nie opada")
	check(one.is_on_floor(), "gracz stracił deski")
	plight.depth = SkyPlight.LOWEST - 0.01
	await steps(120)
	check(plight.depth == SkyPlight.LOWEST, "miasto opada bez końca")
	for bellows in plight.bellows:
		await _stand(one, bellows.position + Vector3(0.4, 0, 1.6))
		check(Usable.nearest(one) == bellows, "miech %s jest poza zasięgiem" % bellows.deck_id)
		for i in SkyBellows.PUMPS:
			check(not bellows.is_lit, "palnik zapłonął za wcześnie")
			await _tap(KEY_E)
			await steps(40)
		check(bellows.is_lit, "miech nie rozpalił palnika %s" % bellows.deck_id)
	check(plight.mood == SkyPlight.Mood.SAVED, "miasto nie jest uratowane")
	check(quests.progress(quests.quests[4]) == 5, "quest nie jest skończony")
	for rider: Rider in [one, two]:
		check(rider.profile.bag.count(SkyPlight.REWARD) == 1, "brak czapki kapitana")
	await steps(int(SkyPlight.LOWEST / SkyPlight.RISE * 60) + 30)
	check(plight.depth == 0.0, "miasto nie wróciło na swoją wysokość")
	await _stand(one, city.mayor.position + Vector3(0.5, 0, 2.0))
	await _tap(KEY_E)
	check(plight.mood == SkyPlight.Mood.SAVED, "kłopot zaczął się drugi raz")
	await _stop()


func test_dragon_fire_lights_every_burner() -> void:
	await _start()
	one.dragon.taming.tame_now()
	city.plight.begin()
	await steps(5)
	one.global_position = one.dragon.global_position
	one.mount_up()
	for bellows in city.plight.bellows:
		var burner := bellows.power_point()
		for turn in 8:  # któryś kierunek nadlotu musi być wolny
			var away := Vector3(9, 0, 0).rotated(Vector3.UP, turn * TAU / 8)
			one.dragon.start_flying_at(burner + away, burner)
			set_key(KEY_F, true)
			for i in 90:
				one.dragon.global_position = burner + away + Vector3.DOWN * 1.2
				one.dragon.velocity = Vector3.ZERO
				one.dragon.rotation = Vector3(0, atan2(away.x, away.z), 0)
				await steps(1)
			set_key(KEY_F, false)
			await steps(5)
			if bellows.is_lit:
				break
		check(bellows.is_lit, "ogień nie rozpala palnika %s" % bellows.deck_id)
	await _stop()


func test_trouble_and_ride_survive_saving() -> void:
	forget_save(PATH)
	await _start(PATH)
	one.resting = false  # nowa gra zaczyna się od wyboru rasy
	city.plight.begin()
	city.plight.bellows[2]._ignite()
	city.plight.depth = 4.0
	await steps(3)
	var zip: SkyZip = _rides(SkyZip)[0]
	await _stand(one, zip.line.start + Vector3.DOWN * SkyLayout.ZIP_START + Vector3(0.9, 0, 0.9))
	await _tap(KEY_E)
	await steps(150)
	check(one.carrier == zip, "gracz nie jedzie")
	check(quests.progress(quests.quests[4]) == 1, "palnik liczy się źle przed zapisem")
	check((main.get_node("SaveGame") as SaveGame).save(), "zapis się nie udał")
	await _stop()
	await _start(PATH)
	check(city.plight.mood == SkyPlight.Mood.SINKING, "kłopot zniknął")
	check(city.plight.left() == 4 and city.plight.bellows[2].is_lit, "zapomniane palniki")
	check(city.plight.depth > 3.9, "miasto wróciło na górę")
	var done := quests.progress(quests.quests[4])
	check(done == 1, "quest pamięta palników: %d" % done)
	await steps(60)
	check(one.is_on_floor() and _deck_of(one) == &"harbour", "gracz nie stoi przy końcu liny")
	await _stop()
	forget_save(PATH)
