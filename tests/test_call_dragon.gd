extends TestCase

var main: Node
var rider: Rider
var dragon: Dragon


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	dragon = rider.dragon
	dragon.taming.tame_now()
	await steps(5)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _put_rider(isle_name: String, spot: Vector2) -> void:
	var isle: Island = main.get_node("World/" + isle_name)
	var point := isle.global_position + Vector3(spot.x, 0, spot.y)
	point.y = isle.height_at(point) + 0.2
	rider.global_position = point
	await steps(20)


func _whistle() -> void:
	set_key(KEY_R, true)
	await steps(2)
	set_key(KEY_R, false)


## Czeka na lądowanie; zwraca liczbę sekund albo -1, gdy smok nie doleciał.
func _wait_for_dragon(seconds: int) -> float:
	for i in seconds * 60:
		await steps(1)
		if not dragon.autopilot.is_active:
			return i / 60.0
	return -1.0


func _check_arrival(time: float, place: String) -> void:
	var gap := rider.global_position.distance_to(dragon.global_position)
	check(time > 0.0, "%s: smok nie doleciał" % place)
	check(time < DragonAutopilot.TIME_LIMIT - 1.0, "%s: smok doleciał dopiero awaryjnie" % place)
	check(gap < 15.0, "%s: smok wylądował %.1f m od gracza" % [place, gap])
	check(not dragon.is_flying(), "%s: smok nie wylądował" % place)


func test_dragon_comes_across_the_meadow() -> void:
	await _start()
	await _put_rider("Island", Vector2(-25, 60))
	await _whistle()
	check(dragon.autopilot.is_active, "smok nie usłyszał")
	_check_arrival(await _wait_for_dragon(50), "łąka")
	await _stop()


func test_dragon_comes_from_behind_the_mountain() -> void:
	await _start()
	await _put_rider("Island", Vector2(-60, -185))
	await _whistle()
	_check_arrival(await _wait_for_dragon(50), "za górą")
	await _stop()


func test_dragon_comes_to_other_islands() -> void:
	await _start()
	for place: Array in [["VolcanoIsland", Vector2(35, 100)], ["IceIsland", Vector2(10, 95)]]:
		await _put_rider(place[0], place[1])
		await _whistle()
		_check_arrival(await _wait_for_dragon(50), place[0])
	await _stop()


func test_dragon_lands_close_enough_to_mount_and_ride() -> void:
	await _start()
	await _put_rider("Island", Vector2(-22, 45))
	await _whistle()
	await _wait_for_dragon(50)
	rider.global_position = dragon.global_position + Vector3(2.5, 0.2, 0)
	await steps(5)
	set_key(KEY_E, true)
	await steps(2)
	set_key(KEY_E, false)
	check(rider.mount == dragon, "nie da się wsiąść na przywołanego smoka")
	set_key(KEY_SPACE, true)
	await steps(60)
	set_key(KEY_SPACE, false)
	check(dragon.is_flying() and not dragon.autopilot.is_active, "smok nie słucha jeźdźca")
	await _stop()


func test_wary_dragon_ignores_whistle() -> void:
	await _start()
	dragon.taming.trust = 0
	var answers: Array[bool] = []
	rider.whistled.connect(func(heard: bool) -> void: answers.append(heard))
	await _put_rider("Island", Vector2(-25, 60))
	await _whistle()
	check(answers == [false] and not dragon.autopilot.is_active, "nieufny smok posłuchał")
	await _stop()


func test_only_own_dragon_answers() -> void:
	await _start()
	var other: Dragon = main.get_node("World/Dragon2")
	other.taming.tame_now()
	await _put_rider("Island", Vector2(-25, 60))
	await _whistle()
	check(not other.autopilot.is_active, "przyleciał cudzy smok")
	await _stop()
