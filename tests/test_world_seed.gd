extends TestCase

const SEEDS: Array[int] = [1, 7, 42, 2024, 31337]

var main: Node


func _start(number: int) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.world_seed = number
	tree.root.add_child(main)
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _islands() -> Array[Node]:
	return tree.get_nodes_in_group("island")


func _peaks() -> Array:
	return _islands().map(func(isle: Island) -> Array: return isle.shape.peaks)


func test_seed_zero_keeps_handmade_world() -> void:
	await _start(0)
	for isle: Island in _islands():
		check(isle.shape.resource_path != "", "%s ma podmieniony kształt" % isle.title)
	await _stop()


func test_same_seed_gives_same_world_and_other_seed_another() -> void:
	var worlds: Array[Array] = []
	var trees: Array[PackedVector3Array] = []
	for number: int in [42, 42, 43]:
		Island._known.clear()
		await _start(number)
		worlds.append(_peaks())
		trees.append((main.get_node("World/Island") as Island).plants["oak"])
		await _stop()
	check(worlds[0] == worlds[1], "to samo ziarno dało inne góry")
	check(trees[0] == trees[1], "to samo ziarno dało inny las")
	check(worlds[0] != worlds[2], "inne ziarno dało te same góry")
	check(trees[0] != trees[2], "inne ziarno dało ten sam las")


func test_words_and_numbers_are_valid_seeds() -> void:
	check(WorldSeed.from_text("123") == 123, "liczba")
	var word := WorldSeed.from_text("smok")
	check(word == WorldSeed.from_text("smok"), "słowo")
	check(word > 0, "słowo dało zero")
	check(WorldSeed.from_text("losowy") > 0, "losowe ziarno")


func test_every_seeded_world_is_playable() -> void:
	for number in SEEDS:
		await _start(number)
		for isle: Island in _islands():
			_check_island(isle, "ziarno %d, %s" % [number, isle.title])
		_check_places("ziarno %d" % number)
		await _stop()


func _check_island(isle: Island, label: String) -> void:
	var meadow := Vector2(isle.shape.meadow.x, isle.shape.meadow.y)
	for i in isle.shape.peaks.size():
		var peak := isle.shape.peaks[i]
		var top := isle.local_height(peak.x, peak.y)
		check(top > 8.0, "%s: szczyt %d ma tylko %s m" % [label, i, top])
	for path: PackedVector2Array in [isle.river, isle.lava]:
		if path.is_empty():
			continue
		if path == isle.river:
			check(path.size() > 20, "%s: rzeka ma tylko %d kroków" % [label, path.size()])
		var end := path[path.size() - 1]
		check(isle.local_height(end.x, end.y) < 0.0, "%s: rzeka nie wpada do morza" % label)
		for spot in path:
			if spot.distance_to(meadow) < 34.0:
				check(false, "%s: rzeka płynie przez równinę" % label)
				break
	for item in isle.climate.extras:
		check(not isle.plants[item.model].is_empty(), "%s: brak %s" % [label, item.model])


func _check_places(label: String) -> void:
	var start: Island = main.get_node("World/Island")
	for i in start.shape.peaks.size():
		var peak := start.shape.peaks[i]
		var gap := INF
		for torch: Node3D in tree.get_nodes_in_group("torch"):
			var local := torch.global_position - start.global_position
			gap = minf(gap, Vector2(local.x - peak.x, local.z - peak.y).length())
		check(gap < 1.0, "%s: szczyt %d bez znicza" % [label, i])
	var ice: Island = main.get_node("World/IceIsland")
	for title: String in ["Geyser1", "Geyser2", "Geyser3", "IceCave"]:
		var spot: Vector3 = main.get_node("World/" + title).global_position
		check(ice.height_at(spot) > 1.0, "%s: %s w morzu" % [label, title])
		var local := spot - ice.global_position
		var gap := ice.distance_to_flow(Vector2(local.x, local.z))
		check(gap > 8.0, "%s: %s w rzece" % [label, title])
	var hot: Island = main.get_node("World/VolcanoIsland")
	var volcano: Node3D = main.get_node("World/Volcano")
	var crater := hot.shape.peaks[0]
	var away := volcano.global_position - hot.global_position - Vector3(crater.x, 0, crater.y)
	check(Vector2(away.x, away.z).length() < 1.0, "%s: lawa poza kraterem" % label)
	var raiders: Village = main.get_node("World/VikingRaiders")
	check(raiders.global_position.y > 1.0, "%s: obóz wikingów w morzu" % label)
	for id in [1, 2]:
		var rider: Rider = main.get_node("World/Rider%d" % id)
		var ground := start.height_at(rider.global_position)
		check(ground > 2.0, "%s: gracz %d startuje w wodzie" % [label, id])


func test_quests_can_be_finished_in_seeded_world() -> void:
	await _start(2024)
	for torch: Torch in tree.get_nodes_in_group("torch"):
		for i in int(torch.ignite_time * 60) + 10:
			torch.receive_power(&"fire")
			await steps(1)
	var lit := tree.get_nodes_in_group("torch").filter(func(t: Torch) -> bool: return t.is_lit)
	check(lit.size() == 5, "zapalone znicze: %d" % lit.size())
	var cave: Node3D = main.get_node("World/IceCave")
	var from := cave.global_transform * Vector3(0, 1.4, 9)
	var to := cave.global_transform * Vector3(0, 1.4, -9)
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := cave.get_world_3d().direct_space_state.intersect_ray(ray)
	check(hit.is_empty(), "przejście przez jaskinię jest zablokowane")
	await _stop()
