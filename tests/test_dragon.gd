extends TestCase

var main: Node
var one: Dragon
var two: Dragon


func _start() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	main = load(path).instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Dragon1")
	two = main.get_node("World/Dragon2")
	for id in [1, 2]:
		var rider: Rider = main.get_node("World/Rider%d" % id)
		rider.dragon.taming.tame_now()
		rider.mount_up()
	await steps(30)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _hold(key: Key, count: int) -> void:
	set_key(key, true)
	await steps(count)
	set_key(key, false)


func test_dragon_waits_on_the_ground() -> void:
	await _start()
	await steps(60)
	check(not one.is_flying() and one.is_on_floor(), "smok nie stoi na ziemi")
	await _stop()


func test_take_off_fly_and_land() -> void:
	await _start()
	var events: Array[String] = []
	one.took_off.connect(func() -> void: events.append("start"))
	one.landed.connect(func() -> void: events.append("lądowanie"))
	await _hold(KEY_SPACE, 60)
	check(one.is_flying() and one.global_position.y > 4.0, "smok nie wystartował")
	check(not two.is_flying(), "drugi smok wystartował klawiszem pierwszego")
	await _hold(KEY_C, 120)
	check(not one.is_flying(), "smok nie wylądował")
	check(events == ["start", "lądowanie"], "zdarzenia: %s" % [events])
	await _stop()


func test_forward_is_faster_and_back_hovers() -> void:
	await _start()
	await _hold(KEY_SPACE, 60)
	await _hold(KEY_W, 90)
	check(is_equal_approx(one.speed, one.flight.max_speed), "prędkość %s" % one.speed)
	await _hold(KEY_S, 150)
	check(is_zero_approx(one.speed), "smok nie zawisł: %s" % one.speed)
	check(one.is_flying(), "zawisający smok przestał lecieć")
	await _stop()


func test_dive_is_faster_than_flying_level() -> void:
	await _start()
	one.global_position.y = 60.0
	await steps(30)
	check(one.is_flying(), "smok w powietrzu nie rozłożył skrzydeł")
	set_key(KEY_W, true)
	await _hold(KEY_C, 150)
	check(one.speed > one.flight.max_speed + 5.0, "nurkowanie nie przyspiesza: %s" % one.speed)
	set_key(KEY_W, false)
	await _stop()


func test_right_key_turns_right() -> void:
	await _start()
	await _hold(KEY_L, 40)
	await _hold(KEY_RIGHT, 45)
	check(two.forward().x > 0.3, "drugi smok nie skręcił w prawo: %s" % two.forward())
	check(absf(one.forward().x) < 0.01, "pierwszy smok skręcił klawiszem drugiego")
	await _stop()


func test_cannot_fly_too_high_or_too_far() -> void:
	await _start()
	set_key(KEY_W, true)
	await _hold(KEY_SPACE, 1200)
	set_key(KEY_W, false)
	var flat := Vector2(one.global_position.x, one.global_position.z).length()
	check(
		one.global_position.y < one.flight.max_height + 3.0, "za wysoko: %s" % one.global_position
	)
	check(flat < one.world_radius + 25.0, "za daleko: %s" % flat)
	await _stop()


func test_fire_only_while_key_is_held() -> void:
	await _start()
	set_key(KEY_F, true)
	await steps(5)
	check(one.is_firing and one.breath.active, "smok nie zieje ogniem")
	check(not two.is_firing, "drugi smok zieje klawiszem pierwszego")
	set_key(KEY_F, false)
	await steps(5)
	check(not one.is_firing and not one.breath.active, "ogień nie gaśnie")
	await _stop()


func test_cameras_follow_their_dragons() -> void:
	await _start()
	set_key(KEY_W, true)
	await _hold(KEY_SPACE, 180)
	set_key(KEY_W, false)
	for id in [1, 2]:
		var camera: ChaseCamera = main.get_node("Screen/View%d/Viewport/Camera" % id)
		var dragon: Dragon = main.get_node("World/Dragon%d" % id)
		check(camera.subject() == dragon, "kamera %d patrzy na złego smoka" % id)
		var gap := camera.global_position.distance_to(dragon.global_position)
		check(gap > 5.0 and gap < 22.0, "kamera %d w odległości %s" % [id, gap])
	await _stop()
