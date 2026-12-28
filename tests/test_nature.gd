extends TestCase

var main: Node


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _islands() -> Array[Island]:
	var found: Array[Island] = []
	for isle in tree.get_nodes_in_group("island"):
		found.append(isle)
	return found


func test_rivers_run_downhill_to_the_sea() -> void:
	await _start()
	for isle in _islands():
		check(isle.river.size() > 20, "%s nie ma rzeki" % isle.title)
		var end := isle.river[isle.river.size() - 1]
		check(isle._local_height(end.x, end.y) < 0.0, "%s: rzeka nie wpada do morza" % isle.title)
		var climbs := 0
		for i in isle.river.size() - 1:
			var here := isle._local_height(isle.river[i].x, isle.river[i].y)
			var next := isle._local_height(isle.river[i + 1].x, isle.river[i + 1].y)
			climbs += int(next > here + 0.3)
		check(climbs <= isle.river.size() / 10, "%s: rzeka %d razy pod górę" % [isle.title, climbs])
	await _stop()


func test_rivers_avoid_villages() -> void:
	await _start()
	for isle in _islands():
		var middle := Vector2(isle.shape.meadow.x, isle.shape.meadow.y)
		for spot in isle.river:
			check(spot.distance_to(middle) > 34.0, "%s: rzeka w wiosce" % isle.title)
	await _stop()


func test_lava_reaches_the_sea_only_on_volcano_island() -> void:
	await _start()
	for isle in _islands():
		check((isle.lava.size() > 0) == (isle.title == "Wyspa Wulkanu"), "%s: lawa" % isle.title)
	await _stop()


func test_whale_jumps_out_and_falls_back() -> void:
	await _start()
	var whale: Whale = main.get_node("World/Whale1")
	whale.jump()
	var top := -INF
	for i in int(Whale.JUMP_TIME * 60) + 10:
		await steps(1)
		if whale._body.visible:
			top = maxf(top, whale._body.position.y)
	check(top > 5.0, "wieloryb wyskoczył na %s m" % top)
	check(not whale._body.visible, "wieloryb został nad wodą")
	await _stop()


func test_rider_can_walk_through_ice_cave() -> void:
	await _start()
	var cave: Node3D = main.get_node("World/IceCave")
	var space := cave.get_world_3d().direct_space_state
	var from := cave.global_transform * Vector3(0, 1.4, 9)
	var to := cave.global_transform * Vector3(0, 1.4, -9)
	var through := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	check(through.is_empty(), "przejście jest zablokowane")
	var up := PhysicsRayQueryParameters3D.create(from - Vector3.UP, from + Vector3.UP * 12, 1)
	up.from = cave.global_transform * Vector3(0, 1.4, 0)
	up.to = up.from + Vector3.UP * 12
	up.hit_back_faces = true
	check(not space.intersect_ray(up).is_empty(), "jaskinia nie ma sufitu")
	await _stop()


func test_villages_mix_house_kinds() -> void:
	await _start()
	for name: String in ["IslanderVillage", "VikingVillage"]:
		var village: Village = main.get_node("World/" + name)
		var special := village.culture.other_houses[0].model.resource_path.get_file().get_basename()
		var found := village.find_child(special.capitalize(), true, false)
		check(found != null, "%s: brak domu %s" % [name, special])
	await _stop()
