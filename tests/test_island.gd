extends TestCase

var main: Node
var island: Island


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	island = main.get_node("World/Island")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func test_collision_matches_height() -> void:
	await _start()
	var space := (main.get_node("World") as Node3D).get_world_3d().direct_space_state
	for spot: Vector2 in [Vector2(20, 60), Vector2(-20, -100), Vector2(121, -88), Vector2(-63, 91)]:
		var y := island.height_at(Vector3(spot.x, 0, spot.y))
		var ray := PhysicsRayQueryParameters3D.create(
			Vector3(spot.x, 200, spot.y), Vector3(spot.x, -20, spot.y), 1
		)
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty(), "brak podłoża w %s" % spot)
		if not hit.is_empty():
			check(
				absf(hit.position.y - y) < 0.7,
				"%s: kolizja %s, teren %s" % [spot, hit.position.y, y]
			)
	await _stop()


func test_island_has_beach_sea_and_snowy_peak() -> void:
	await _start()
	check(island.height_at(Vector3(300, 0, 300)) < -3.0, "na rogu mapy nie ma morza")
	check(island.height_at(Vector3(0, 0, 35)) > island.climate.beach_height, "start jest na plaży")
	var top := 0.0
	for x in range(-60, 21, 4):
		for z in range(-160, -79, 4):
			top = maxf(top, island.height_at(Vector3(x, 0, z)))
	check(top > island.climate.snow_height, "żaden szczyt nie sięga śniegu: %s" % top)
	await _stop()


func test_objects_stand_on_the_ground() -> void:
	await _start()
	for node: Node3D in tree.get_nodes_in_group("on_ground"):
		for isle: Island in tree.get_nodes_in_group("island"):
			if not isle.contains(node.global_position):
				continue
			var ground := isle.height_at(node.global_position)
			var above := node.global_position.y - ground
			check(above > -0.5 and above < 25.0, "%s jest %s m nad ziemią" % [node.name, above])
			check(ground > 0.0 or node is XpRing, "%s w morzu" % node.name)
	await _stop()


func test_sea_surrounds_island_but_not_its_middle() -> void:
	await _start()
	var over_start := 0
	var pieces := 0
	for node in island.find_children("*", "MeshInstance3D", true, false):
		var plane := (node as MeshInstance3D).mesh as PlaneMesh
		if plane == null or node.visibility_range_begin == Island.FAR:
			continue  # daleki płat morza leży pod całą wyspą, ale z bliska go nie widać
		pieces += 1
		var middle := Vector2(plane.center_offset.x, plane.center_offset.z)
		if Rect2(middle - plane.size / 2, plane.size).has_point(Vector2(1, 36)):
			over_start += 1
		var waves: float = plane.material.get_shader_parameter("wave_height")
		check(waves == island.sea.wave_height, "ustawienia morza nie trafiły do wody")
	check(over_start == 0 and pieces > 40, "morze: %d nad łąką, %d kawałków" % [over_start, pieces])
	await _stop()


func test_islands_do_not_overlap_and_ocean_fills_the_gaps() -> void:
	await _start()
	var isles := tree.get_nodes_in_group("island")
	check(isles.size() == 6, "wysp: %d" % isles.size())
	for a: Island in isles:
		for b: Island in isles:
			if a != b:
				check(not b.contains(a.global_position), "%s nachodzi na %s" % [a.title, b.title])
				var gap := (a.global_position - b.global_position).abs()
				check(maxf(gap.x, gap.z) >= Island.SIZE, "mapy wysp nachodzą na siebie")
	var ocean: Ocean = main.get_node("World/Ocean")
	# Dalekie kwadraty są w jednej siatce, a bliższe mają po dwie: gęstą i rzadką.
	var cells: int = ocean.mesh.surface_get_array_len(0) / 6 + ocean.get_child_count() / 2
	check(cells == 4 * Ocean.REACH * Ocean.REACH - 4 * isles.size(), "kwadratów oceanu: %d" % cells)
	await _stop()


func test_volcano_has_crater_and_ice_island_has_snowy_village() -> void:
	await _start()
	var fire: Island = main.get_node("World/VolcanoIsland")
	var volcano: Node3D = main.get_node("World/Volcano")
	var rim := fire.height_at(volcano.global_position + Vector3(20, 0, 0))
	check(
		rim > volcano.global_position.y + 5.0,
		"nie ma krateru: brzeg %s, dno %s" % [rim, volcano.global_position.y]
	)
	var ice: Island = main.get_node("World/IceIsland")
	var village := Vector3(ice.shape.meadow.x, 0, ice.shape.meadow.y) + ice.global_position
	check(ice.height_at(village) >= ice.climate.snow_height, "wioska nie leży na śniegu")
	await _stop()


func test_flying_to_new_island_counts_once() -> void:
	await _start()
	var quests: QuestLog = main.get_node("Quests")
	var explorers := quests.quests[2]
	for id in [1, 2]:
		var rider: Rider = main.get_node("World/Rider%d" % id)
		var ice: Island = main.get_node("World/IceIsland")
		rider.global_position = ice.global_position + Vector3(-10, 30, 75)
		await steps(5)
	check(quests.progress(explorers) == 1, "odkryte wyspy: %d" % quests.progress(explorers))
	await _stop()
