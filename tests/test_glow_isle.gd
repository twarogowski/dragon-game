extends TestCase
## Wyspa Świecących Grzybów: teren, smoki i zagadka z melodią świateł.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-grzyby.json"

var main: Node
var one: Rider
var isle: SkyIsle
var ruins: EchoRuins


func _start(path: String = "") -> void:
	main = MAIN.instantiate()
	main.save_path = path
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	for id in [1, 2]:
		main.get_node("World/Rider%d" % id).dragon.is_look_chosen = true
	main.set_players(1)
	for sky: SkyIsle in tree.get_nodes_in_group("sky_isle"):
		if sky.ruins is EchoRuins:
			isle = sky
	ruins = isle.ruins
	await steps(3)


func _stop() -> void:
	set_key(KEY_E, false)
	main.free()
	await tree.process_frame


func _stand_by(thing: Node3D, away: float = 1.8) -> void:
	one.global_position = thing.global_position + thing.global_basis.x * away + Vector3.UP
	one.velocity = Vector3.ZERO
	one.reset_physics_interpolation()


## Czeka, aż kryształy skończą grać, i zapisuje, co było widać.
func _listen() -> Array[int]:
	var seen: Array[int] = []
	var lit: RuinCrystal = null
	for i in 900:
		await steps(1)
		var now: RuinCrystal = null
		for crystal in ruins.crystals:
			if crystal.is_lit:
				now = crystal
		if now and now != lit:
			seen.append(now.sign_id)
		lit = now
		if ruins.phase == EchoRuins.Phase.REPEAT:
			break
	return seen


func _repeat(tune: Array[int]) -> void:
	for sign_id in tune:
		ruins.light(ruins.crystal_of(sign_id))


## Ruiny i dzikie smoki stoją na ziemi, ale nią nie są.
func _is_thing(body: Node) -> bool:
	return isle.ruins.is_ancestor_of(body) or isle.colony.is_ancestor_of(body)


func test_second_isle_is_whole_and_different() -> void:
	await _start()
	var isles := tree.get_nodes_in_group("sky_isle")
	check(isles.size() == 2, "podniebnych wysp jest %d" % isles.size())
	var space := isle.get_world_3d().direct_space_state
	for i in 200:
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 200.0) * 56.0
		if isle.ground.reach(spot.x, spot.y) > 0.9:
			continue
		var high := isle.global_position + Vector3(spot.x, 60, spot.y)
		var ray := PhysicsRayQueryParameters3D.create(high, high + Vector3.DOWN * 90.0, 1)
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty(), "dziura w wyspie: %s" % spot)
		if not hit.is_empty() and not _is_thing(hit.collider):
			var gap := absf(hit.position.y - isle.ground_at(high))
			check(gap < 0.05, "ziemia różni się o %.2f m: %s" % [gap, hit.collider.get_path()])
	check(isle.plants["glowcap"].size() >= 40, "grzybów jest %d" % isle.plants["glowcap"].size())
	check(not isle.plants.has("cherry"), "na drugiej wyspie rosną wiśnie")
	check(isle.colony.dragons.size() == 4, "smoków jest %d" % isle.colony.dragons.size())
	check(isle.colony.perches.size() >= 2, "za mało skał")
	var looks: Array[Dictionary] = []
	for sky: SkyIsle in isles:
		for wild in sky.colony.dragons:
			check(wild.dragon.look.to_save() not in looks, "dwa takie same smoki")
			looks.append(wild.dragon.look.to_save())
	check(ruins.style.story.size() == 6 and ruins.tablets.size() == 6, "brakuje tablic")
	for thing: Node3D in ruins.crystals + ruins.tablets:
		_stand_by(thing)
		await steps(30)
		check(Usable.nearest(one) == thing, "nie da się użyć: %s" % thing)
	await _stop()


func test_melody_grows_and_opens_the_vault() -> void:
	await _start()
	_stand_by(ruins.crystals[0])
	await steps(30)
	set_key(KEY_E, true)
	await steps(2)
	set_key(KEY_E, false)
	check(ruins.phase == EchoRuins.Phase.SHOW, "kryształ nie obudził melodii")
	check(not ruins.crystals[0].can_use(one), "można grać w czasie słuchania")
	var heard := await _listen()
	check(heard == ruins.tune.slice(0, 2), "widać %s zamiast %s" % [heard, ruins.tune])
	_repeat(heard)
	await steps(3)
	check(ruins.is_fighting and one.fighter.active, "strażnicy się nie obudzili")
	for guard: Monster in ruins.guards.duplicate():
		guard.take_hit(guard.max_health)
	await steps(5)
	check(ruins.are_guards_beaten and not ruins.is_fighting, "walka trwa dalej")
	for length: int in [3, 4]:
		check(not ruins.is_solved, "skarbiec otworzył się za wcześnie")
		await steps(40)  # gaśnie kryształ, którego gracz dotknął jako ostatniego
		heard = await _listen()
		check(heard == ruins.tune.slice(0, length), "zła melodia: %s" % [heard])
		_repeat(heard)
	check(ruins.is_solved and ruins.vault.is_open, "skarbiec się nie otworzył")
	await steps(60)
	check(ruins.crystals.all(func(c: RuinCrystal) -> bool: return c.is_lit), "kryształy zgasły")
	await _stop()


func test_mistake_and_silence_play_the_melody_again() -> void:
	await _start()
	_stand_by(ruins.crystals[0])
	await steps(30)
	ruins.light(ruins.crystals[0])
	var heard := await _listen()
	ruins.light(ruins.crystal_of((heard[0] + 1) % 4))
	check(ruins.phase == EchoRuins.Phase.SHOW, "po pomyłce melodia nie gra")
	check(not ruins.is_fighting and not ruins.is_solved, "pomyłka się liczy")
	await steps(60)
	check(await _listen() == heard, "po pomyłce gra inna melodia")
	await steps(int(EchoRuins.PATIENCE * 60) + 10)
	check(ruins.phase == EchoRuins.Phase.SHOW, "po ciszy melodia nie gra")
	await _listen()
	one.global_position = isle.to_global(Vector3(14, 3, 28))
	await steps(int(EchoRuins.PATIENCE * 60) + 10)
	check(ruins.phase == EchoRuins.Phase.IDLE, "kryształy grają, choć nikogo nie ma")
	await _stop()


func test_losing_the_fight_starts_the_melody_over() -> void:
	await _start()
	_stand_by(ruins.crystals[0])
	await steps(30)
	ruins.light(ruins.crystals[0])
	_repeat(await _listen())
	await steps(3)
	one.global_position = isle.to_global(Vector3(-40, 25, 30))
	await steps(int(SkyRuins.GIVE_UP * 60) + 20)
	check(not ruins.is_fighting and ruins.guards.size() == 2, "strażnicy nie wrócili")
	_stand_by(ruins.crystals[0])
	await steps(20)
	ruins.light(ruins.crystals[0])
	check((await _listen()).size() == 2, "melodia nie zaczęła się od początku")
	await _stop()


func test_saddle_is_the_reward_and_is_saved() -> void:
	await _start(PATH)
	ruins.are_guards_beaten = true
	ruins._solve()
	ruins.vault.chest.use(one)
	check(one.profile.bag.count(ruins.style.reward) == 1, "brak siodła")
	for merchant: Merchant in tree.get_nodes_in_group("merchant"):
		check(ruins.style.reward not in merchant.stock, "siodło jest w sklepie")
	check((main.get_node("SaveGame") as SaveGame).save(), "zapis się nie udał")
	await _stop()
	await _start(PATH)
	check(ruins.is_solved and ruins.vault.chest.is_open, "zapomniany skarb")
	check(one.profile.bag.count(ruins.style.reward) == 1, "siodło zniknęło z plecaka")
	for sky: SkyIsle in tree.get_nodes_in_group("sky_isle"):
		check(sky == isle or not sky.ruins.is_solved, "pierwsza wyspa też jest rozwiązana")
	await _stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
