extends TestCase
## Podniebne wyspy: teren, rośliny, lądowanie, ratowanie spadających i zapis.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-wyspy.json"
const MEADOW := Vector3(-14, 4, 27)

var main: Node
var rider: Rider
var isle: SkyIsle


func _start(path: String = "") -> void:
	main = MAIN.instantiate()
	main.save_path = path
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	for id in [1, 2]:
		main.get_node("World/Rider%d" % id).dragon.is_look_chosen = true
	isle = tree.get_first_node_in_group("sky_isle")
	await steps(3)


func _stop() -> void:
	for key: Key in [KEY_C, KEY_E, KEY_R]:
		set_key(key, false)
	main.free()
	await tree.process_frame


func _stand(local: Vector3) -> void:
	rider.global_position = isle.global_position + local
	rider.velocity = Vector3.ZERO


## Ruiny i dzikie smoki stoją na ziemi, ale nią nie są.
func _is_thing(body: Node) -> bool:
	return isle.ruins.is_ancestor_of(body) or isle.colony.is_ancestor_of(body)


func test_ground_matches_what_you_stand_on() -> void:
	await _start()
	var space := isle.get_world_3d().direct_space_state
	var worst := 0.0
	for i in 300:
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 300.0) * 58.0
		if isle.ground.reach(spot.x, spot.y) > 0.9:
			continue
		var high := isle.global_position + Vector3(spot.x, 60, spot.y)
		var hit := space.intersect_ray(
			PhysicsRayQueryParameters3D.create(high, high + Vector3.DOWN * 90.0, 1)
		)
		check(not hit.is_empty(), "dziura w wyspie: %s" % spot)
		if not hit.is_empty() and not _is_thing(hit.collider):
			worst = maxf(worst, absf(hit.position.y - isle.ground_at(high)))
			check(hit.normal.y > 0.0, "ziemia jest do góry nogami: %s" % spot)
	check(worst < 0.05, "ziemia różni się od wyliczonej o %.2f m" % worst)
	await _stop()


func test_plants_grow_on_the_isle_and_leave_room() -> void:
	await _start()
	check(isle.plants["cherry"].size() >= 50, "wiśni jest %d" % isle.plants["cherry"].size())
	for spot in isle.plants["cherry"]:
		check(isle.ground.water_gap(Vector2(spot.x, spot.z)) > 0.0, "wiśnia w wodzie: %s" % spot)
		for gap in isle.style.clearings:
			var away := Vector2(spot.x - gap.x, spot.z - gap.y).length()
			check(away >= gap.z, "wiśnia na polanie: %s" % spot)
	await _stop()


func test_isle_is_far_from_the_city_way() -> void:
	await _start()
	var city := SkyCity.of(tree)
	for sky: SkyIsle in tree.get_nodes_in_group("sky_isle"):
		var here := Vector2(sky.global_position.x, sky.global_position.z)
		var closest := INF
		for i in 400:
			var spot := city.route.at(city.route.length() * i / 400.0)
			closest = minf(closest, here.distance_to(Vector2(spot.x, spot.z)))
		var room := SkyCity.REACH + sky.style.radius * 1.3 + 30.0
		check(closest > room, "miasto przepływa %.0f m od wyspy %s" % [closest, sky.name])
	await _stop()


func test_visit_is_noticed_and_saved() -> void:
	await _start(PATH)
	check(not isle.discovered, "wyspa jest odkryta od początku")
	_stand(MEADOW)
	await steps(60)
	check(rider.is_on_floor(), "gracz nie stoi na łące")
	check(isle.discovered, "wizyta się nie liczy")
	var save: SaveGame = main.get_node("SaveGame")
	check(save.save(), "zapis się nie udał")
	await _stop()
	await _start(PATH)
	await steps(30)
	check(isle.discovered, "po wczytaniu wyspa jest nieodkryta")
	check(isle.carries(rider.global_position), "gracz nie wrócił na wyspę")
	await _stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_dragon_comes_to_the_meadow() -> void:
	await _start()
	rider.dragon.taming.tame_now()
	_stand(MEADOW)
	await steps(60)
	rider.call_dragon()
	for i in 200:
		await steps(10)
		if not rider.dragon.autopilot.is_active:
			break
	check(not rider.dragon.autopilot.is_active, "smok nie doleciał")
	check(isle.carries(rider.dragon.global_position), "smok nie wylądował na wyspie")
	await _stop()


func test_falling_rider_is_saved() -> void:
	for is_tame: bool in [true, false]:
		await _start()
		if is_tame:
			rider.dragon.taming.tame_now()
		_stand(MEADOW)
		await steps(60)
		rider.global_position = isle.global_position + Vector3(-90, 0, 0)
		await steps(260)
		if is_tame:
			check(rider.mount == rider.dragon, "smok nie złapał gracza")
		else:
			check(isle.carries(rider.global_position), "wiatr nie odniósł gracza na łąkę")
		await _stop()


func test_airship_lands_on_the_meadow() -> void:
	await _start()
	var boat: SkyBoat = main.get_node("World/SkyBoat1")
	rider.sailor.board(boat)
	boat.global_position = isle.global_position + MEADOW + Vector3.UP * 8.0
	set_key(KEY_C, true)
	await steps(240)
	set_key(KEY_C, false)
	await steps(20)
	check(boat.is_landed, "łódka nie usiadła na łące")
	set_key(KEY_E, true)
	await steps(2)
	set_key(KEY_E, false)
	await steps(40)
	check(rider.sailor.boat == null and rider.is_on_floor(), "gracz nie wysiadł na łące")
	await _stop()
