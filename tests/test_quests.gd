extends TestCase

var main: Node
var one: Dragon
var quests: QuestLog


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Dragon1")
	quests = main.get_node("Quests")
	await steps(10)


func _stop() -> void:
	set_key(KEY_F, false)
	main.free()
	await tree.process_frame


func _torches() -> Array[Torch]:
	var found: Array[Torch] = []
	for node in tree.get_nodes_in_group("torch"):
		found.append(node)
	return found


## Stawia smoka gracza 1 na szczycie, przodem do znicza.
func _face(torch: Torch) -> void:
	var rider: Rider = main.get_node("World/Rider1")
	one.taming.tame_now()
	rider.global_position = one.global_position
	if rider.mount == null:
		rider.mount_up()
	one.global_position = torch.global_position + Vector3(0, 0.3, 9)
	one.rotation = Vector3.ZERO
	await steps(20)


func test_dragon_fire_lights_torch() -> void:
	await _start()
	var torch := _torches()[0]
	await _face(torch)
	set_key(KEY_F, true)
	await steps(10)
	check(not torch.is_lit, "znicz zapalił się od razu")
	await steps(80)
	check(torch.is_lit, "ogień nie zapalił znicza")
	check(quests.progress(quests.quests[1]) == 1, "quest nie zaliczył znicza")
	await _stop()


func test_lightning_does_not_light_torch() -> void:
	await _start()
	var torch := _torches()[0]
	var hints := [0]
	torch.wrong_power.connect(func() -> void: hints[0] += 1)
	await _face(torch)
	one.next_power()
	set_key(KEY_F, true)
	await steps(120)
	check(not torch.is_lit, "iskry zapaliły znicz")
	check(hints[0] == 1, "podpowiedzi: %d" % hints[0])
	await _stop()


func test_all_torches_finish_quest_once_and_reward_both() -> void:
	await _start()
	var finished: Array[StringName] = []
	quests.quest_finished.connect(func(quest: Quest) -> void: finished.append(quest.id))
	var profile: PlayerProfile = main.get_node("Profile2")
	for torch in _torches():
		torch.ignite()
		torch.ignite()
	check(finished == [&"torches"], "ukończone: %s" % [finished])
	check(profile.dragon.level > 1, "drugi gracz nie dostał nagrody")
	var level := profile.dragon.level
	var xp := profile.dragon.xp
	quests.advance(&"torches")
	check(profile.dragon.level == level and profile.dragon.xp == xp, "nagroda dwa razy")
	check(quests.current().id == &"taming", "oswajanie zniknęło z listy")
	await _stop()


func test_whole_story_ends_with_victory() -> void:
	await _start()
	var wins := [0]
	quests.all_finished.connect(func() -> void: wins[0] += 1)
	for id in [1, 2]:
		var profile: PlayerProfile = main.get_node("Profile%d" % id)
		var dragon: Dragon = main.get_node("World/Dragon%d" % id)
		profile.fish = dragon.taming.fish_needed
		for i in dragon.taming.fish_needed:
			dragon.taming.feed(profile)
	check(quests.current().id == &"torches", "oswojenie nie kończy questa")
	for torch in _torches():
		torch.ignite()
	check(wins[0] == 0, "zwycięstwo bez odkrywania wysp")
	for i in 5:
		quests.advance(&"explorers")
	for i in 7:
		quests.advance(&"portals")
	for i in 5:
		quests.advance(&"balloons")
	check(wins[0] == 1 and quests.current() == null, "brak zwycięstwa")
	await steps(5)
	await _stop()


func test_summits_are_flat_enough_to_land() -> void:
	await _start()
	var island: Island = main.get_node("World/Island")
	check(_torches().size() == island.shape.peaks.size(), "zniczy: %d" % _torches().size())
	for torch in _torches():
		for turn in 8:
			var side := Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8) * 5.0
			var y := island.height_at(torch.global_position + side)
			check(absf(y - torch.global_position.y) < 0.6, "%s stoi krzywo: %s" % [torch.name, y])
	await _stop()
