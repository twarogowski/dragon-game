extends TestCase


func test_main_scene_runs_and_reacts_to_keys() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Node = load(path).instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	var one: Node3D = main.get_node("Player1")
	var two: Node3D = main.get_node("Player2")
	var start_one := one.position
	var start_two := two.position
	set_key(KEY_D, true)
	for frame in 5:
		await tree.process_frame
	set_key(KEY_D, false)
	check(one.position.x > start_one.x, "gracz 1 się nie ruszył")
	check(two.position == start_two, "gracz 2 ruszył się klawiszem gracza 1")
	main.queue_free()
	await tree.process_frame
