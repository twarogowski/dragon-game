extends TestCase
## Modele postaci, smoka i zwierząt: jedna ciągła skóra i ograniczona liczba trójkątów.

## Najwyżej tyle trójkątów. Starsze modele nie mogą mieć więcej, niż miały złożone z osobnych brył.
const LIMITS: Dictionary[String, int] = {
	"dragon": 13996,
	"rider": 6166,
	"islander_man": 9682,
	"islander_woman": 10014,
	"islander_warrior": 9158,
	"viking": 8952,
	"wizard": 8336,
	"elf": 8000,
	"elf_woman": 8000,
	"dwarf": 8000,
	"dwarf_smith": 8000,
	"dwarf_woman": 8000,
	"bear": 3684,
	"bird": 902,
	"crocodile": 4444,
	"deer": 2020,
	"eagle": 1688,
	"fox": 3572,
	"frog": 1160,
	"goose": 872,
	"panther": 3384,
	"seal": 2616,
	"turtle": 1432,
	"whale": 2018,
	"wolf": 3572,
}


func test_each_character_is_one_light_skin() -> void:
	for title: String in LIMITS:
		var model := _load(title)
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		if title == "dragon":  # wymienne rogi, grzbiet i ogon sprawdza test_dragon_look.gd
			parts = parts.filter(func(part: Node) -> bool: return part.name == &"DragonSkin")
		check(parts.size() == 1, "%s składa się z %d części" % [title, parts.size()])
		var part: MeshInstance3D = parts[0]
		check(part.skin != null, "%s nie jest przypięty do kości" % title)
		var triangles := 0
		for i in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(i)
			triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			check(arrays[Mesh.ARRAY_WEIGHTS] != null, "%s ma część bez kości" % title)
		check(triangles <= LIMITS[title], "%s ma %d trójkątów" % [title, triangles])
		model.free()


func test_bones_are_not_turned_in_the_model() -> void:
	for title: String in LIMITS:
		var model := _load(title)
		var skeleton := ModelRig.new(model).skeleton
		for i in skeleton.get_bone_count():
			var straight := skeleton.get_bone_rest(i).basis.is_equal_approx(Basis.IDENTITY)
			check(straight, "%s: kość %s jest obrócona" % [title, skeleton.get_bone_name(i)])
		model.free()


func test_arms_hang_down_and_hat_follows_the_head() -> void:
	var model := _load("rider")
	model.set_script(preload("res://scripts/rider_model.gd"))
	tree.root.add_child(model)
	var rider := model as RiderModel
	var hat := rider.place(&"Head")
	check(hat == rider.place(&"Head"), "każda czapka robi nowe miejsce na głowie")
	var skeleton := ModelRig.new(model).skeleton
	for i in 60:
		await tree.process_frame
	var shoulder := _bone(skeleton, "ArmR")
	var elbow := _bone(skeleton, "ForearmR")
	check(elbow.y < shoulder.y - 0.24, "ręka nie jest opuszczona")
	check(absf(elbow.x - shoulder.x) < 0.06, "ręka odstaje w bok")
	var standing := hat.global_position
	check(standing.distance_to(_bone(skeleton, "Head")) < 0.02, "czapka nie jest na głowie")
	rider.fallen = true
	for i in 60:
		await tree.process_frame
	check(hat.global_position.y < standing.y - 0.8, "czapka nie położyła się razem z postacią")
	model.queue_free()
	await tree.process_frame


func test_wings_and_legs_really_move() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	var eagles: Wildlife = main.get_node("World/Eagles")
	var eagle: Dictionary = eagles.animals[0]
	eagles._flap(eagle, 0.0, 0.0)
	var level := _bone(eagle.rig.skeleton, "Tip1").y
	eagles._flap(eagle, 0.6, 0.0)
	check(_bone(eagle.rig.skeleton, "Tip1").y > level + 0.2, "prawe skrzydło się nie unosi")
	check(_bone(eagle.rig.skeleton, "Tip2").y > level + 0.2, "lewe skrzydło się nie unosi")
	var wolves: Wildlife = main.get_node("World/Wolves")
	var wolf: Dictionary = wolves.animals[0]
	var lowest := INF
	var highest := -INF
	for i in 60:
		wolves._time += 1.0 / 60.0
		wolves._move_body(wolf, 1.0, true)
		var knee: Vector3 = (
			wolf.rig.skeleton.get_bone_global_pose(wolf.rig.skeleton.find_bone("Tip1")).origin
		)
		lowest = minf(lowest, knee.z)
		highest = maxf(highest, knee.z)
	check(highest - lowest > 0.1, "łapa wilka stoi w miejscu")
	main.queue_free()
	await tree.process_frame


func _bone(skeleton: Skeleton3D, bone: String) -> Vector3:
	var pose := skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return skeleton.global_transform * pose.origin


func _load(title: String) -> Node3D:
	return load("res://assets/models/%s.glb" % title).instantiate()
