extends TestCase
## Lochy: układ komnat, wejście, walka, podnoszenie kolegi, strażnik i powrót na powierzchnię.

const CRYPT: DungeonKind = preload("res://resources/dungeons/crypt.tres")
const SKELETON: MonsterKind = preload("res://resources/monsters/skeleton.tres")
const LANE := 1.2  # tyle miejsca od osi przejścia musi być wolne przy progu

var main: Node
var one: Rider
var two: Rider
var dungeon: Dungeon
var gate: DungeonGate


func _start(inside := true) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	dungeon = main.get_node("World/Dungeon")
	gate = main.get_node("World/CryptGate")
	dungeon.fixed_seed = 7
	await steps(3)
	if inside:
		dungeon.enter(gate)
		_remove_monsters()
		await steps(75)  # po wejściu przez chwilę nikt nie obrywa


func _stop() -> void:
	main.free()
	await tree.process_frame


func _remove_monsters() -> void:
	for monster: Monster in tree.get_nodes_in_group("monster"):
		if monster != dungeon.boss:
			monster.free()


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _skeleton_before(rider: Rider, gap: float) -> Monster:
	var monster := Monster.create(SKELETON, 2)
	dungeon._parts.add_child(monster)
	monster.global_position = rider.global_position - rider.global_basis.z * gap
	return monster


func test_every_layout_leads_to_the_boss() -> void:
	var looks: Dictionary[String, bool] = {}
	for i in 400:
		var count := 6 + i % 3
		var plan := DungeonPlan.create(i, count)
		looks[str(plan.cells.keys())] = true
		check(plan.cells.size() == count + 1, "układ %d ma złą liczbę komnat" % i)
		check(plan.links[plan.boss].size() == 1, "układ %d: do strażnika wiodą dwie drogi" % i)
		check(plan.links[Vector2i.ZERO].size() == 1, "układ %d: start ma kilka przejść" % i)
		var seen: Array[Vector2i] = [Vector2i.ZERO]
		for cell in seen:
			for next: Vector2i in plan.links[cell]:
				check((next - cell).length() == 1.0, "układ %d: przejście przez komnatę" % i)
				check(cell in plan.links[next], "układ %d: przejście w jedną stronę" % i)
				if next not in seen:
					seen.append(next)
		check(seen.size() == count + 1, "układ %d: nie wszędzie da się dojść" % i)
	check(looks.size() > 200, "układy się powtarzają")
	var again := DungeonPlan.create(5, 7)
	check(again.cells == DungeonPlan.create(5, 7).cells, "to samo ziarno dało inny układ")


## Przechodzi loch jak gracze: zbiera klucz, ciągnie dźwignię, rozwiązuje zagadki.
func test_nobody_gets_stuck_behind_a_lock() -> void:
	var levers := 0
	var duos := 0
	for i in 600:
		var players := 1 + i % 2
		var plan := DungeonPlan.create(i, 6 + i % 3, players)
		var open: Array[Vector2i] = [Vector2i.ZERO]
		for _round in plan.cells.size():
			for cell: Vector2i in open.duplicate():
				for next: Vector2i in plan.links[cell]:
					if next not in open and _can_pass(plan, next, open):
						open.append(next)
		check(open.size() == plan.cells.size(), "układ %d: ktoś utknął za zamkiem" % i)
		check(plan.lock_of(plan.boss) == DungeonPlan.Lock.KEY, "układ %d: strażnik bez drzwi" % i)
		var kinds := plan.cells.values()
		check(kinds.count(DungeonPlan.Kind.SECRET) == 1, "układ %d: brak ukrytej komnaty" % i)
		check(plan.key_cell != plan.secret, "układ %d: klucz w ukrytej komnacie" % i)
		if players == 1:
			check(DungeonPlan.Kind.DUO not in kinds, "układ %d: zadanie dla dwóch solo" % i)
		levers += int(plan.has_lever())
		duos += kinds.count(DungeonPlan.Kind.DUO)
	print("    układy z dźwignią: %d/600, zadania dla dwóch: %d/300" % [levers, duos])
	check(levers > 300 and duos > 200, "zamki i zadania pojawiają się za rzadko")


func _can_pass(plan: DungeonPlan, cell: Vector2i, open: Array[Vector2i]) -> bool:
	match plan.lock_of(cell):
		DungeonPlan.Lock.KEY:
			return plan.key_cell in open
		DungeonPlan.Lock.LEVER:
			return plan.lever_cell in open
	return true


func test_rooms_keep_passages_free() -> void:
	for scene in _all_rooms():
		var room: DungeonRoom = scene.instantiate()
		check(maxf(room.size.x, room.size.y) <= DungeonRoom.CELL - 4.0, "%s za duża" % room.name)
		for thing: Node3D in room.get_children():
			var spot := thing.position
			var is_inside := absf(spot.x) < room.size.x / 2 and absf(spot.z) < room.size.y / 2
			check(is_inside, "%s/%s stoi w ścianie" % [room.name, thing.name])
			var prop := thing as DungeonProp
			if prop == null or prop.solid == Vector3.ZERO:
				continue
			var wide := maxf(prop.solid.x, prop.solid.z) / 2
			var half := room.size / 2 - Vector2(2.5, 2.5)
			var by_side := absf(spot.x) + wide > half.x and absf(spot.z) - wide < LANE
			var by_front := absf(spot.z) + wide > half.y and absf(spot.x) - wide < LANE
			# Tron stoi naprzeciwko jedynego przejścia, więc niczego nie zasłania.
			if scene != CRYPT.boss_room:
				check(not by_side and not by_front, "%s zasłania przejście" % thing.name)
		room.free()


func _all_rooms() -> Array[PackedScene]:
	var all: Array[PackedScene] = []
	for look in TestCase.dungeon_kinds():
		var own := look.rooms + look.puzzle_rooms + look.duo_rooms
		own += [look.start_room, look.boss_room, look.secret_room, look.own_room]
		for scene: PackedScene in own:
			if scene != null and scene not in all:
				all.append(scene)
	return all


func test_chests_and_levers_have_free_places() -> void:
	for scene in _all_rooms():
		if scene in CRYPT.puzzle_rooms + CRYPT.duo_rooms + [CRYPT.start_room, CRYPT.boss_room]:
			continue
		var room: DungeonRoom = scene.instantiate()
		var spots := room.loot_spots()
		var needed := 1 if scene == CRYPT.secret_room else 2
		check(spots.size() == needed, "%s: miejsc na skarby jest %d" % [room.name, spots.size()])
		for spot: Node3D in spots:
			for prop: DungeonProp in room.find_children("*", "DungeonProp"):
				var gap := (
					prop.position.distance_to(spot.position)
					- Vector2(prop.solid.x, prop.solid.z).length() / 2
				)
				check(gap > 0.7 or prop.solid == Vector3.ZERO, "%s zajęte" % spot.name)
			for trap: Trapdoor in room.find_children("*", "Trapdoor"):
				check(
					not trap.area().grow(1.2).has_point(Vector2(spot.position.x, spot.position.z)),
					"skrzynia nad dołem"
				)
		room.free()


func test_gate_waits_for_both_players() -> void:
	await _start(false)
	one.global_transform = gate.doorstep(0)
	await steps(2)
	await _tap(KEY_E)
	check(not dungeon.is_active(), "jeden gracz wszedł bez drugiego")
	two.global_transform = gate.doorstep(1)
	await steps(2)
	await _tap(KEY_E)
	check(dungeon.is_active(), "brama nie wpuściła graczy")
	check(one.fighter.active and two.fighter.active, "gracze nie są gotowi do walki")
	check(not dungeon.sun.visible, "w lochu świeci słońce")
	check(not one.can_call_dragon(), "smok przyleci do lochu")
	await steps(30)
	check(
		one.is_on_floor() and dungeon.room_at(one.global_position) != null, "gracz wypadł z komnaty"
	)
	dungeon.leave()
	await steps(20)
	check(one.global_position.distance_to(gate.global_position) < 8.0, "powrót w złe miejsce")
	check(dungeon.sun.visible and not one.fighter.active, "loch się nie skończył")
	check(tree.get_nodes_in_group("monster").is_empty(), "potwory zostały po wyjściu")
	await _stop()


func test_sword_beats_skeleton_and_pays() -> void:
	await _start()
	var skeleton := _skeleton_before(one, 1.8)
	var coins := one.profile.bag.coins
	for i in 3:
		check(is_instance_valid(skeleton), "szkielet padł po %d ciosach" % i)
		skeleton.freeze(5.0)
		skeleton.global_position = one.global_position - one.global_basis.z * 1.8
		await _tap(KEY_R)
		await steps(30)
	check(not is_instance_valid(skeleton), "szkielet przetrwał trzy ciosy")
	check(one.profile.bag.coins > coins and two.profile.bag.coins > 0, "brak monet za potwora")
	check(one.profile.rider.xp > 0, "brak doświadczenia")
	await _stop()


func test_skeleton_hurts_unless_shielded() -> void:
	await _start()
	var skeleton := _skeleton_before(one, 1.6)
	one.magic._shield = 100.0
	await steps(90)
	check(one.fighter.hearts == Fighter.HEARTS, "tarcza nie obroniła")
	one.magic._shield = 0.0
	await steps(150)
	check(one.fighter.hearts < Fighter.HEARTS, "szkielet nie umie uderzyć")
	var gap := skeleton.global_position.distance_to(one.global_position)
	check(gap < 4.0, "szkielet nie goni gracza")
	await _stop()


func test_friend_helps_to_stand_up() -> void:
	await _start()
	two.global_position = one.global_position + Vector3(1.5, 0, 0)
	two.fighter.take_hit(two.global_position + Vector3.RIGHT, Fighter.HEARTS)
	check(two.fighter.is_down and not one.fighter.is_down, "upadł nie ten gracz")
	await steps(30)
	two.global_position = one.global_position + Vector3(1.5, 0, 0)
	set_key(KEY_E, true)
	await steps(60)
	check(two.fighter.is_down, "wstał za szybko")
	await steps(75)
	set_key(KEY_E, false)
	check(not two.fighter.is_down, "pomoc nie zadziałała")
	check(two.fighter.hearts == Fighter.HEARTS_AFTER_RESCUE, "zła liczba serc po pomocy")
	check(dungeon.is_active(), "loch się przerwał")
	await _stop()


func test_both_down_return_with_treasure() -> void:
	await _start()
	one.profile.bag.coins = 33
	for rider in [one, two]:
		rider.fighter.take_hit(rider.global_position + Vector3.RIGHT, Fighter.HEARTS)
	await steps(60)
	check(dungeon.is_active(), "powrót nastąpił bez chwili przerwy")
	await steps(150)
	check(not dungeon.is_active(), "gracze utknęli w lochu")
	check(one.profile.bag.coins == 33, "skarby przepadły")
	check(not one.fighter.is_down and not two.fighter.is_down, "gracze dalej leżą")
	await _stop()


func test_boss_calls_help_and_opens_the_way_out() -> void:
	await _start()
	var boss := dungeon.boss
	check(boss != null and boss.kind.is_boss, "brak strażnika")
	boss.take_hit(boss.max_health * 0.6)
	await steps(2)
	var minions := tree.get_nodes_in_group("monster").size() - 1
	check(minions == boss.kind.minion_count, "strażnik nie wezwał pomocy")
	var coins := one.profile.bag.coins
	boss.take_hit(boss.max_health)
	await steps(3)
	check(dungeon.is_won, "zwycięstwo się nie liczy")
	check(one.profile.bag.coins >= coins + CRYPT.reward_coins, "brak nagrody za loch")
	check(tree.get_nodes_in_group("monster").is_empty(), "przywołane szkielety zostały")
	var exits := dungeon.find_children("*", "DungeonExit", true, false)
	check(exits.size() == 2, "przy strażniku nie ma wyjścia")
	for rider in [one, two]:
		rider.global_position = exits[1].global_position + Vector3(0, 0.2, 0.5 * rider.player_id)
	await steps(3)
	await _tap(KEY_O)
	check(not dungeon.is_active(), "wyjście nie działa")
	await _stop()


func test_jump_saves_from_the_shock_wave() -> void:
	await _start()
	dungeon.boss.set_physics_process(false)
	for rider in [one, two]:
		rider.global_position = dungeon.boss.global_position + dungeon.boss.global_basis.x * 5.0
		rider.global_position += dungeon.boss.global_basis.z * (rider.player_id - 1.5) * 1.5
	await steps(20)
	ShockWave.burst(dungeon.boss, 1)
	await steps(24)
	await _tap(KEY_SPACE)
	await steps(30)
	check(one.fighter.hearts == Fighter.HEARTS, "skok nie pomógł")
	check(two.fighter.hearts == Fighter.HEARTS - 1, "fala nie trafiła stojącego")
	await _stop()


func test_solo_player_has_the_whole_screen_and_dungeon() -> void:
	await _start(false)
	main.set_players(1)
	await steps(2)
	check(not main.get_node("Screen/View2").visible, "widać ekran drugiego gracza")
	check(main.get_node("Hud/Player1").anchor_right == 1.0, "gracz 1 ma połowę ekranu")
	var taming: Quest = main.get_node("Quests").quests[0]
	check(main.get_node("Quests").goal(taming) == 1, "w pojedynkę trzeba oswoić dwa smoki")
	one.global_transform = gate.doorstep(0)
	await steps(2)
	await _tap(KEY_E)
	check(dungeon.is_active() and dungeon.party.size() == 1, "jeden gracz nie może wejść")
	check(not two.fighter.active, "drugi jeździec wszedł, choć nie gra")
	check(dungeon.boss.max_health < dungeon.boss.kind.health, "strażnik jest za silny dla jednego")
	await steps(75)
	one.fighter.take_hit(one.global_position + Vector3.RIGHT, Fighter.HEARTS)
	await steps(200)
	check(not dungeon.is_active(), "po upadku w pojedynkę nie ma powrotu")
	main.set_players(2)
	await steps(2)
	check(two.visible and two.playing, "drugi gracz nie wrócił")
	await _stop()


func test_saving_inside_puts_players_at_the_gate() -> void:
	await _start()
	var data: Dictionary = main.get_node("SaveGame")._collect()
	for player: Dictionary in data.players:
		var place: Array = player.rider_place
		var spot := Vector3(place[0], place[1], place[2])
		check(spot.distance_to(gate.global_position) < 8.0, "zapis pamięta miejsce w lochu")
	check(data.player_count == 2, "zapis nie pamięta liczby graczy")
	await _stop()


func test_new_race_keeps_sword_and_torch() -> void:
	await _start()
	one.profile.race = load("res://resources/races/dwarf.tres")
	await steps(3)
	var torches := one.find_children("*", "HandTorch", true, false)
	check(torches.size() == 1, "po zmianie rasy jest %d pochodni" % torches.size())
	dungeon.leave()
	await steps(3)
	check(one.find_children("*", "HandTorch", true, false).is_empty(), "pochodnia na powierzchni")
	await _stop()
