extends TestCase

var main: Node
var day: DayCycle


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	day = main.get_node("World/DayCycle")
	day.running = false
	await tree.process_frame


func _stop() -> void:
	main.free()
	await tree.process_frame


func test_sun_and_moon_swap() -> void:
	await _start()
	day.hour = 12.0
	check(day.sun_direction().y > 0.8, "w południe słońce jest nisko")
	check(not day.is_night() and day.moon_direction().y < 0.0, "w południe jest noc")
	day.hour = 0.0
	check(day.is_night() and day.moon_direction().y > 0.7, "o północy nie ma księżyca")
	check(day.sun_direction().y < 0.0, "o północy świeci słońce")
	await _stop()


func test_light_is_weaker_at_night_but_never_gone() -> void:
	await _start()
	day.hour = 12.0
	await tree.process_frame
	var noon := day.light.light_energy
	day.hour = 0.0
	await tree.process_frame
	check(day.light.light_energy < noon * 0.6, "noc jest tak jasna jak dzień")
	for step in 48:
		day.hour = step * 0.5
		await tree.process_frame
		var energy := day.light.light_energy + day.environment.environment.ambient_light_energy
		check(energy > 0.2, "o %s jest zupełnie ciemno" % day.hour)
		check(-day.light.global_basis.z.y < 0.0 or day.light.light_energy < 0.05, "światło od dołu")
	await _stop()


func test_time_passes_and_wraps_at_midnight() -> void:
	await _start()
	var events: Array[String] = []
	day.night_started.connect(func() -> void: events.append("noc"))
	day.day_started.connect(func() -> void: events.append("dzień"))
	day.hour = 16.0
	await tree.process_frame
	day.day_minutes = 0.5
	day.running = true
	await steps(60 * 25)
	check(day.hour >= 0.0 and day.hour < 24.0, "godzina %s" % day.hour)
	check(events == ["noc", "dzień"], "zdarzenia: %s" % [events])
	await _stop()


func test_meteors_fall_only_at_night_and_burn_out() -> void:
	await _start()
	day.meteor_pause = Vector2(0.2, 0.4)
	day.hour = 12.0
	await steps(120)
	check(day.meteor_count() == 0, "meteory w dzień")
	day.hour = 0.0
	var seen := false
	for i in 240:
		await steps(1)
		seen = seen or day.meteor_count() > 0
		check(day.meteor_count() <= DayCycle.METEORS, "za dużo meteorów")
	check(seen, "w nocy nie było meteorów")
	day.hour = 12.0
	await steps(120)
	check(day.meteor_count() == 0, "meteory nie gasną")
	await _stop()
