extends TestCase

const ITEMS := "res://resources/items/"

var main: Node
var rider: Rider
var other: Rider
var wizard: Merchant
var bag: Backpack


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	other = main.get_node("World/Rider2")
	wizard = main.get_node("World/Wizard")
	bag = rider.profile.bag
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _item(id: String) -> Item:
	return load(ITEMS + id + ".tres")


func _spell(id: String) -> Spell:
	return load("res://resources/spells/" + id + ".tres")


## Stawia jeźdźca przed ladą sprzedawcy.
func _visit(merchant: Merchant) -> void:
	rider.global_position = merchant.to_global(Vector3(0, 0.3, -2.4))
	await steps(5)


func test_backpack_buys_sells_and_wears() -> void:
	var own := Backpack.new()
	var hat := _item("hat_wizard")
	check(not own.buy(hat) and own.count(hat) == 0, "kupił bez pieniędzy")
	own.coins = hat.price + 5
	check(own.buy(hat) and own.coins == 5, "zła reszta: %d" % own.coins)
	check(own.is_worn(hat), "nowy kapelusz nie jest założony")
	check(own.bonuses(false).get(&"wisdom") == 2, "kapelusz nie daje mądrości")
	check(own.bonuses(true).is_empty(), "kapelusz wzmacnia smoka")
	own.coins = 1000
	check(own.why_not_buy(hat) != "", "można kupić drugi taki sam kapelusz")
	own.coins = 0
	check(own.sell(hat) and own.coins == hat.price / 2, "zła cena odkupu: %d" % own.coins)
	check(own.bonuses(false).is_empty() and own.worn.is_empty(), "sprzedany nadal działa")
	check(not own.sell(hat), "sprzedał coś, czego nie ma")


func test_nobody_earns_by_buying_and_selling_back() -> void:
	for file in DirAccess.get_files_at(ITEMS):
		var item: Item = load(ITEMS + file)
		check(item.sell_price() < item.price, "%s: odkup za drogi" % item.id)
		check(item.title != "" and item.hint != "", "%s: brak opisu" % item.id)


func test_wizard_gives_first_spell_and_sells_scroll() -> void:
	await _start()
	await _visit(wizard)
	check(rider.shop_nearby() == wizard, "jeździec nie widzi czarodzieja")
	await _tap(KEY_E)
	var hud: PlayerHud = main.get_node("Hud/Player1")
	check(bag.knows(_spell("gust")), "czarodziej nie dał prezentu")
	check(hud._bag.visible and rider.resting, "sklep się nie otworzył")
	bag.coins = 45
	await _tap(KEY_D)
	check(bag.knows(_spell("shield")) and bag.coins == 5, "zwój nie zadziałał: %d" % bag.coins)
	await _tap(KEY_D)
	check(bag.coins == 5 and hud._bag.message != "", "kupił ten sam czar dwa razy")
	await _tap(KEY_Q)
	check(not hud._bag.visible and not rider.resting, "sklep się nie zamknął")
	check(not other.resting, "sklep zatrzymał drugiego gracza")
	await _stop()


func test_fish_can_be_sold_for_coins() -> void:
	await _start()
	rider.profile.fish = 3
	await _visit(wizard)
	await _tap(KEY_E)
	await _tap(KEY_A)
	await _tap(KEY_D)
	check(rider.profile.fish == 2 and bag.coins == 5, "ryb %d" % rider.profile.fish)
	await _stop()


func test_card_flips_to_backpack_and_potion_works() -> void:
	await _start()
	bag.put(_item("potion_speed"), 1)
	var before := rider.walk_speed()
	await _tap(KEY_Q)
	await _tap(KEY_A)
	var hud: PlayerHud = main.get_node("Hud/Player1")
	check(hud._bag.mode == BagPanel.Mode.BAG and not hud.is_sheet_open, "plecak się nie otworzył")
	await _tap(KEY_D)
	check(bag.count(_item("potion_speed")) == 0, "eliksir został w plecaku")
	check(is_equal_approx(rider.walk_speed(), before * Rider.SPEED_BOOST), "eliksir nie działa")
	await _tap(KEY_Q)
	check(not rider.resting, "jeździec stoi po zamknięciu plecaka")
	await steps(31 * 60)
	check(is_equal_approx(rider.walk_speed(), before), "eliksir działa bez końca")
	await _stop()


func test_gear_is_visible_and_strengthens() -> void:
	await _start()
	var dragon := rider.dragon
	var speed := dragon.flight.max_speed
	for id in ["hat_wizard", "cape_star", "amulet_moon", "saddle_racing", "armor_iron"]:
		bag.coins = 500
		check(bag.buy(_item(id)), "nie kupiono: %s" % id)
	await steps(2)
	check(dragon.flight.max_speed > speed, "siodło nie przyspiesza smoka")
	check(dragon.breath.strength > 1.0, "zbroja nie wzmacnia mocy")
	var head := rider.model.place(&"Head")
	check(head.find_child("HatWizard", true, false) != null, "nie widać kapelusza")
	var body := dragon.model.get_node("Dragon")
	check(body.find_child("DragonSaddle", true, false) != null, "nie widać siodła")
	bag.wear(_item("saddle_racing"))
	await steps(3)
	check(body.find_child("DragonSaddle", true, false) == null, "zdjęte siodło zostało")
	check(is_equal_approx(dragon.flight.max_speed, speed), "premia została po zdjęciu")
	await _stop()


func test_spells_cost_mana_that_returns() -> void:
	await _start()
	await _tap(KEY_C)
	check(rider.magic.mana == Magic.MAX_MANA, "czaruje bez nauki")
	bag.learn(_spell("freeze"))
	await _tap(KEY_C)
	check(rider.magic.mana < 60.0, "czar nic nie kosztował")
	await steps(150)
	check(rider.magic.cast(), "drugi czar nie wyszedł")
	await steps(130)
	check(not rider.magic.cast(), "czaruje bez many")
	await steps(60 * 15)
	check(rider.magic.mana == Magic.MAX_MANA, "mana nie wróciła")
	bag.learn(_spell("gust"))
	await _tap(KEY_X)
	check(rider.magic.current() == _spell("gust"), "X nie zmienia czaru")
	await _stop()


func test_gust_shield_and_freeze_stop_vikings() -> void:
	await _start()
	var village: Village = main.get_node("World/VikingVillage")
	var viking := village.villagers[0]
	for one in village.villagers.slice(1):
		one.remove_from_group("person")
	var spot := viking.village.random_place()
	for attempt in 40:
		if not Merchant.keeps_peace_at(tree, spot):
			break
		spot = village.random_place()
	rider.global_position = spot + Vector3.UP * 0.3
	await steps(40)
	viking.global_position = rider.global_position + Vector3(4, 0, 0)
	bag.learn(_spell("freeze"))
	rider.magic.cast()
	await steps(2)
	var place := viking.global_position
	check(viking.effects.is_frozen(), "wiking nie zamarzł")
	await steps(60)
	check(viking.global_position == place, "zamrożony wiking chodzi")
	bag.learn(_spell("shield"))
	rider.magic.selected = _spell("shield")
	rider.magic.mana = 100.0
	rider.magic._rest = 0.0
	check(rider.magic.cast() and not rider.can_be_hit(), "tarcza nie chroni")
	check(not rider.get_hit(viking), "wiking przebił tarczę")
	await steps(int(_spell("shield").seconds * 60) + 5)
	check(not rider.magic.is_shielded(), "tarcza nie znika")
	viking._safe = 0.0
	viking._change(Villager.State.WANDER, 1.0)
	viking.global_position = rider.global_position + Vector3(3, 0, 0)
	bag.learn(_spell("gust"))
	rider.magic.selected = _spell("gust")
	rider.magic.mana = 100.0
	rider.magic.cast()
	check(viking.state == Villager.State.DOWN, "podmuch nie przewrócił wikinga")
	await _stop()


func test_gust_and_freeze_stop_wolves_but_not_friends() -> void:
	await _start()
	var wolves: Hunters = main.get_node("World/Wolves")
	var wolf: Dictionary = wolves.animals[0]
	rider.global_position = wolf.view.global_position + Vector3(3, 0.3, 0)
	await steps(2)
	bag.learn(_spell("freeze"))
	rider.magic.cast()
	var place: Vector3 = wolf.view.global_position
	await steps(60)
	check(wolf.view.global_position == place, "zamrożony wilk chodzi")
	await steps(300)
	check(wolf.frozen <= 0.0, "wilk nie odtajał")
	wolf.anger = 5.0
	wolf.calm = 0.0
	rider.global_position = wolf.view.global_position + Vector3(3, 0.3, 0)
	bag.learn(_spell("gust"))
	rider.magic.selected = _spell("gust")
	rider.magic.mana = 100.0
	rider.magic.cast()
	check(wolf.anger == 0.0 and wolf.calm > 5.0, "wilk nadal goni")
	var friends: Village = main.get_node("World/IslanderVillage")
	rider.global_position = friends.villagers[0].global_position + Vector3(1, 0.3, 0)
	rider.magic.mana = 100.0
	rider.magic._rest = 0.0
	rider.magic.cast()
	check(friends.villagers[0].state != Villager.State.DOWN, "podmuch przewrócił przyjaciela")
	await _stop()


func test_coins_come_from_rings_and_quests() -> void:
	await _start()
	var ring: XpRing = main.get_node("World/Ring1")
	ring._on_body_entered(rider.dragon)
	check(bag.coins == ring.coins, "obręcz dała %d" % bag.coins)
	var quests: QuestLog = main.get_node("Quests")
	quests.advance(&"taming")
	quests.advance(&"taming")
	var quest := quests.quests.filter(func(q: Quest) -> bool: return q.id == &"taming")[0] as Quest
	var expected := quest.step_coins * 2 + quest.reward_coins
	check(other.profile.bag.coins == expected, "quest dał %d" % other.profile.bag.coins)
	await _stop()


func test_every_shop_stands_on_free_dry_land_and_keeps_peace() -> void:
	await _start()
	var merchants := tree.get_nodes_in_group("merchant")
	check(merchants.size() == 7, "sprzedawców jest %d" % merchants.size())
	var city := SkyCity.of(tree)
	for merchant: Merchant in merchants:
		if city.is_ancestor_of(merchant):  # ten sklep stoi na deskach i płynie z miastem
			var boards := city.ground_at(merchant.global_position)
			check(absf(boards - merchant.global_position.y) < 0.2, "%s lata" % merchant.title)
			await _visit(merchant)
			check(rider.shop_nearby() == merchant, "nie da się podejść: %s" % merchant.title)
			continue
		var ship := Ship.under(tree, merchant.global_position)
		if ship:  # a ten pływa po morzu razem ze statkiem
			rider.global_position = merchant.to_global(Vector3(0, 0.2, -2.2))
			await steps(30)
			check(ship == (main.get_node("World/Fleet") as Fleet).find(&"merchant"), "zły statek")
			check(rider.is_on_floor(), "nie da się stanąć przed sklepem na statku")
			check(rider.shop_nearby() == merchant, "nie da się podejść: %s" % merchant.title)
			continue
		var isle: Island
		for one: Island in tree.get_nodes_in_group("island"):
			if one.contains(merchant.global_position):
				isle = one
		var ground := isle.height_at(merchant.global_position)
		check(ground > 0.8, "%s stoi w wodzie" % merchant.title)
		check(absf(ground - merchant.global_position.y) < 0.2, "%s lata" % merchant.title)
		var local := merchant.global_position - isle.global_position
		check(isle.distance_to_flow(Vector2(local.x, local.z)) > 8.0, "%s w rzece" % merchant.title)
		await _visit(merchant)
		check(rider.shop_nearby() == merchant, "nie da się podejść: %s" % merchant.title)
		check(not rider.can_be_hit(), "%s nie pilnuje spokoju" % merchant.title)
	await _stop()
