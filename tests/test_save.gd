extends TestCase

const PATH := "user://test-zapis.json"

var main: Node
var rider: Rider
var other: Rider


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.save_path = PATH
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	other = main.get_node("World/Rider2")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _clean() -> void:
	for ending: String in ["", ".kopia", ".stary", ".nowy"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)


func _save() -> SaveGame:
	return main.get_node("SaveGame")


func _item(id: String) -> Item:
	return load("res://resources/items/%s.tres" % id)


func _tap(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key  # menu używa też wbudowanych czynności, które patrzą na znak
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await tree.process_frame


func test_progress_survives_restart() -> void:
	_clean()
	await _start()
	var bag := rider.profile.bag
	bag.coins = 500
	bag.buy(_item("hat_wizard"))
	bag.buy(_item("hat_straw"))
	bag.buy(_item("scroll_shield"))
	bag.buy(_item("scroll_freeze"))
	bag.wear(_item("hat_straw"))
	rider.profile.show_map = false
	rider.magic.selected = load("res://resources/spells/freeze.tres")
	rider.profile.fish = 4
	rider.profile.gain_xp(900)
	rider.profile.dragon.raise(&"speed")
	rider.dragon.taming.trust = 2
	rider.dragon.next_power()
	(main.get_node("World/Torch2") as Torch).ignite()
	(main.get_node("World/IceIsland") as Island).discovered = true
	(main.get_node("World/DayCycle") as DayCycle).hour = 20.5
	rider.global_position += Vector3(6, 0.5, -4)
	await steps(20)
	var spot := rider.global_position
	var before := rider.profile
	var old := [
		before.rider.to_save(), before.dragon.to_save(), bag.to_save(), rider.dragon.breath.id
	]
	var coins_of_other := other.profile.bag.coins
	check(_save().save(), "nie zapisał")
	await _stop()

	await _start()
	var profile := rider.profile
	check(old[0] == profile.rider.to_save(), "inny rozwój jeźdźca")
	check(old[1] == profile.dragon.to_save(), "inny rozwój smoka")
	check(old[2] == profile.bag.to_save(), "inny plecak: %s" % profile.bag.to_save())
	check(old[3] == rider.dragon.breath.id, "inna moc smoka")
	check(profile.rider.gear.is_empty() == false, "założone rzeczy nie działają")
	check(not profile.show_map and other.profile.show_map, "zły stan mapki")
	check(rider.magic.current().id == &"freeze", "inny czar")
	check(rider.dragon.taming.trust == 2, "smok zapomniał ryby")
	check((main.get_node("World/Torch2") as Torch).is_lit, "znicz zgasł")
	check(not (main.get_node("World/Torch1") as Torch).is_lit, "zapalił się zły znicz")
	check((main.get_node("World/IceIsland") as Island).discovered, "wyspa nieodkryta")
	check(absf((main.get_node("World/DayCycle") as DayCycle).hour - 20.5) < 0.1, "inna pora dnia")
	check(rider.global_position.distance_to(spot) < 0.5, "jeździec w innym miejscu")
	check(other.profile.bag.coins == coins_of_other, "monety za znicz przyznane drugi raz")
	var quests: QuestLog = main.get_node("Quests")
	check(quests.progress(load("res://resources/quests/torches.tres")) == 1, "zły postęp questa")
	await _stop()
	_clean()


func test_flying_player_returns_in_the_air() -> void:
	_clean()
	await _start()
	rider.dragon.taming.tame_now()
	rider.mount_up()
	var high := rider.dragon.global_position + Vector3.UP * 60
	rider.dragon.start_flying_at(high, high + Vector3.FORWARD * 100)
	await steps(5)
	_save().save()
	await _stop()
	await _start()
	check(rider.mount == rider.dragon and rider.dragon.is_flying(), "gracz nie leci")
	check(rider.global_position.distance_to(high) < 15.0, "leci gdzie indziej")
	await _stop()
	_clean()


func test_saves_by_itself_and_on_window_close() -> void:
	_clean()
	await _start()
	_save().save_soon()
	await steps(150)
	check(FileAccess.file_exists(PATH), "nie zapisał się sam")
	rider.profile.bag.coins = 77
	_save().notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(int(SaveFile.new(PATH).read().players[0].bag.coins) == 77, "nie zapisał przy zamknięciu")
	await _stop()
	_clean()


func test_broken_file_falls_back_to_copy() -> void:
	_clean()
	var file := SaveFile.new(PATH)
	check(file.read().is_empty(), "zapis z niczego")
	file.write({"n": 1})
	file.write({"n": 2})
	_overwrite("{ urwane")
	check(int(file.read().get("n", 0)) == 1, "nie wczytał kopii")
	file.write({"n": 3})
	_overwrite("{ urwane")
	check(int(file.read().get("n", 0)) == 1, "uszkodzony plik zniszczył kopię")
	check(file.retire(), "nie da się zacząć od nowa")
	check('"n": 1' in FileAccess.get_file_as_string(PATH + ".stary"), "nowa gra zgubiła kopię")
	_clean()


func test_newer_save_is_never_overwritten() -> void:
	_clean()
	_overwrite('{"version": 999, "n": 5}')
	var file := SaveFile.new(PATH)
	check(file.read().is_empty(), "wczytał nieznaną wersję")
	check(not file.write({"n": 1}) and not file.retire(), "zniszczył nowszy zapis")
	check("999" in FileAccess.get_file_as_string(PATH), "plik się zmienił")
	_clean()


func test_new_game_keeps_old_file_aside() -> void:
	_clean()
	await _start()
	rider.profile.bag.coins = 50
	_save().save()
	check(_save().forget() and _save().save(), "nie da się zacząć od nowa")
	check(not FileAccess.file_exists(PATH), "stary zapis dalej się wczyta")
	check(FileAccess.file_exists(PATH + ".stary"), "stary zapis zniknął")
	await _stop()
	await _start()
	check(rider.profile.bag.coins == 0, "nowa gra ma stare monety")
	await _stop()
	_clean()


func test_escape_pauses_and_both_players_can_choose() -> void:
	_clean()
	await _start()
	var menu: PauseMenu = main.get_node("Menu/PauseMenu")
	var asked := [0]
	menu.restart_chosen.disconnect(main._start_again)
	menu.restart_chosen.connect(func() -> void: asked[0] += 1)
	await _tap(KEY_ESCAPE)
	check(menu.visible and tree.paused, "Esc nie zatrzymuje gry")
	await _tap(KEY_S)
	check(menu.selected == 1, "gracz 1 nie wybiera")
	await _tap(KEY_DOWN)
	check(menu.selected == 2, "gracz 2 nie wybiera: %d" % menu.selected)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	check(asked[0] == 0 and menu.selected == 0, "nowa gra bez pytania")
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	check(asked[0] == 1, "nie zaczął od nowa")
	await _tap(KEY_ESCAPE)
	check(not menu.visible and not tree.paused, "Esc nie wraca do gry")
	await _stop()
	_clean()


func test_other_tests_never_touch_the_real_save() -> void:
	check(SaveGame.path_for(tree, 0) == "", "testy piszą po zapisie gracza")


func _overwrite(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
