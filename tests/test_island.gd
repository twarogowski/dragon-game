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
		var above := node.global_position.y - island.height_at(node.global_position)
		check(above > -0.5 and above < 25.0, "%s jest %s m nad ziemią" % [node.name, above])
		check(
			island.height_at(node.global_position) > 0.0 or node is XpRing, "%s w morzu" % node.name
		)
	await _stop()


func test_sea_surrounds_island_but_not_its_middle() -> void:
	await _start()
	var over_start := 0
	var area := 0.0
	for node in island.find_children("*", "MeshInstance3D", true, false):
		var plane := (node as MeshInstance3D).mesh as PlaneMesh
		if plane == null or not plane.material is ShaderMaterial:
			continue
		area += plane.size.x * plane.size.y
		var middle := Vector2(plane.center_offset.x, plane.center_offset.z)
		if Rect2(middle - plane.size / 2, plane.size).has_point(Vector2(1, 36)):
			over_start += 1
		var waves: float = plane.material.get_shader_parameter("wave_height")
		check(waves == island.sea.wave_height, "ustawienia morza nie trafiły do wody")
	check(over_start == 0, "morze jest rysowane pod łąką")
	check(area > 0.9 * Island.SEA_SIZE * Island.SEA_SIZE, "w morzu są dziury: %s m2" % area)
	await _stop()
