extends TestCase

var main: Node


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func test_every_planned_species_grows() -> void:
	await _start()
	for isle: Island in tree.get_nodes_in_group("island"):
		var planned: Dictionary[String, int] = {}
		for item in isle.climate.extras:
			if item.low < 0.0:
				continue  # rafa i bazalt mają mało miejsca przy brzegu
			planned[item.model] = planned.get(item.model, 0) + item.count
		for title in planned:
			var grown := isle.plants[title].size()
			check(
				grown >= planned[title] * 0.6,
				"%s: %s %d z %d" % [isle.title, title, grown, planned[title]]
			)
	await _stop()


func test_islands_have_different_trees() -> void:
	var trees: Array[Array] = []
	for zone: String in ["temperate", "tropical", "arctic"]:
		var climate: ClimateZone = load("res://resources/world/%s.tres" % zone)
		var kinds: Array[String] = [climate.tree_model]
		for item in climate.extras:
			if item.trunk > 0.0 and item.model not in kinds:
				kinds.append(item.model)
		check(kinds.size() >= 3, "%s ma tylko %s" % [zone, kinds])
		trees.append(kinds)
	check("birch" in trees[0] and "birch" not in trees[1], "brzoza rośnie w tropikach")
	check("bamboo" in trees[1] and "bamboo" not in trees[2], "bambus rośnie w śniegu")


func test_willows_and_reeds_grow_by_the_river() -> void:
	await _start()
	var isle: Island = main.get_node("World/Island")
	for title: String in ["willow", "reeds"]:
		for spot in isle.plants[title]:
			var gap := INF
			for bank in isle.river:
				gap = minf(gap, bank.distance_to(Vector2(spot.x, spot.z)))
			check(gap < 16.0, "%s rośnie %s m od rzeki" % [title, gap])
	await _stop()


func test_plants_stand_on_the_ground() -> void:
	await _start()
	for isle: Island in tree.get_nodes_in_group("island"):
		for title in isle.plants:
			if title in ["boulder", "waterlily"]:
				continue  # góry lodowe i nenufary pływają
			var worst := 0.0
			for spot in isle.plants[title]:
				worst = maxf(worst, absf(spot.y - isle.local_height(spot.x, spot.z)))
			check(worst < 0.1, "%s: %s wisi %s m" % [isle.title, title, worst])
	await _stop()


func test_new_trees_stop_the_rider() -> void:
	await _start()
	var isle: Island = main.get_node("World/Island")
	var space := isle.get_world_3d().direct_space_state
	for title: String in ["oak", "birch", "willow"]:
		var trunk := isle.global_position + isle.plants[title][0] + Vector3.UP * 1.5
		var ray := PhysicsRayQueryParameters3D.create(trunk + Vector3(5, 0, 0), trunk)
		ray.collision_mask = 1 << (Island.TREE_LAYER - 1) | Island.TREE_LAYER
		check(not space.intersect_ray(ray).is_empty(), "%s przepuszcza jeźdźca" % title)
	await _stop()
