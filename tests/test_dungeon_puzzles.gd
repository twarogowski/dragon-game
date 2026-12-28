extends TestCase
## Lochy: zagadki, zadania dla dwóch, pułapki, skrzynie, klucz, ukryta komnata i miecze.

const CRYPT: DungeonKind = preload("res://resources/dungeons/crypt.tres")
const SKELETON: MonsterKind = preload("res://resources/monsters/skeleton.tres")
const FAR := Vector3(0, 0, 200)  # tu stawiamy komnaty do prób, z dala od ułożonych

var main: Node
var one: Rider
var two: Rider
var dungeon: Dungeon


func _start(players := 2) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	dungeon = main.get_node("World/Dungeon")
	dungeon.fixed_seed = 7
	await steps(3)
	if players == 1:
		main.set_players(1)
	dungeon.enter(main.get_node("World/CryptGate"))
	for monster: Monster in tree.get_nodes_in_group("monster"):
		if monster != dungeon.boss:
			monster.free()
	await steps(75)


func _stop() -> void:
	main.free()
	await tree.process_frame


## Pojedyncza komnata z przejściem na północ, w której stają gracze.
func _room(title: String) -> DungeonRoom:
	var room: DungeonRoom = load("res://scenes/rooms/crypt_%s.tscn" % title).instantiate()
	room.doors.append(Vector2i.UP)
	dungeon._parts.add_child(room)
	room.position = FAR
	room.build(CRYPT)
	await steps(2)
	return room


func _put(rider: Rider, spot: Vector3) -> void:
	rider.velocity = Vector3.ZERO
	rider.global_position = spot + Vector3.UP * 0.12
	rider.reset_physics_interpolation()


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func test_solo_dungeon_never_has_a_task_for_two() -> void:
	await _start(1)
	var gate: DungeonGate = dungeon.gate
	for i in 12:
		dungeon.leave()
		await steps(2)
		dungeon.fixed_seed = 100 + i
		dungeon.enter(gate)
		for puzzle: Node in dungeon.find_children("*", "Puzzle", true, false):
			check(not puzzle is TwinPuzzle and not puzzle is CagePuzzle, "zadanie dla dwóch solo")
		check(dungeon.party.size() == 1, "w lochu jest więcej graczy")
	await _stop()


func test_every_barrier_can_be_opened() -> void:
	await _start()
	var gate: DungeonGate = dungeon.gate
	for i in 8:
		dungeon.leave()
		await steps(2)
		dungeon.fixed_seed = 200 + i
		dungeon.enter(gate)
		for puzzle: Puzzle in dungeon.find_children("*", "Puzzle", true, false):
			puzzle.solve()
		for lever: Lever in dungeon.find_children("*", "Lever", true, false):
			if not lever.get_parent() is Puzzle:
				lever.use(one)
		for chest: Chest in dungeon.find_children("*", "Chest", true, false):
			chest.use(one)
		check(dungeon.has_key, "układ %d: w skrzyniach nie ma klucza" % i)
		for barrier: Barrier in dungeon.find_children("*", "Barrier", true, false):
			if barrier.lock == DungeonPlan.Lock.NONE:
				continue  # klatka z zadania dla dwóch ma własny test
			if barrier.lock == DungeonPlan.Lock.KEY:
				check(barrier.can_use(one), "klucz nie pasuje do wrót")
				barrier.use(one)
			check(barrier.is_open, "układ %d: krata się nie otwiera" % i)
	await _stop()


func test_barrier_stops_until_open() -> void:
	await _start()
	var room := await _room("tombs")
	var barrier := Barrier.new()
	barrier.lock = DungeonPlan.Lock.KEY
	barrier.dungeon = dungeon
	room.add_child(barrier)
	barrier.position = room.by_wall(Vector2i.UP, 0.0, -0.7)
	_put(one, barrier.global_position + Vector3(0, 0, 2.5))
	one.rotation.y = 0.0
	await steps(5)
	await _tap(KEY_E)
	check(not barrier.is_open, "wrota otwarte bez klucza")
	set_key(KEY_W, true)
	await steps(60)
	check(one.global_position.z > barrier.global_position.z, "gracz przeszedł przez wrota")
	set_key(KEY_W, false)
	dungeon.has_key = true
	await _tap(KEY_E)
	check(barrier.is_open, "klucz nie otworzył wrót")
	set_key(KEY_W, true)
	await steps(60)
	set_key(KEY_W, false)
	check(one.global_position.z < barrier.global_position.z, "otwarte wrota nie przepuszczają")
	await _stop()


func test_rune_plates_need_the_right_order() -> void:
	await _start()
	var room := await _room("runes")
	var puzzle: RunePuzzle = room.get_node("Puzzle")
	var by_sign: Dictionary[int, FloorPlate] = {}
	for plate in puzzle.plates():
		by_sign[plate.sign_id] = plate
	check(by_sign.size() == 4, "znaki się powtarzają")
	for wanted: Array in [[1, 0], [0, 1, 2, 3]]:
		for index: int in wanted:
			_put(one, by_sign[puzzle.order[index]].global_position)
			await steps(4)
			_put(one, room.global_position + Vector3(0, 0, 8))
			await steps(4)
		check(puzzle.is_solved == (wanted.size() == 4), "zła ocena kolejności %s" % [wanted])
		if wanted.size() == 2:
			# Pomyłka gasi wszystko, a druga płyta była pierwszą właściwą.
			check(by_sign[puzzle.order[0]].is_lit, "pierwszy znak nie świeci")
			by_sign[puzzle.order[2]].stepped.emit()
			check(not by_sign[puzzle.order[0]].is_lit, "pomyłka niczego nie zgasiła")
	await _stop()


func test_fire_puzzle_always_has_a_solution() -> void:
	await _start()
	for i in 12:
		var room := await _room("fires")
		var puzzle: FirePuzzle = room.get_node("Puzzle")
		check(not puzzle.is_solved and false in puzzle.burning, "zagadka rozwiązana od razu")
		var levers := puzzle.levers()
		check(levers.size() == 3, "za mało dźwigni")
		# Wszystkie układy pociągnięć: któryś musi zapalić każdą misę.
		for moves in range(1, 8):
			if puzzle.is_solved:
				break
			for k in 3:
				if moves & (1 << k):
					levers[k].use(one)
			if puzzle.is_solved:
				break
			for k in 3:
				if moves & (1 << k):
					levers[k].use(one)
		check(puzzle.is_solved, "nie da się zapalić wszystkich mis")
		room.free()
	await _stop()


func test_twin_plates_need_two_players() -> void:
	await _start()
	var room := await _room("twins")
	var puzzle: TwinPuzzle = room.get_node("Puzzle")
	var plates := puzzle.plates()
	_put(one, plates[0].global_position)
	await steps(90)
	check(not puzzle.is_solved, "wystarczył jeden gracz")
	_put(two, plates[1].global_position)
	await steps(75)
	check(puzzle.is_solved, "dwóch graczy nie wystarczyło")
	await _stop()


func test_cage_needs_someone_on_the_plate() -> void:
	await _start()
	var room := await _room("cage")
	var puzzle: CagePuzzle = room.get_node("Puzzle")
	_put(two, room.global_position + Vector3(0, 0, 4.5))
	two.rotation.y = 0.0
	set_key(KEY_UP, true)
	await steps(60)
	check(two.global_position.z > room.global_position.z + 2.0, "klatka wpuszcza bez płyty")
	_put(one, puzzle.plates()[0].global_position)
	await steps(60)
	set_key(KEY_UP, false)
	check(two.global_position.z < room.global_position.z + 2.0, "płyta nie otworzyła klatki")
	_put(two, room.global_position + Vector3(0.3, 0, CagePuzzle.HALF))
	await steps(5)
	_put(one, room.global_position + Vector3(8, 0, 8))
	await steps(90)
	check(two.global_position.y < room.global_position.y + 0.3, "krata podniosła gracza")
	_put(two, room.global_position + Vector3(0, 0, 1.3))
	await steps(20)
	check(
		not puzzle._bars.any(func(bars: Barrier) -> bool: return bars.is_open),
		"klatka się nie zamknęła"
	)
	await _tap(KEY_O)
	check(puzzle.is_solved, "dźwignia w klatce nie działa")
	_put(one, room.global_position + Vector3(6, 0, 6))
	await steps(10)
	check(
		puzzle._bars.all(func(bars: Barrier) -> bool: return bars.is_open), "klatka uwięziła gracza"
	)
	await _stop()


func test_spikes_hurt_only_when_up() -> void:
	await _start()
	var room := await _room("spikes")
	var spikes: Spikes = room.get_node("Spikes1")
	_put(one, spikes.global_position)
	spikes._time = 0.0
	await steps(int(Spikes.CALM * 60) - 10)
	check(one.fighter.hearts == Fighter.HEARTS, "schowane kolce ranią")
	await steps(int((Spikes.WARNING + Spikes.UP) * 60))
	check(one.fighter.hearts == Fighter.HEARTS - 1, "wysunięte kolce nie ranią")
	await _stop()


func test_trapdoor_drops_and_gives_the_player_back() -> void:
	await _start()
	var room := await _room("pits")
	var trap: Trapdoor = room.get_node("Trapdoor1")
	var skeleton := Monster.create(SKELETON, 2)
	dungeon._parts.add_child(skeleton)
	skeleton.freeze(60.0)
	skeleton.global_position = trap.global_position + Vector3(0.8, 0.1, -0.5)
	var edge := trap.global_position + Vector3(0, 0, trap.size.y / 2 + 1.2)
	_put(one, edge)
	await steps(10)
	check(one.is_on_floor() and not trap.is_gone(), "gracz nie stoi obok zapadni")
	_put(one, trap.global_position)
	await steps(20)
	check(not trap.is_gone(), "płyta spadła bez ostrzeżenia")
	await steps(130)
	check(one.fighter.hearts == Fighter.HEARTS - 1, "upadek nic nie kosztował")
	check(one.global_position.distance_to(edge) < 1.0, "gracz nie wrócił na brzeg")
	check(not is_instance_valid(skeleton), "potwór przetrwał upadek")
	await steps(240)
	check(not trap.is_gone(), "płyta nie wróciła")
	_put(one, trap.global_position)
	await steps(10)
	check(
		one.is_on_floor() and one.global_position.y > room.global_position.y - 0.1, "dół bez płyty"
	)
	await _stop()


func test_chest_pays_both_only_once() -> void:
	await _start()
	var chests := dungeon.find_children("*", "Chest", true, false)
	var chest: Chest = chests.filter(func(c: Chest) -> bool: return c.loot == Chest.Loot.COINS)[0]
	_put(one, chest.global_position - chest.global_basis.z * 1.6)
	await steps(5)
	two.fighter.hearts = 1
	for i in 2:
		await _tap(KEY_E)
	check(two.fighter.hearts == 1 + Dungeon.CHEST_HEARTS, "skrzynia nie leczy")
	check(chest.is_open, "skrzynia się nie otworzyła")
	for rider in [one, two]:
		var bag: Backpack = rider.profile.bag
		check(bag.coins >= CRYPT.chest_coins.x, "gracz %d nie dostał monet" % rider.player_id)
		check(bag.coins <= CRYPT.chest_coins.y, "skrzynia zapłaciła dwa razy")
	await _stop()


func test_sword_breaks_the_secret_wall() -> void:
	await _start()
	var wall: SecretWall = dungeon.find_children("*", "SecretWall", true, false)[0]
	_put(one, wall.global_position - wall.global_basis.z * 1.5)
	var way := wall.global_basis.z
	one.rotation.y = atan2(-way.x, -way.z)
	await steps(5)
	for i in SecretWall.HITS:
		check(is_instance_valid(wall), "ściana pękła po %d ciosach" % i)
		await _tap(KEY_R)
		await steps(30)
	check(not is_instance_valid(wall), "ściana przetrwała")
	set_key(KEY_W, true)
	await steps(260)
	set_key(KEY_W, false)
	var here := dungeon.room_at(one.global_position)
	check(here != null and here.cell == dungeon.plan.secret, "nie da się wejść do ukrytej komnaty")
	await _stop()


func test_better_sword_hits_harder_and_is_saved() -> void:
	await _start()
	var before := one.fighter.damage()
	dungeon.open_loot(Chest.Loot.SWORD)
	await steps(2)
	var knight: Item = CRYPT.swords[0]
	var rune: Item = CRYPT.swords[1]
	check(one.profile.bag.is_worn(knight) and two.profile.bag.is_worn(knight), "brak miecza")
	check(
		is_equal_approx(one.fighter.damage(), before * knight.sword_power),
		"miecz nie jest mocniejszy"
	)
	dungeon.open_loot(Chest.Loot.SWORD)
	check(one.profile.bag.is_worn(rune), "drugi miecz nie jest lepszy")
	var coins := one.profile.bag.coins
	dungeon.open_loot(Chest.Loot.SWORD)
	check(one.profile.bag.coins == coins + CRYPT.secret_coins, "brak monet zamiast miecza")
	var saver: SaveGame = main.get_node("SaveGame")
	var copy := Backpack.new()
	saver._restore_bag(copy, one.profile.bag.to_save())
	check(copy.is_worn(rune) and copy.count(knight) == 1, "zapis zgubił miecze")
	await _stop()
