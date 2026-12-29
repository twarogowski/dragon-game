extends TestCase
## Jesienna wyspa, dżungla i bagna: co na nich rośnie, kto mieszka i czy da się dolecieć.

var main: Node


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _isle(title: String) -> Island:
	return main.get_node("World/" + title)


func test_each_island_has_its_own_plants() -> void:
	await _start()
	var own := {"AutumnIsland": "pumpkin", "JungleIsland": "kapok", "SwampIsland": "mangrove"}
	for title: String in own:
		for other: Island in tree.get_nodes_in_group("island"):
			var grows: bool = (
				other.plants.has(own[title]) and not other.plants[own[title]].is_empty()
			)
			check(grows == (other.name == title), "%s na wyspie %s" % [own[title], other.title])
	await _stop()


func test_new_animals_live_in_good_places() -> void:
	await _start()
	for title: String in [
		"Deer", "AutumnBears", "Panthers", "JungleTurtles", "Crocodiles", "Frogs"
	]:
		var herd: Wildlife = main.get_node("World/" + title)
		check(herd.animals.size() == herd.count, "%s: %d sztuk" % [title, herd.animals.size()])
		for animal in herd.animals:
			check(herd._fits(animal.view.global_position), "%s stoi w złym miejscu" % title)
			check(animal.limbs.size() == 4, "%s ma %d nogi" % [title, animal.limbs.size()])
	await _stop()


func test_swamp_has_shallow_pools_with_lilies() -> void:
	await _start()
	var swamp := _isle("SwampIsland")
	check(swamp.plants["waterlily"].size() > 200, "mało nenufarów")
	for spot in swamp.plants["waterlily"]:
		var ground := swamp.local_height(spot.x, spot.z)
		check(ground < -0.3 and spot.y > 0.0, "nenufar nie leży na wodzie")
	var wet := 0
	for x in range(-120, 121, 10):
		for z in range(-120, 121, 10):
			wet += int(swamp.local_height(x, z) < 0.0)
	check(wet > 60 and wet < 450, "bajora: %d z 625 miejsc" % wet)
	await _stop()


func test_dragon_can_reach_every_corner_of_every_island() -> void:
	await _start()
	var dragon: Dragon = main.get_node("World/Dragon1")
	for isle: Island in tree.get_nodes_in_group("island"):
		var far := isle.global_position.length() + isle.shape.radius
		check(far < dragon.world_radius, "%s leży za granicą świata" % isle.title)
	await _stop()


func test_leaves_and_wisps_belong_to_their_islands() -> void:
	await _start()
	var rider: Rider = main.get_node("World/Rider1")
	var traveller: Traveller = main.get_node("World/Traveller1")
	for title: String in ["AutumnIsland", "SwampIsland", "Island"]:
		var isle := _isle(title)
		var meadow := isle.shape.meadow
		rider.global_position = isle.global_position + Vector3(meadow.x, 30, meadow.y)
		await steps(3)
		for kind in traveller._particles:
			var floats := traveller._particles[kind].emitting
			check(floats == (kind == isle.climate.air), "złe powietrze: %s" % isle.title)
	await _stop()


func test_arrow_leads_to_undiscovered_islands_only() -> void:
	await _start()
	var hud: PlayerHud = main.get_node("Hud/Player1")
	check(hud._island_hint() == "", "strzałka przeszkadza pieszemu")
	hud.rider.mount = hud.rider.dragon
	check("pod balonami" in hud._island_hint(), "strzałka nie prowadzi do miasta w pobliżu")
	SkyCity.of(tree).discover()
	check("w chmurach" in hud._island_hint(), "strzałka nie prowadzi do podniebnej wyspy")
	for sky: SkyIsle in tree.get_nodes_in_group("sky_isle"):
		sky.discover()
	check("Nieodkryta wyspa" in hud._island_hint(), "brak strzałki w locie")
	var volcano := _isle("VolcanoIsland")
	hud.camera.look_at(
		volcano.global_position * Vector3(1, 0, 1) + Vector3.UP * hud.camera.global_position.y
	)
	for isle: Island in tree.get_nodes_in_group("island"):
		isle.discovered = isle != volcano
	check("↑" in hud._island_hint(), "strzałka nie wskazuje wprost: %s" % hud._island_hint())
	hud.camera.rotate_y(PI / 2)
	check("→" in hud._island_hint(), "wyspa po prawej: %s" % hud._island_hint())
	volcano.discovered = true
	check(hud._island_hint() == "", "strzałka po odkryciu wszystkiego")
	hud.rider.mount = null
	await _stop()
