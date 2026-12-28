extends TestCase
## Kreator smoka: wybory, kształty, budowa ciała, nowe moce, zapis i zmiana za monety.

const DRAGON_LIMIT := 13996  # tyle trójkątów miał smok przed podziałem na części

var main: Node
var one: Rider
var two: Rider
var hud: PlayerHud


func _start(save := "") -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.save_path = save
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	hud = main.get_node("Hud/Player1")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _wear(rider: Rider, changes: Dictionary) -> void:
	var look: DragonLook = rider.dragon.look.duplicate()
	for id: StringName in changes:
		look.set(id, changes[id])
	rider.dragon.wear(look)


func _row(panel: DragonPanel, id: StringName) -> int:
	for i in panel.entries.size():
		if panel.entries[i].id == id:
			return i
	return -1


func test_every_shape_exists_and_dragon_stays_light() -> void:
	var model: Node3D = load("res://assets/models/dragon.glb").instantiate()
	var sizes: Dictionary[String, int] = {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var count := 0
		for i in part.mesh.get_surface_count():
			count += part.mesh.surface_get_array_index_len(i) / 3
		sizes[String(part.name)] = count
	var total: int = sizes["DragonSkin"]
	for shapes: Dictionary in [DragonLook.HORNS, DragonLook.BACKS, DragonLook.TAILS]:
		var most := 0
		for id: StringName in shapes:
			var part: String = shapes[id].part
			check(part == "" or sizes.has(part), "brak siatki %s" % part)
			most = maxi(most, sizes.get(part, 0))
		total += most
	check(total <= DRAGON_LIMIT, "najcięższy smok ma %d trójkątów" % total)
	for skin: Dictionary in DragonLook.SKINS.values():
		check(ResourceLoader.exists(DragonLook.TEXTURES % skin.texture), "brak tekstury skóry")
	model.free()


func test_choices_go_around_and_powers_never_repeat() -> void:
	var look := DragonLook.new()
	for id in DragonLook.CHOICES:
		var first: StringName = look.get(id)
		var count: int = DragonLook.CHOICES[id].options.size()
		for i in count * 2:
			look.change(id, 1)
			check(look.power != look.second_power, "dwie takie same moce")
			check(look.title_of(id) != "", "%s: brak nazwy" % id)
		for i in count * 2:
			look.change(id, -1)
			check(look.power != look.second_power, "dwie takie same moce")
		if not String(id).ends_with("power"):
			check(look.get(id) == first, "%s nie wraca do początku" % id)


func test_broken_save_never_breaks_the_look() -> void:
	var look := DragonLook.new()
	look.restore({"color": "bezbarwny", "horns": 7, "power": "gas", "second_power": "gas"})
	check(look.color == &"red" and look.horns == &"straight", "wczytał nieznane wybory")
	check(look.power == &"gas" and look.second_power != &"gas", "zła para mocy")


func test_only_chosen_shapes_are_visible() -> void:
	await _start()
	_wear(one, {&"horns": &"ram", &"back": &"none", &"tail": &"fan"})
	var shown: Array[String] = []
	for part in one.dragon.model.find_children("*", "MeshInstance3D", true, false):
		if (part as MeshInstance3D).skin and (part as MeshInstance3D).visible:
			shown.append(String(part.name))
	shown.sort()
	check(shown == ["DragonSkin", "HornsRam", "TailFan"], "widać: %s" % [shown])
	check(two.dragon.look.horns == &"straight", "zmienił się drugi smok")
	await _stop()


func test_body_changes_flight_a_little_but_not_the_rider() -> void:
	await _start()
	one.dragon.taming.tame_now()
	one.mount_up()
	var speeds: Array[float] = []
	var turns: Array[float] = []
	var breaths: Array[float] = []
	for build: StringName in DragonLook.BUILDS:
		_wear(one, {&"build": build})
		await steps(4)
		speeds.append(one.dragon.flight.max_speed)
		turns.append(one.dragon.flight.turn_speed)
		breaths.append(one.dragon.breath.strength)
		check(one.global_basis.get_scale().is_equal_approx(Vector3.ONE), "jeździec urósł")
	check(speeds[0] > speeds[1] and speeds[1] > speeds[2], "mały nie jest najszybszy")
	check(turns[0] > turns[2] and breaths[2] > breaths[0], "brak różnic")
	check(speeds[0] / speeds[2] < 1.3, "za duża różnica prędkości")
	await _stop()


func test_every_build_lands_and_takes_off() -> void:
	await _start()
	one.dragon.taming.tame_now()
	for build: StringName in DragonLook.BUILDS:
		_wear(one, {&"build": build})
		await steps(40)
		check(one.dragon.is_on_floor(), "%s nie stoi na ziemi" % build)
		check(not one.dragon.is_flying(), "%s poderwał się przy zmianie" % build)
	await _stop()


func test_gas_leaves_a_cloud_that_slows_and_fades() -> void:
	await _start()
	_wear(one, {&"power": &"gas"})
	_wear(two, {&"power": &"fire", &"second_power": &"gas"})
	for rider: Rider in [one, two]:
		rider.dragon.taming.tame_now()
		rider.mount_up()
	await steps(10)
	check(one.dragon.breath.id == &"gas", "smok dalej używa starej mocy")
	check(two.dragon.breath.id == &"fire", "zła pierwsza moc")
	two.dragon.global_position = one.dragon.global_position + Vector3(0, 0, -11)
	set_key(KEY_F, true)
	await steps(50)
	set_key(KEY_F, false)
	check(tree.get_nodes_in_group("gas_cloud").size() == 1, "nie ma chmury")
	check(two.dragon.effects.is_gassed(), "gaz nie działa na drugiego smoka")
	check(two.dragon.effects.speed_factor() < 1.0, "zagazowany smok nie zwolnił")
	check(not one.dragon.effects.is_gassed(), "smok zatruł sam siebie")
	set_key(KEY_CTRL, true)
	await steps(4)
	check(not two.dragon.is_firing, "kaszlący smok zieje")
	set_key(KEY_CTRL, false)
	await steps(500)
	check(tree.get_nodes_in_group("gas_cloud").is_empty(), "chmura nie znika")
	check(not two.dragon.effects.is_gassed(), "kaszel nie mija")
	await _stop()


func test_hypnosis_swaps_sides_and_lets_go() -> void:
	await _start()
	_wear(one, {&"power": &"hypnosis"})
	two.dragon.taming.tame_now()
	two.mount_up()
	await steps(5)
	two.dragon.receive_power(&"hypnosis", one.dragon)
	set_key(KEY_RIGHT, true)
	await steps(5)
	check(two.dragon._move.x < -0.5, "lewo i prawo się nie zamieniły")
	await steps(230)
	check(not two.dragon.effects.is_hypnotised(), "hipnoza nie mija")
	check(two.dragon._move.x > 0.5, "strony nie wróciły")
	two.dragon.receive_power(&"hypnosis", one.dragon)
	check(not two.dragon.effects.is_hypnotised(), "nie ma chwili spokoju po hipnozie")
	set_key(KEY_RIGHT, false)
	PowerEffects.allowed = false
	one.dragon.receive_power(&"hypnosis", two.dragon)
	check(not one.dragon.effects.is_hypnotised(), "wyłączone moce dalej działają")
	PowerEffects.allowed = true
	await _stop()


func test_villagers_dance_and_do_not_get_angry() -> void:
	await _start()
	var village: Village = main.get_node("World/IslanderVillage")
	one.global_position = village.global_position + Vector3(3, 1, 0)
	one.dragon.pilot = one
	await steps(40)
	var person: Villager = village.villagers[village.villagers.size() - 1]
	person.receive_power(&"hypnosis", one.dragon)
	await steps(5)
	check(person.model.gesture == &"hula", "nie tańczy")
	check(not village.is_angry_at(one), "wioska gniewa się za hipnozę")
	await steps(230)
	check(person.model.gesture != &"hula" or person.state == Villager.State.PARTY, "tańczy dalej")
	person.receive_power(&"gas", one.dragon)
	check("Ekhe" in person.speech, "nie kaszle: %s" % person.speech)
	check(village.is_angry_at(one), "wioska lubi trujący gaz")
	one.dragon.pilot = null
	await _stop()


func test_torch_can_be_lit_by_hand_only_without_fire() -> void:
	await _start()
	var torch: Torch = tree.get_first_node_in_group("torch")
	var hold: TorchHold = torch.get_node("Hold")
	check(hold.prompt_for(one) == "", "ognisty smok ma palić sam")
	_wear(one, {&"power": &"gas", &"second_power": &"hypnosis"})
	check(hold.prompt_for(one) != "", "bez ognia nie da się skończyć questa")
	one.global_position = torch.global_position + Vector3(3, 1, 0)
	await steps(2)
	check(Usable.nearest(one) == hold, "przy zniczu nic nie można zrobić")
	hold.use(one)
	check(torch.is_lit and hold.prompt_for(one) == "", "znicz nie zapłonął")
	await _stop()


func test_first_choice_is_free_and_uses_own_keys() -> void:
	await _start()
	hud.choose_dragon()
	await steps(4)
	var panel := hud._dragon
	check(panel.visible and one.resting, "kreator się nie otworzył")
	check((hud.camera as ChaseCamera).showcase == one.dragon, "kamera nie pokazuje smoka")
	await _tap(KEY_D)
	check(one.dragon.look.build == &"large", "klawisz nie zmienia budowy")
	await _tap(KEY_A)
	await _tap(KEY_A)
	check(one.dragon.look.build == &"small", "klawisz w lewo nie działa")
	await _tap(KEY_W)
	check(panel.entries[panel.selected].id == &"done", "ostatni wiersz to nie „Gotowe”")
	await _tap(KEY_D)
	check(not panel.visible and not one.resting, "kreator się nie zamknął")
	check(one.dragon.is_look_chosen and one.profile.bag.coins == 0, "pierwszy wybór kosztuje")
	check((hud.camera as ChaseCamera).showcase == null, "kamera została przy smoku")
	hud.choose_dragon()
	check(not panel.visible, "darmowy wybór pojawia się drugi raz")
	await _stop()


func test_new_player_picks_race_and_then_dragon() -> void:
	await _start()
	main._choose_races()
	main._choose_dragons()
	await steps(4)
	check(hud._races.visible and not hud._dragon.visible, "dwa okna naraz")
	await _tap(KEY_D)
	check(not hud._races.visible and hud._dragon.visible, "po rasie nie ma wyboru smoka")
	check(one.dragon.look.build == &"medium", "jeden klawisz zrobił dwie rzeczy")
	await _stop()


func test_later_changes_cost_coins_only_when_confirmed() -> void:
	await _start()
	var makeover: Item = load("res://resources/items/dragon_makeover.tres")
	var bag := one.profile.bag
	one.dragon.is_look_chosen = true
	var shops := tree.get_nodes_in_group("merchant")
	check(shops.all(func(m: Merchant) -> bool: return makeover in m.stock), "nie każdy to umie")
	hud._bag.open_shop(shops[0])
	hud._bag.selected = (shops[0] as Merchant).stock.find(makeover)
	hud._bag.confirm()
	check(not hud._dragon.visible, "odmiana bez monet")
	bag.coins = 100
	hud._bag.confirm()
	var panel := hud._dragon
	check(panel.visible and not hud._bag.visible, "sprzedawca nie odmienia smoka")
	panel.change(1)
	panel.cancel()
	check(one.dragon.look.build == &"medium" and bag.coins == 100, "rezygnacja nic nie cofa")
	hud._bag.open_shop(shops[0])
	hud._bag.selected = (shops[0] as Merchant).stock.find(makeover)
	hud._bag.confirm()
	panel.selected = _row(panel, &"done")
	panel.change(1)
	check(bag.coins == 100, "zapłata, choć nic się nie zmieniło")
	hud._open_dragon_panel(makeover.price)
	panel.change(1)
	panel.selected = _row(panel, &"done")
	panel.change(1)
	check(one.dragon.look.build == &"large", "zmiana przepadła")
	check(bag.coins == 100 - makeover.price, "zła zapłata: %d" % bag.coins)
	one.dragon.global_position += Vector3(200, 60, 0)
	hud._on_makeover_chosen(makeover.price)
	check(not panel.visible, "odmiana smoka, którego tu nie ma")
	await _stop()


func test_look_survives_saving_and_old_save_asks_once() -> void:
	var path := "user://test-look-%d.json" % OS.get_process_id()
	await _start(path)
	_wear(one, {&"color": &"purple", &"build": &"small", &"power": &"hypnosis"})
	one.dragon.is_look_chosen = true
	two.dragon.is_look_chosen = false
	check((main._save as SaveGame).save(), "nie zapisało się")
	await _stop()
	await _start(path)
	check(one.dragon.look.color == &"purple", "kolor przepadł")
	check(one.dragon.breath.id == &"hypnosis", "moc przepadła: %s" % one.dragon.breath.id)
	check(one.dragon.is_look_chosen and not hud._dragon.visible, "pyta drugi raz")
	check((main.get_node("Hud/Player2") as PlayerHud)._dragon.visible, "nie pyta gracza 2")
	await _stop()
	for name: String in [path, path + SaveFile.BACKUP]:
		if FileAccess.file_exists(name):
			DirAccess.remove_absolute(name)
