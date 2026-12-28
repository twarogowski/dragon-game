extends TestCase
## Rasy: wybór na ekranie, wygląd, małe premie i wioski elfów oraz krasnoludów.

const RACES := "res://resources/races/"

var main: Node
var rider: Rider
var other: Rider


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	other = main.get_node("World/Rider2")
	for person: Rider in [rider, other]:
		person.dragon.is_look_chosen = true
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _race(id: String) -> Race:
	return load(RACES + id + ".tres")


func _hips(of: Rider) -> float:
	var skeleton := ModelRig.new(of.model).skeleton
	var pose := skeleton.get_bone_global_pose(skeleton.find_bone(&"Hips"))
	return (skeleton.global_transform * pose.origin).y


func test_every_race_is_complete_and_only_a_bit_better() -> void:
	for race in RacePanel.RACES:
		check(race.title != "" and race.hint != "", "%s: brak opisu" % race.id)
		check(race.looks.size() == PlayerInput.PLAYER_COUNT, "%s: brak strojów" % race.id)
		check(
			race.resource_path == RACES + race.id + ".tres", "%s nie wczyta się z zapisu" % race.id
		)
		var perks := [race.jump, race.mana, race.stamina, race.experience]
		check(perks.any(func(perk: float) -> bool: return perk > 1.0), "%s: brak premii" % race.id)
		check(perks.max() <= 1.5 and perks.min() >= 1.0, "%s: za duże różnice" % race.id)


func test_players_pick_races_with_their_own_keys() -> void:
	await _start()
	check(not rider.resting, "wybór rasy otworzył się sam")
	main._choose_races()
	await steps(4)
	check(rider.resting and other.resting, "jeździec chodzi podczas wyboru")
	await _tap(KEY_S)
	check(rider.race == _race("elf"), "gracz 1 nie wybrał elfa")
	check(other.race == _race("human"), "gracz 1 zmienił rasę gracza 2")
	await _tap(KEY_UP)
	check(other.race == _race("dwarf"), "gracz 2 nie wybrał krasnoluda")
	await _tap(KEY_D)
	check(not rider.resting and other.resting, "zatwierdzenie nie działa osobno")
	check(rider.model.rotation.y == 0.0, "elf stoi tyłem do przodu")
	await _tap(KEY_RIGHT)
	check(not other.resting, "gracz 2 nie zatwierdził")
	await _stop()


func test_menu_key_does_not_confirm_the_choice_at_once() -> void:
	await _start()
	var menu: PauseMenu = main.get_node("Menu/PauseMenu")
	menu.open()
	menu.selected = 1
	set_key(KEY_D, true)
	menu.choose()
	await steps(3)
	set_key(KEY_D, false)
	check(not tree.paused and rider.resting, "wybór rasy od razu się zamknął")
	await _stop()


func test_new_model_keeps_clothes_and_effects() -> void:
	await _start()
	var bag := rider.profile.bag
	bag.coins = 1000
	bag.buy(load("res://resources/items/hat_wizard.tres"))
	bag.buy(load("res://resources/items/saddle_racing.tres"))
	rider.effects.apply(&"fire")
	rider.profile.race = _race("dwarf")
	await steps(3)
	check(rider.get_node("Model") == rider.model, "stary model został")
	check(rider.model.scene_file_path.ends_with("dwarf.glb"), "to nie krasnolud")
	check(rider.model.place(&"Head").get_child_count() == 1, "kapelusz zniknął")
	var saddles := rider.dragon.model.get_node("Dragon").find_children("*", "Node3D", false, false)
	saddles = saddles.filter(func(n: Node) -> bool: return n.scene_file_path != "")
	check(saddles.size() == 1, "siodeł jest %d" % saddles.size())
	var skin: MeshInstance3D = rider.model.find_children("*", "MeshInstance3D", true, false)[0]
	check(skin.material_overlay != null, "nowy model nie jest osmalony")
	await _stop()


func test_perks_change_the_rider() -> void:
	await _start()
	rider.profile.race = _race("human")
	var jump := rider.jump_height()
	var run := rider.sprint_time()
	var mana := rider.magic.max_mana()
	rider.profile.race = _race("elf")
	check(rider.jump_height() > jump and rider.magic.max_mana() > mana, "elf nie ma premii")
	check(rider.sprint_time() == run, "elf biega jak krasnolud")
	rider.profile.race = _race("dwarf")
	check(rider.sprint_time() > run and rider.jump_height() == jump, "zła premia krasnoluda")
	rider.get_hit(other)
	check(rider._dizzy < Rider.DIZZY_TIME, "krasnolud zatacza się jak człowiek")
	var before := rider.profile.rider.xp
	rider.profile.gain_xp(20)
	other.profile.gain_xp(20)
	check(
		other.profile.rider.xp > rider.profile.rider.xp - before, "człowiek nie uczy się szybciej"
	)
	await _stop()


func test_everyone_sits_on_the_saddle_at_the_same_height() -> void:
	await _start()
	rider.dragon.taming.tame_now()
	rider.mount_up()
	var heights: Array[float] = []
	for race in RacePanel.RACES:
		rider.profile.race = race
		await steps(2)
		heights.append(_hips(rider) - rider.global_position.y)
	check(heights.max() - heights.min() < 0.03, "biodra na wysokościach: %s" % [heights])
	await _stop()


func test_race_survives_saving_and_old_save_means_human() -> void:
	await _start()
	var save: SaveGame = main.get_node("SaveGame")
	rider.profile.race = _race("dwarf")
	var data := save._collect_player(1)
	rider.profile.race = _race("human")
	save._restore_player(rider, data)
	check(rider.race == _race("dwarf"), "zapis zgubił rasę")
	data.erase("race")
	rider.profile.race = _race("human")
	save._restore_player(rider, data)
	check(rider.race == _race("human"), "stary zapis popsuł rasę")
	await _stop()


func test_elves_and_dwarves_live_in_their_villages() -> void:
	await _start()
	for name: String in ["ElfVillage", "DwarfVillage"]:
		var village: Village = main.get_node("World/" + name)
		check(village.villagers.size() == village.people, "%s: brak ludzi" % name)
		check(not village.culture.hostile, "%s: wrogowie" % name)
		check(village.culture.stories.size() >= 6, "%s: mało opowieści" % name)
		for line in village.culture.talks:
			check(line.count("|") == 1, "zła rozmowa: %s" % line)
		for person in village.villagers:
			var ground := village.island.height_at(person.global_position)
			check(ground > 0.3, "%s stoi w wodzie" % person.name)
		for item in village.culture.items + village.culture.other_houses:
			var title := item.model.resource_path.get_file().get_basename()
			check(village.find_child(title.capitalize(), true, false) != null, "brak: %s" % title)
	for fish: Node3D in main.get_node("World").find_children("Fish*", "Node3D", false, false):
		for name: String in ["ElfVillage", "DwarfVillage"]:
			var village: Village = main.get_node("World/" + name)
			var inside := village.push_out(fish.global_position) != fish.global_position
			check(not inside, "%s leży w budynku" % fish.name)
	await _stop()


func test_dwarf_gives_gold_instead_of_fish() -> void:
	await _start()
	var village: Village = main.get_node("World/DwarfVillage")
	var fish := rider.profile.fish
	var coins := rider.profile.bag.coins
	village.villagers[0]._greet(rider)
	check(rider.profile.bag.coins > coins and rider.profile.fish == fish, "zły prezent krasnoluda")
	await _stop()
