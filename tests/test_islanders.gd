extends TestCase

var main: Node
var rider: Rider
var village: Village


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	village = main.get_node("World/IslanderVillage")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


## Rabusie nie przeszkadzają w teście: stoją w miejscu i nikt ich nie widzi.
func _send_raiders_away() -> void:
	var raiders: Village = main.get_node("World/VikingRaiders")
	raiders.process_mode = Node.PROCESS_MODE_DISABLED
	for raider in raiders.villagers:
		raider.remove_from_group("person")


func _visit(offset: Vector3) -> void:
	rider.global_position = village.global_position + offset
	rider.global_position.y = village.island.height_at(rider.global_position) + 0.2


func _warriors() -> Array[Villager]:
	return village.villagers.filter(func(v: Villager) -> bool: return v.is_warrior)


func test_warriors_drive_vikings_away() -> void:
	await _start()
	_visit(Vector3(0, 0, -30))
	await steps(40)
	check(_warriors().size() == village.culture.warriors, "wojowników: %d" % _warriors().size())
	var raiders: Village = main.get_node("World/VikingRaiders")
	var falls := [0]
	for raider in raiders.villagers:
		raider.knocked_down.connect(func() -> void: falls[0] += 1)
		raider.global_position = village.global_position + Vector3(12, 0, 4)
	for i in 80:  # walka jest losowa, więc raz trwa krócej, a raz dłużej
		await steps(30)
		if falls[0] > 0:
			break
	check(falls[0] > 0, "wojownicy nie bronią wioski")
	await _stop()


func test_islanders_leave_polite_guest_alone() -> void:
	await _start()
	_send_raiders_away()
	var hits := [0]
	rider.was_hit.connect(func(_stolen: bool) -> void: hits[0] += 1)
	_visit(Vector3(7, 0, 0))
	await steps(700)
	check(hits[0] == 0, "wyspiarze biją grzecznego gościa")
	await _stop()


func test_attacked_village_fights_back_once_and_does_not_steal() -> void:
	await _start()
	_send_raiders_away()
	var hits: Array[bool] = []
	rider.was_hit.connect(func(stolen: bool) -> void: hits.append(stolen))
	rider.profile.fish = 5
	rider.dragon.pilot = rider
	village.villagers[6].receive_power(&"fire", rider.dragon)
	rider.dragon.pilot = null
	check(village.is_angry_at(rider), "wioska się nie zdenerwowała")
	_visit(Vector3(10, 0, 0))
	var fish := rider.profile.fish
	await steps(600)
	check(hits == [false], "ciosy: %s" % [hits])
	check(rider.profile.fish >= fish, "wyspiarze ukradli rybę")
	check(not village.is_angry_at(rider), "złość nie minęła po wyrównaniu rachunków")
	await _stop()


func test_second_warrior_stops_after_village_forgives() -> void:
	await _start()
	_send_raiders_away()
	var hits: Array[bool] = []
	rider.was_hit.connect(func(stolen: bool) -> void: hits.append(stolen))
	_visit(Vector3(10, 0, 0))
	village.anger(rider)
	var side := 1.2
	for warrior in _warriors().slice(0, 2):  # obaj biorą zamach w tej samej chwili
		warrior.awake = true
		warrior.global_position = rider.global_position + Vector3(side, 0, 0)
		warrior._victim = rider
		warrior._change(Villager.State.CHASE, 0.0)
		warrior._swing = 0.1 + 0.02 * side
		warrior._think = 0.25
		side = -side
	for i in 600:
		await steps(1)
		rider.velocity = Vector3.ZERO  # jeździec nie ucieka
	check(hits.size() == 1, "ciosy: %d" % hits.size())
	await _stop()


func test_grudge_fades_with_time() -> void:
	await _start()
	_visit(Vector3(0, 60, 0))
	await steps(40)
	village.anger(rider)
	village._physics_process(village.grudge + 1.0)
	check(not village.is_angry_at(rider), "złość trwa wiecznie")
	await _stop()


func test_talking_tells_next_story() -> void:
	await _start()
	_send_raiders_away()
	for person in village.villagers:
		person.set_physics_process(false)
	var host := village.villagers[5]
	_visit(Vector3(9, 0, 3))
	host.global_position = rider.global_position + Vector3(1.5, 0, 0)
	for other in village.villagers:
		if other != host:
			other.global_position = village.global_position + Vector3(-15, 0, 0)
	check(rider.talk_partner() == host, "nie ma z kim rozmawiać")
	var heard: Array[String] = []
	for i in 2:
		set_key(KEY_E, true)
		await steps(2)
		set_key(KEY_E, false)
		await steps(2)
		heard.append(host.speech)
	check(heard[0] != "" and heard[1] != "" and heard[0] != heard[1], "powiedział: %s" % [heard])
	await _stop()


func test_neighbours_chat_with_question_and_answer() -> void:
	await _start()
	_send_raiders_away()
	_visit(Vector3(0, 0, 30))
	await steps(40)
	for person in village.villagers:
		person.global_position = village.place_by_fire()
		person._change(Villager.State.WANDER, 30.0)
	check(village.start_talk(), "nikt nie chce rozmawiać")
	var speakers := func() -> int:
		return village.villagers.filter(func(v: Villager) -> bool: return v.speech != "").size()
	check(speakers.call() >= 1, "nikt nie zadał pytania")
	await steps(200)
	var talking := village.villagers.filter(
		func(v: Villager) -> bool: return v.state == Villager.State.TALK
	)
	check(talking.size() >= 2, "rozmawia %d osób" % talking.size())
	await _stop()


func test_every_talk_has_two_sides() -> void:
	for path: String in [
		"res://resources/people/islanders.tres", "res://resources/people/vikings.tres"
	]:
		var culture: Culture = load(path)
		check(culture.talks.size() >= 5, "%s: za mało rozmów" % culture.title)
		for line in culture.talks:
			check(line.split("|").size() == 2, "zła rozmowa: %s" % line)


func test_bubbles_show_only_visible_speakers() -> void:
	await _start()
	_send_raiders_away()
	var bubbles: SpeechBubbles = main.get_node("Hud/Player1/Bubbles")
	var camera: Camera3D = main.get_node("Screen/View1/Viewport/Camera")
	for person in village.villagers:
		person.set_physics_process(false)
		person.speech = ""
	camera.set_physics_process(false)
	camera.global_position = village.global_position + Vector3(0, 2, 12)
	camera.look_at(village.global_position + Vector3.UP * 2)
	village.villagers[0].global_position = village.global_position + Vector3(0, 0, 2)
	village.villagers[1].global_position = village.global_position + Vector3(0, 0, 30)
	village.villagers[0].speech = "Aloha!"
	village.villagers[1].speech = "Jestem za kamerą"
	await steps(3)
	check(bubbles.count() == 1, "dymków: %d" % bubbles.count())
	await _stop()
