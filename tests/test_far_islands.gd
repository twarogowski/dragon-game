extends TestCase
## Daleka wyspa ma być jedną rzadką siatką lądu i jedną morza, a jej kawałki mają wtedy znikać.

const MAIN: PackedScene = preload("res://scenes/main.tscn")


func test_every_island_has_a_light_far_version() -> void:
	var main: Node = MAIN.instantiate()
	tree.root.add_child(main)
	await steps(3)
	var checked := 0
	for island in main.get_node("World").get_children():
		if island is not Island:
			continue
		checked += 1
		var far: Array[Node] = []
		var pieces := 0
		for part: MeshInstance3D in island._parts.find_children(
			"*", "MeshInstance3D", false, false
		):
			if part.visibility_range_begin == Island.FAR:
				far.append(part)
			elif part.visibility_parent != NodePath():
				pieces += 1
				check(part.get_node(part.visibility_parent) in far, "kawałek bez dalekiej wersji")
		check(far.size() == 2, "%s ma dalekich siatek: %d" % [island.name, far.size()])
		check(pieces > 100, "%s ma kawałków: %d" % [island.name, pieces])
		var faces: int = far[0].mesh.get_faces().size() / 3
		check(faces < 10000, "daleki ląd ma %d trójkątów" % faces)
	check(checked == 6, "sprawdzono wysp: %d" % checked)
	main.free()
	await tree.process_frame
