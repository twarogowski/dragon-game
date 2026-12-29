extends TestCase
## Dzikie smoki: życie na wyspie, oswajanie, zamiana ze smokiem gracza i zapis.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-dzikie-smoki.json"

var main: Node
var one: Rider
var two: Rider
var isle: SkyIsle


func _start(path: String = "") -> void:
	main = MAIN.instantiate()
	main.save_path = path
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	for rider: Rider in [one, two]:
		rider.dragon.is_look_chosen = true
	isle = tree.get_first_node_in_group("sky_isle")
	await steps(3)


func _stop() -> void:
	set_key(KEY_E, false)
	main.free()
	await tree.process_frame


## Stawia jeźdźca obok smoka, który pije ze stawu.
func _visit(rider: Rider, wild: WildDragon) -> void:
	var side := wild.dragon.global_basis.x * (3.0 if rider == one else -3.0)
	rider.global_position = wild.dragon.global_position + side + Vector3.UP
	rider.velocity = Vector3.ZERO
	await steps(40)


func _tap_use() -> void:
	set_key(KEY_E, true)
	await steps(2)
	set_key(KEY_E, false)
	await steps(4)


func _tame(rider: Rider, wild: WildDragon) -> void:
	rider.profile.fish = 3
	for i in 3:
		wild.use(rider)


func test_colony_has_four_different_dragons_with_room() -> void:
	await _start()
	var colony := isle.colony
	check(colony.dragons.size() == 4, "smoków jest %d" % colony.dragons.size())
	check(colony.perches.size() >= 2, "za mało skał")
	check(colony.shore.size() >= 4, "za mało miejsc przy stawie")
	check(colony.glades.size() >= 6, "za mało polan")
	var seen: Array[Dictionary] = []
	for wild in colony.dragons:
		check(wild.dragon.look.to_save() not in seen, "dwa takie same smoki")
		seen.append(wild.dragon.look.to_save())
	await _stop()


func test_dragons_vanish_when_nobody_is_near() -> void:
	await _start()
	await steps(40)
	var dragon := isle.colony.dragons[0].dragon
	check(not dragon.visible and not dragon.can_process(), "smok działa bez widzów")
	one.global_position = isle.global_position + Vector3(-14, 4, 27)
	await steps(40)
	check(dragon.visible and dragon.can_process(), "smok się nie pojawił")
	await _stop()


func test_flying_dragon_lands_on_the_isle() -> void:
	await _start()
	one.global_position = isle.global_position + Vector3(-14, 4, 27)
	await steps(40)
	var dragon := isle.colony.dragons[3].dragon
	check(dragon.is_flying(), "czwarty smok ma na początku latać")
	(dragon.autopilot as WildAutopilot)._left = 0.0
	for i in 200:
		await steps(10)
		if not dragon.is_flying():
			break
	check(not dragon.is_flying(), "smok nie wylądował")
	check(isle.carries(dragon.global_position), "smok wylądował poza wyspą")
	await _stop()


func test_fish_tame_and_running_scares() -> void:
	await _start()
	var wild := isle.colony.dragons[1]
	await _visit(one, wild)
	one.profile.fish = 0
	check("Przynieś" in wild.prompt_for(one), "zła podpowiedź: %s" % wild.prompt_for(one))
	one.profile.fish = 3
	await _tap_use()
	check(wild.dragon.taming.trust == 1 and one.profile.fish == 2, "smok nie zjadł ryby")
	check(wild.friend == 1 and not wild.can_use(two), "drugi gracz może podebrać smoka")
	set_key(KEY_CTRL, true)
	one.is_sprinting = true
	(wild.dragon.autopilot as WildAutopilot)._watch_runners()
	set_key(KEY_CTRL, false)
	await steps(60)
	check(wild.dragon.is_flying(), "spłoszony smok nie odleciał")
	check(wild.dragon.taming.trust == 1, "spłoszony smok zapomniał o rybie")
	for i in 400:
		await steps(10)
		if not wild.dragon.is_flying():
			break
	check(isle.carries(wild.dragon.global_position), "spłoszony smok nie wrócił")
	await _stop()


func test_swap_trades_dragons_and_keeps_levels() -> void:
	await _start()
	var wild := isle.colony.dragons[1]
	await _visit(one, wild)
	var mine := one.dragon
	var old_look := mine.look.to_save()
	var new_look := wild.dragon.look.to_save()
	mine.taming.tame_now()
	var spot := isle.colony.to_global(isle.colony.glades[0])
	mine.global_position = spot + Vector3.UP
	await steps(30)
	var place := wild.dragon.global_position
	_tame(one, wild)
	var xp := one.profile.dragon.to_save()
	wild.use(one)
	await steps(5)
	check(one.mount == mine and one.dragon == mine, "gracz nie siedzi na smoku")
	check(mine.look.to_save() == new_look, "smok gracza wygląda po staremu")
	check(mine.global_position.distance_to(place) < 1.5, "smok gracza stoi gdzie indziej")
	check(wild.dragon.look.to_save() == old_look, "poprzedni smok zniknął")
	check(wild.dragon.global_position.distance_to(spot) < 2.5, "poprzedni smok się przeniósł")
	check(one.profile.dragon.to_save() == xp, "zamiana zmieniła poziom smoka")
	check(wild.friend == 1 and wild.dragon.taming.is_tame(), "poprzedni smok nie pamięta gracza")
	one.dismount()
	await _visit(one, wild)
	one.profile.fish = 0
	check(wild.can_use(one), "do poprzedniego smoka nie można wrócić")
	check(not wild.can_use(two), "drugi gracz może zabrać cudzego smoka")
	wild.use(one)
	check(mine.look.to_save() == old_look, "powrót do poprzedniego smoka się nie udał")
	await _stop()


func test_far_dragon_moves_to_the_isle() -> void:
	await _start()
	var wild := isle.colony.dragons[1]
	await _visit(one, wild)
	_tame(one, wild)
	wild.use(one)
	await steps(20)
	check(isle.colony.is_over_isle(wild.dragon.global_position), "poprzedni smok został daleko")
	check(wild.dragon.is_flying(), "poprzedni smok ma nadlecieć")
	check(wild.dragon.taming.trust == 0, "nieoswojony smok zaufał za darmo")
	check(one.dragon.taming.is_tame(), "nowy smok nie ufa graczowi")
	await _stop()


func test_swap_survives_saving() -> void:
	await _start(PATH)
	var wild := isle.colony.dragons[1]
	await _visit(one, wild)
	one.dragon.taming.tame_now()
	_tame(one, wild)
	wild.use(one)
	await steps(5)
	var looks := [one.dragon.look.to_save(), wild.dragon.look.to_save()]
	check((main.get_node("SaveGame") as SaveGame).save(), "zapis się nie udał")
	await _stop()
	await _start(PATH)
	wild = isle.colony.dragons[1]
	check(one.dragon.look.to_save() == looks[0], "gracz ma innego smoka")
	check(wild.dragon.look.to_save() == looks[1], "zostawiony smok wygląda inaczej")
	check(wild.friend == 1 and wild.dragon.taming.is_tame(), "zostawiony smok zapomniał gracza")
	check(isle.colony.dragons[0].friend == 0, "dziki smok jest już czyjś")
	await _stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_broken_save_leaves_dragons_wild() -> void:
	await _start()
	isle.colony.restore([{"friend": 7, "trust": -3, "look": {"color": "nic"}}, 5])
	var wild := isle.colony.dragons[0]
	check(wild.friend in [0, 1, 2] and wild.dragon.taming.trust == 0, "zepsuty zapis zadziałał")
	await _stop()
