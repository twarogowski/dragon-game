extends TestCase
## Ruiny na podniebnej wyspie: zagadka, strażnicy, skarbiec, tablice i zapis.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-ruiny.json"

var main: Node
var one: Rider
var two: Rider
var isle: SkyIsle
var ruins: SkyRuins


func _start(path: String = "", players: int = 1) -> void:
	main = MAIN.instantiate()
	main.save_path = path
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	for rider: Rider in [one, two]:
		rider.dragon.is_look_chosen = true
	main.set_players(players)
	isle = tree.get_first_node_in_group("sky_isle")
	ruins = isle.ruins
	await steps(3)


func _stop() -> void:
	set_key(KEY_E, false)
	main.free()
	await tree.process_frame


func _stand_by(rider: Rider, thing: Node3D, away: float = 1.8) -> void:
	rider.global_position = thing.global_position + thing.global_basis.x * away + Vector3.UP
	rider.velocity = Vector3.ZERO
	rider.reset_physics_interpolation()


func _crystal(index: int) -> RuinCrystal:
	for crystal in ruins.crystals:
		if crystal.sign_id == ruins.order[index]:
			return crystal
	return null


func _beat_guards() -> void:
	for guard: Monster in ruins.guards.duplicate():
		guard.take_hit(guard.max_health)
	await steps(3)


func test_everything_stands_on_the_ground_and_apart() -> void:
	await _start()
	check(ruins.crystals.size() == 4, "kryształów jest %d" % ruins.crystals.size())
	check(ruins.tablets.size() == 6, "tablic jest %d" % ruins.tablets.size())
	check(ruins.guards.size() == 2, "strażników jest %d" % ruins.guards.size())
	for tablet in ruins.tablets:
		var gap := tablet.global_position.y - isle.ground_at(tablet.global_position)
		check(absf(gap) < 0.2, "tablica %d wisi albo tonie: %.2f" % [tablet.index, gap])
		for other in ruins.tablets:
			var away := other.global_position.distance_to(tablet.global_position)
			check(other == tablet or away > 8.0, "tablice stoją obok siebie")
		for tree_spot in isle.trees:
			var spot := Vector2(tablet.position.x, tablet.position.z)
			check(tree_spot.distance_to(spot) > 2.5, "drzewo rośnie na tablicy")
	for thing: Node3D in ruins.crystals + ruins.tablets:
		_stand_by(one, thing)
		await steps(30)
		check(isle.carries(one.global_position), "nie da się stanąć przy: %s" % thing)
		check(Usable.nearest(one) == thing, "nie da się użyć: %s" % thing)
	await _stop()


func test_key_lights_a_crystal_and_wrong_order_darkens() -> void:
	await _start()
	_stand_by(one, _crystal(2))
	await steps(30)
	set_key(KEY_E, true)
	await steps(2)
	set_key(KEY_E, false)
	check(not _crystal(2).is_lit and not ruins.is_fighting, "zły kryształ się zapalił")
	ruins.are_guards_beaten = true
	ruins.light(_crystal(0))
	ruins.light(_crystal(1))
	check(_crystal(0).is_lit and _crystal(1).is_lit, "dobre kryształy nie świecą")
	ruins.light(_crystal(3))
	check(not ruins.crystals.any(func(c: RuinCrystal) -> bool: return c.is_lit), "nie zgasły")
	await _stop()


func test_guards_wake_fight_and_open_the_way() -> void:
	await _start()
	check(tree.get_nodes_in_group("monster").is_empty(), "posągi można zranić")
	_stand_by(one, _crystal(0))
	await steps(30)
	check(not one.fighter.active, "walka zaczęła się sama")
	ruins.light(_crystal(0))
	await steps(5)
	check(one.fighter.active and one.fighter.is_outside, "gracz nie dobył miecza")
	check(not one.fighter.is_underground(), "ruiny udają loch")
	check(ruins.guards.all(func(g: Monster) -> bool: return g.is_awake()), "strażnicy śpią")
	check(not _crystal(1).can_use(one), "kryształy działają w czasie walki")
	var hearts := one.fighter.hearts
	for i in 60:
		await steps(10)
		if one.fighter.hearts < hearts:
			break
	check(one.fighter.hearts < hearts, "strażnicy nie dochodzą do gracza")
	var guard := ruins.guards[0]
	var health := guard.health
	one.fighter.attack()
	one.global_position = guard.global_position + Vector3(0, 0.2, 1.6)
	one.rotation.y = 0.0
	await steps(30)
	check(guard.health < health, "miecz nie rani strażnika")
	await _beat_guards()
	await steps(5)
	check(ruins.are_guards_beaten and not one.fighter.active, "walka się nie skończyła")
	for i in range(1, 4):
		ruins.light(_crystal(i))
	check(ruins.is_solved and ruins.vault.is_open, "skarbiec się nie otworzył")
	await _stop()


func test_loser_wakes_on_the_meadow_and_loses_nothing() -> void:
	await _start()
	_stand_by(one, _crystal(0))
	await steps(30)
	one.profile.bag.coins = 77
	one.profile.fish = 2
	ruins.light(_crystal(0))
	await steps(5)
	one.fighter.take_hit(one.global_position + Vector3.RIGHT, 99)
	await steps(80)
	one.fighter._safe = 0.0
	if not one.fighter.is_down:
		one.fighter.take_hit(one.global_position + Vector3.RIGHT, 99)
	check(one.fighter.is_down, "gracz nie upadł")
	await steps(200)
	var meadow := isle.style.clearings[1]
	var spot := isle.to_global(Vector3(meadow.x, 0, meadow.y))
	var away := Vector2(one.global_position.x - spot.x, one.global_position.z - spot.z).length()
	check(away < 5.0 and not one.fighter.active, "gracz nie obudził się na łące")
	check(one.profile.bag.coins == 77 and one.profile.fish == 2, "gracz coś stracił")
	await steps(240)
	check(not ruins.is_fighting and not _crystal(0).is_lit, "ruiny się nie uspokoiły")
	check(ruins.guards.size() == 2, "strażnicy nie wrócili")
	for guard in ruins.guards:
		check(not guard.is_awake(), "strażnik nie śpi")
	await _stop()


func test_mounting_or_falling_ends_the_fight() -> void:
	await _start()
	one.dragon.taming.tame_now()
	_stand_by(one, _crystal(0))
	await steps(30)
	ruins.light(_crystal(0))
	await steps(5)
	one.dragon.global_position = one.global_position + Vector3(2, 1, 0)
	one.mount_up()
	await steps(5)
	check(not one.fighter.active, "jeździec walczy z grzbietu smoka")
	one.dismount()
	await steps(3)
	check(one.fighter.is_outside, "walka nie wróciła po zejściu")
	one.global_position = isle.global_position + Vector3(-90, 0, 0)
	await steps(260)
	check(one.mount == one.dragon, "smok nie złapał gracza, który spadł w walce")
	await _stop()


func test_friend_can_help_in_the_ruins() -> void:
	await _start("", 2)
	_stand_by(one, _crystal(0))
	_stand_by(two, _crystal(0), 2.4)
	await steps(30)
	ruins.light(_crystal(0))
	await steps(5)
	check(one.fighter.active and two.fighter.active, "nie walczą obaj")
	for guard in ruins.guards:
		guard.freeze(60.0)
	one.fighter._safe = 0.0
	one.fighter.take_hit(one.global_position + Vector3.RIGHT, 99)
	await steps(200)
	check(one.fighter.is_down, "leżący zniknął, zanim kolega pomógł")
	two.global_position = one.global_position + Vector3(1.2, 0.2, 0)
	await steps(5)
	check(two.fighter.fallen_friend() == one.fighter, "kolega nie widzi leżącego")
	one.fighter.help(Fighter.RESCUE_TIME)
	check(not one.fighter.is_down, "kolega nie pomógł")
	await _stop()


func test_treasure_goes_to_both_and_only_once() -> void:
	await _start()
	ruins.are_guards_beaten = true
	for i in 4:
		ruins.light(_crystal(i))
	await steps(200)
	var chest := ruins.vault.chest
	_stand_by(one, chest)
	await steps(30)
	check(Usable.nearest(one) == chest, "do skrzyni nie da się podejść")
	var coins := one.profile.bag.coins
	chest.use(one)
	chest.use(one)
	check(one.profile.bag.coins == coins + ruins.style.coins, "zła liczba monet")
	for rider: Rider in [one, two]:
		check(rider.profile.bag.count(ruins.style.reward) == 1, "brak korony")
	for merchant: Merchant in tree.get_nodes_in_group("merchant"):
		check(ruins.style.reward not in merchant.stock, "korona jest w sklepie")
	await _stop()


func test_tablets_tell_the_story() -> void:
	await _start()
	var heard: Array[String] = []
	ruins.told.connect(func(_r: Rider, text: String, _s: float) -> void: heard.append(text))
	var start := one.profile.rider.to_save()
	for tablet in ruins.tablets:
		_stand_by(one, tablet)
		await steps(20)
		tablet.use(one)
		check(ruins.style.story[tablet.index] in heard[-1], "zły tekst: %s" % heard[-1])
	check(ruins.style.story_end in heard[-1], "brak zakończenia opowieści")
	check(one.profile.rider.to_save() != start, "komplet nie dał doświadczenia")
	var after := one.profile.rider.to_save()
	ruins.tablets[5].use(one)
	check(one.profile.rider.to_save() == after, "czytanie drugi raz daje doświadczenie")
	await _stop()


func test_progress_is_saved() -> void:
	await _start(PATH)
	ruins.are_guards_beaten = true
	for i in 4:
		ruins.light(_crystal(i))
	ruins.vault.chest.use(one)
	ruins.read(ruins.tablets[3])
	check((main.get_node("SaveGame") as SaveGame).save(), "zapis się nie udał")
	await _stop()
	await _start(PATH)
	check(ruins.is_solved and ruins.vault.is_open, "skarbiec znów zamknięty")
	check(ruins.vault.chest.is_open and ruins.guards.is_empty(), "skarb albo strażnicy wrócili")
	check(ruins.tablets[3].is_read and not ruins.tablets[2].is_read, "zapomniane tablice")
	await _stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
