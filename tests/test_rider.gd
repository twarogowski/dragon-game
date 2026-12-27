extends TestCase

var main: Node
var one: Rider
var two: Rider


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	one = main.get_node("World/Rider1")
	two = main.get_node("World/Rider2")
	await steps(30)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


## Przenosi jeźdźca na pustą łąkę, z dala od smoków, słupów i ryb.
func _to_meadow(rider: Rider) -> void:
	var island: Island = main.get_node("World/Island")
	rider.global_position = Vector3(-14, 0, 52)
	rider.global_position.y = island.height_at(rider.global_position) + 0.1
	await steps(20)


func test_walks_and_only_own_keys_work() -> void:
	await _start()
	await _to_meadow(one)
	var start := one.global_position
	var other := two.global_position
	set_key(KEY_W, true)
	await steps(60)
	set_key(KEY_W, false)
	check(one.global_position.z < start.z - 3.0, "jeździec nie idzie: %s" % one.global_position)
	check(two.global_position.distance_to(other) < 0.1, "drugi jeździec też idzie")
	await _stop()


func test_sprint_is_faster_and_tires() -> void:
	await _start()
	await _to_meadow(one)
	one.rotate_y(PI)
	one.global_position.z = 18.0
	set_key(KEY_W, true)
	set_key(KEY_F, true)
	await steps(60)
	var pace := Vector2(one.velocity.x, one.velocity.z).length()
	check(is_equal_approx(pace, one.sprint_speed()), "tempo biegu %s" % pace)
	await steps(int(one.sprint_time() * 60) - 40)
	check(not one.is_sprinting, "jeździec biegnie bez końca")
	set_key(KEY_W, false)
	set_key(KEY_F, false)
	await steps(200)
	check(one.stamina == 1.0, "siły nie wróciły: %s" % one.stamina)
	await _stop()


func test_jump_reaches_set_height() -> void:
	await _start()
	await _to_meadow(one)
	var ground := one.global_position.y
	var top := ground
	set_key(KEY_SPACE, true)
	for i in 60:
		await steps(1)
		top = maxf(top, one.global_position.y)
	set_key(KEY_SPACE, false)
	check(absf(top - ground - one.jump_height()) < 0.25, "skok na %s m" % (top - ground))
	check(one.is_on_floor(), "jeździec nie wylądował")
	await _stop()


func test_attributes_improve_rider() -> void:
	await _start()
	var before := [one.walk_speed(), one.sprint_speed(), one.jump_height(), one.sprint_time()]
	one.profile.rider.add_xp(500)
	for id: StringName in [&"strength", &"dexterity", &"endurance"]:
		one.profile.rider.raise(id)
	var after := [one.walk_speed(), one.sprint_speed(), one.jump_height(), one.sprint_time()]
	for i in before.size():
		check(after[i] > before[i], "cecha %d nie działa" % i)
	await _stop()


func test_mount_fly_land_and_dismount() -> void:
	await _start()
	var dragon := one.dragon
	dragon.taming.tame_now()
	two.dragon.taming.tame_now()
	await _tap(KEY_E)
	check(one.mount == dragon and dragon.pilot == one, "jeździec nie wsiadł")
	check(two.mount == null, "drugi jeździec też wsiadł")
	set_key(KEY_SPACE, true)
	await steps(60)
	set_key(KEY_SPACE, false)
	check(dragon.is_flying(), "smok nie wystartował")
	check(one.global_position.distance_to(dragon.seat.global_position) < 1.0, "jeździec odpadł")
	await _tap(KEY_E)
	check(one.mount == dragon, "jeździec wysiadł w powietrzu")
	set_key(KEY_C, true)
	await steps(120)
	set_key(KEY_C, false)
	await _tap(KEY_E)
	check(one.mount == null and dragon.pilot == null, "jeździec nie zsiadł")
	await steps(30)
	check(one.is_on_floor(), "jeździec nie stoi po zsiadaniu: %s" % one.global_position)
	await _stop()


func test_cannot_mount_from_far_away() -> void:
	await _start()
	one.dragon.taming.tame_now()
	await _to_meadow(one)
	await _tap(KEY_E)
	check(one.mount == null, "jeździec wsiadł z daleka")
	await _stop()


func test_dragon_without_rider_ignores_keys_and_lands() -> void:
	await _start()
	var dragon := one.dragon
	await _tap(KEY_F)
	check(not dragon.is_firing, "smok bez jeźdźca słucha klawiszy")
	dragon.global_position.y = 20.0
	await steps(400)
	check(not dragon.is_flying(), "smok bez jeźdźca nie wylądował")
	await _stop()


func test_fish_is_collected_once_and_returns() -> void:
	await _start()
	var fish: Fish = main.get_node("World/Fish1")
	one.global_position = fish.global_position + Vector3.UP * 0.1
	await steps(20)
	check(one.profile.fish == 1, "ryby: %d" % one.profile.fish)
	check(two.profile.fish == 0, "ryba trafiła do drugiego gracza")
	check(not fish.visible, "ryba nie zniknęła")
	await _to_meadow(one)
	await steps(int(fish.respawn_time * 60) + 5)
	check(fish.visible, "ryba nie wróciła")
	await _stop()
