extends TestCase
## Lochy na wszystkich wyspach: bramy, wystrój, wejście i wyjście oraz sztuczki nowych potworów.

const FORGE_GATE := "World/ForgeGate"
const SHELL_THINGS: Array[String] = [
	"cryptpillar", "brokenpillar", "bonepile", "urns", "sarcophagus", "bonethrone"
]

var main: Node
var one: Rider
var two: Rider
var dungeon: Dungeon


func _start(gate_path := "", players := 2, world_seed := 0) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.world_seed = world_seed
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	dungeon = main.get_node("World/Dungeon")
	dungeon.fixed_seed = 7
	await steps(3)
	if players == 1:
		main.set_players(1)
	if gate_path:
		dungeon.enter(main.get_node(gate_path))
		_clear()
		await steps(75)  # po wejściu przez chwilę nikt nie obrywa


func _stop() -> void:
	main.free()
	await tree.process_frame


func _clear(with_boss := false) -> void:
	for monster: Monster in tree.get_nodes_in_group("monster"):
		if with_boss or monster != dungeon.boss:
			monster.free()


func _gates() -> Array[Node]:
	return tree.get_nodes_in_group("dungeon_gate")


func _monster(id: String, gap: float) -> Monster:
	var monster := Monster.create(load("res://resources/monsters/%s.tres" % id), 2)
	dungeon._parts.add_child(monster)
	monster.global_position = one.global_position - one.global_basis.z * gap
	monster.reset_physics_interpolation()
	return monster


func _model_names(root: Node) -> Array[String]:
	var found: Array[String] = []
	for prop: DungeonProp in root.find_children("*", "DungeonProp", true, false):
		found.append(prop.model.resource_path.get_file().get_basename())
	return found


func test_every_dungeon_is_complete() -> void:
	var kinds := TestCase.dungeon_kinds()
	check(kinds.size() == 6, "lochów jest %d zamiast sześciu" % kinds.size())
	var ids: Dictionary[StringName, bool] = {}
	var bosses: Dictionary[String, bool] = {}
	for look in kinds:
		ids[look.id] = true
		check(look.title != "" and look.goal != "", "%s nie ma opisu" % look.id)
		check(look.swords.size() >= 2, "%s nie ma mieczy" % look.id)
		for texture: String in [look.wall_texture, look.floor_texture]:
			var path := "res://assets/textures/%s_albedo.webp" % texture
			check(ResourceLoader.exists(path), "%s: brak tekstury %s" % [look.id, texture])
		for scene: PackedScene in look.rooms + [look.boss_room, look.own_room]:
			if scene == null:
				check(look.id == &"crypt", "%s nie ma własnej komnaty" % look.id)
				continue
			var room: DungeonRoom = scene.instantiate()
			room.dress(look)
			if look.id != &"crypt":
				for thing in _model_names(room):
					check(thing not in SHELL_THINGS, "%s: %s z krypty" % [look.id, thing])
			for spot: MonsterSpot in room.find_children("*", "MonsterSpot"):
				if spot.kind.is_boss:
					bosses[spot.kind.title] = true
				else:
					var is_local: bool = (
						look.monsters.is_empty() or spot.kind in look.monsters.values()
					)
					check(is_local, "%s: obcy potwór %s" % [look.id, spot.kind.title])
			room.free()
	check(ids.size() == kinds.size(), "dwa lochy mają ten sam identyfikator")
	check(bosses.size() == kinds.size(), "strażnicy się powtarzają")


func test_every_island_has_a_gate_with_free_space() -> void:
	await _start()
	var used: Dictionary[StringName, bool] = {}
	var isles: Dictionary[Island, bool] = {}
	for gate: DungeonGate in _gates():
		used[gate.kind.id] = true
		for island: Island in tree.get_nodes_in_group("island"):
			if not island.contains(gate.global_position):
				continue
			isles[island] = true
			for corner: Vector3 in [Vector3.ZERO, Vector3(3, 0, 3), Vector3(-3, 0, 3)]:
				var ground := island.height_at(gate.global_transform * corner)
				var gap := absf(ground - gate.global_position.y)
				check(gap < 1.3, "%s stoi na zboczu (%.1f m)" % [gate.name, gap])
			for index in 2:
				var spot := gate.doorstep(index).origin
				check(spot.y > 0.8, "%s: przed bramą jest woda" % gate.name)
			if gate.has_meta("room"):
				_check_clearing(gate, island)
	check(used.size() == 6 and isles.size() == 6, "nie każda wyspa ma swój loch")
	await _stop()


func _check_clearing(gate: DungeonGate, island: Island) -> void:
	for model in island.plants:
		for spot in island.plants[model]:
			var gap := (island.global_position + spot).distance_to(gate.global_position)
			check(gap > 8.0, "%s: %s rośnie przy bramie" % [gate.name, model])


func test_seeded_worlds_keep_gates_on_dry_land() -> void:
	for number: int in [3, 77]:
		await _start("", 2, number)
		for gate: DungeonGate in _gates():
			for index in 2:
				var spot := gate.doorstep(index).origin
				check(spot.y > 0.8, "świat %d: %s w wodzie" % [number, gate.name])
		await _stop()


func test_both_players_enter_and_leave_every_dungeon() -> void:
	await _start()
	for gate: DungeonGate in _gates():
		for index in 2:
			[one, two][index].global_transform = gate.doorstep(index)
		await steps(2)
		check(gate.can_use(one), "%s nie widzi graczy" % gate.name)
		gate.use(one)
		check(dungeon.is_active() and dungeon.kind == gate.kind, "%s: brak wejścia" % gate.name)
		check(dungeon.boss != null, "%s: brak strażnika" % gate.name)
		_clear()
		var before := one.profile.bag.coins
		dungeon.boss.take_hit(1000.0)
		await steps(3)
		check(dungeon.is_won, "%s: strażnik nie dał wygranej" % gate.name)
		check(one.profile.bag.coins >= before + gate.kind.reward_coins, "brak nagrody")
		dungeon.leave()
		await steps(3)
		check(not dungeon.is_active(), "%s: nie da się wyjść" % gate.name)
		var gap := one.global_position.distance_to(gate.global_position)
		check(gap < 9.0, "%s: gracz wrócił %.0f m od bramy" % [gate.name, gap])
	await _stop()


func test_own_room_appears_once_every_time() -> void:
	await _start()
	var gate: DungeonGate = main.get_node(FORGE_GATE)
	var layouts: Dictionary[String, bool] = {}
	for i in 12:
		dungeon.fixed_seed = 100 + i
		dungeon.enter(gate)
		var own := 0
		for room in dungeon.rooms:
			own += int(room.scene_file_path == gate.kind.own_room.resource_path)
		check(own == 1, "ziarno %d: własna komnata jest %d razy" % [i, own])
		layouts[str(dungeon.plan.cells.keys())] = true
		dungeon.leave()
		await steps(1)
	check(layouts.size() > 8, "kolejne wejścia dają te same układy")
	await _stop()


func test_solo_player_enters_every_dungeon() -> void:
	await _start("", 1)
	for gate: DungeonGate in _gates():
		one.global_transform = gate.doorstep(0)
		await steps(2)
		gate.use(one)
		check(dungeon.party.size() == 1, "%s: zła liczba graczy" % gate.name)
		var tasks := dungeon.plan.cells.values().count(DungeonPlan.Kind.DUO)
		check(tasks == 0, "%s: zadanie dla dwóch w pojedynkę" % gate.name)
		dungeon.leave()
		await steps(2)
	await _stop()


func test_lava_shot_burns_unless_you_step_aside() -> void:
	await _start(FORGE_GATE)
	_clear(true)
	two.global_position += Vector3(0, 0, 3)
	var shooter := _monster("lavaling", 6.0)
	shooter.freeze(60.0)
	await steps(2)
	MonsterShot.fire(shooter, one)
	await steps(60)
	check(one.fighter.hearts == Fighter.HEARTS - 1, "pocisk nie trafił stojącego gracza")
	await steps(80)
	MonsterShot.fire(shooter, one)
	one.global_position += one.global_basis.x * 2.2
	await steps(90)
	check(one.fighter.hearts == Fighter.HEARTS - 1, "pocisk trafił mimo uniku")
	await _stop()


func test_frost_slows_the_player_down() -> void:
	await _start("World/IceTombGate")
	one.fighter.take_hit(one.global_position + Vector3.RIGHT, 1, &"frost")
	check(one.effects.is_frozen(), "mróz nie działa")
	await steps(90)
	check(not one.effects.is_frozen(), "mróz nie mija")
	await _stop()


func test_slime_splits_in_two_and_no_further() -> void:
	await _start("World/SunkenGate")
	_clear(true)
	var slime := _monster("slime", 4.0)
	await steps(2)
	slime.take_hit(100.0)
	await steps(3)
	var small := tree.get_nodes_in_group("monster")
	check(small.size() == 2, "szlam rozpadł się na %d" % small.size())
	for monster: Monster in small:
		monster.take_hit(100.0)
	await steps(3)
	check(tree.get_nodes_in_group("monster").is_empty(), "małe szlamy dzielą się bez końca")
	await _stop()


func test_mole_digs_and_jumps_out() -> void:
	await _start("World/MineGate")
	_clear(true)
	var mole := _monster("great_mole", 5.0)
	await steps(2)
	mole.wake()
	mole._slam = 0.0
	await steps(5)
	check(mole.state == Monster.State.DIG and not mole.model.visible, "kret nie kopie")
	var health := mole.health
	mole.take_hit(3.0)
	check(mole.health == health, "kreta można trafić pod ziemią")
	await steps(int(Monster.DIG_TIME * 60) + 10)
	check(mole.model.visible, "kret został pod ziemią")
	mole.take_hit(3.0)
	check(mole.health < health, "kreta nie można trafić po wyskoku")
	await _stop()


func test_frost_sword_freezes_and_every_weapon_fits_the_hand() -> void:
	await _start("World/TempleGate")
	_clear(true)
	for look in TestCase.dungeon_kinds():
		var weapon := look.swords[0]
		check(weapon.slot == Item.Slot.SWORD and weapon.model != null, "%s bez modelu" % weapon.id)
		one.profile.bag.put(weapon, 1)
		one.profile.bag.wear(weapon)
		await steps(1)
		check(one.fighter._sword == weapon, "%s nie trafia do ręki" % weapon.title)
		check(one.fighter.damage() >= weapon.sword_power, "%s bije za słabo" % weapon.title)
	one.profile.bag.wear(load("res://resources/items/sword_frost.tres"))
	var golem := _monster("stone_golem", 2.0)
	golem.health = 50.0
	await steps(2)
	one.fighter.attack()
	await steps(14)
	check(golem._frozen > 0.0, "mroźny miecz nie zamraża")
	await _stop()
