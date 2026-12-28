extends TestCase

var main: Node
var one: Dragon
var two: Dragon


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Dragon1")
	two = main.get_node("World/Dragon2")
	for id in [1, 2]:
		var rider: Rider = main.get_node("World/Rider%d" % id)
		rider.profile.race = null  # bez premii rasy, żeby liczby były okrągłe
		rider.dragon.taming.tame_now()
		rider.mount_up()
	await steps(30)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func test_flying_through_ring_gives_xp_once() -> void:
	await _start()
	var ring: XpRing = main.get_node("World/Ring1")
	one.global_position = ring.global_position + Vector3(0, -1, 5)
	await steps(90)
	check(one.profile.dragon.xp == ring.xp, "smok ma xp: %d" % one.profile.dragon.xp)
	check(one.profile.rider.xp == ring.xp, "jeździec ma xp: %d" % one.profile.rider.xp)
	check(two.profile.dragon.xp == 0, "drugi gracz dostał cudze xp")
	check(not ring.visible, "obręcz nie zniknęła")
	await steps(int(ring.respawn_time * 60) + 5)
	check(ring.visible and ring.ready_to_collect, "obręcz nie wróciła")
	await _stop()


func test_attributes_change_flight_of_one_dragon() -> void:
	await _start()
	var base: FlightSettings = load("res://resources/dragon_flight.tres")
	var before := base.max_speed
	one.profile.dragon.add_xp(1000)
	for id: StringName in [&"speed", &"speed", &"agility", &"strength", &"power"]:
		check(one.profile.dragon.raise(id), "nie dodano punktu: %s" % id)
	check(
		is_equal_approx(one.flight.max_speed, before * 1.12), "prędkość %s" % one.flight.max_speed
	)
	check(one.flight.turn_speed > base.turn_speed, "zwinność nie działa")
	check(one.flight.climb_speed > base.climb_speed, "siła nie działa")
	check(one.breath.strength > 1.0, "moc nie działa")
	check(two.flight.max_speed == before and base.max_speed == before, "zmienił się inny smok")
	await _stop()


func test_wisdom_gives_more_xp() -> void:
	await _start()
	one.profile.rider.add_xp(200)
	one.profile.rider.raise(&"wisdom")
	one.profile.rider.raise(&"wisdom")
	one.profile.gain_xp(50)
	check(one.profile.dragon.xp == 55, "smok ma xp: %d" % one.profile.dragon.xp)
	await _stop()


func test_character_sheet_spends_points_and_dragon_waits() -> void:
	await _start()
	var hud: PlayerHud = main.get_node("Hud/Player1")
	one.profile.dragon.add_xp(60)
	set_key(KEY_SPACE, true)
	await steps(60)
	set_key(KEY_SPACE, false)
	await _tap(KEY_Q)
	check(hud.is_sheet_open and one.pilot.resting, "karta się nie otworzyła")
	check(not two.pilot.resting, "karta zatrzymała drugiego smoka")
	await _tap(KEY_S)
	await _tap(KEY_F)
	check(one.profile.dragon.gained(&"speed") == 1, "punkt nie trafił w szybkość")
	check(not one.is_firing, "smok zieje, gdy karta jest otwarta")
	await steps(120)
	check(one.is_flying() and is_zero_approx(one.speed), "smok nie zawisł")
	await _tap(KEY_Q)
	check(not hud.is_sheet_open and not one.pilot.resting, "karta się nie zamknęła")
	await _stop()


func test_ring_is_a_soft_light_without_shadow() -> void:
	var ring: XpRing = load("res://scenes/xp_ring.tscn").instantiate()
	var view: MeshInstance3D = ring.get_node("Mesh")
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	check(view.cast_shadow == no_shadow, "obręcz rzuca cień")
	var hole: CylinderShape3D = ring.get_node("Shape").shape
	var same := is_equal_approx(hole.radius, 4.3) and is_equal_approx(hole.height, 1.5)
	check(same, "zmieniły się zasady przelatywania")
	ring.free()
