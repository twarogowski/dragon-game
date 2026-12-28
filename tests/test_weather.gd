extends TestCase

var main: Node
var weather: Weather
var day: DayCycle


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	weather = main.get_node("World/Weather")
	weather.running = false
	day = main.get_node("World/DayCycle")
	day.running = false
	day.hour = 12.0
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


func _visit(title: String) -> Traveller:
	var isle: Island = main.get_node("World/" + title)
	var rider: Rider = main.get_node("World/Rider1")
	var meadow := isle.shape.meadow
	rider.global_position = isle.global_position + Vector3(meadow.x, 30, meadow.y)
	await steps(3)
	return main.get_node("World/Traveller1")


func _falling(traveller: Traveller) -> Array[String]:
	var found: Array[String] = []
	for kind in traveller._particles:
		if traveller._particles[kind].emitting:
			found.append(kind.resource_path.get_file())
	return found


func test_rain_never_falls_from_blue_sky() -> void:
	await _start()
	weather.change_time = 1.0
	var traveller: Traveller = await _visit("Island")
	for kind: Weather.Kind in [3, 0, 4, 1, 2, 3, 0]:
		weather.kind = kind
		for i in 100:
			await steps(1)
			if not _falling(traveller).is_empty():
				check(day.overcast >= 0.65, "pada przy zachmurzeniu %s" % day.overcast)
	await _stop()


func test_clouds_come_first_then_rain_then_rainbow() -> void:
	await _start()
	weather.change_time = 1.0
	weather.kind = Weather.Kind.SHOWER
	await steps(20)
	check(weather.overcast > 0.1 and weather.fall == 0.0, "deszcz przed chmurami")
	await steps(150)
	check(weather.fall > 0.5, "nie pada")
	check(weather.rainbow == 0.0, "tęcza w czasie ulewy")
	weather.kind = Weather.Kind.CLEAR
	await steps(180)
	check(weather.fall == 0.0 and weather.overcast == 0.0, "niebo się nie rozpogodziło")
	check(weather.rainbow > 0.5, "nie ma tęczy po deszczu")
	await _stop()


func test_snow_on_ice_and_rain_elsewhere() -> void:
	await _start()
	weather.set_now(Weather.Kind.SHOWER)
	var where := {"IceIsland": "snowfall.tscn", "JungleIsland": "rainfall.tscn"}
	for title: String in where:
		var falls := _falling(await _visit(title))
		check(falls == [where[title]], "%s: pada %s" % [title, falls])
	weather.set_now(Weather.Kind.CLEAR)
	check(_falling(await _visit("IceIsland")).is_empty(), "śnieg z czystego nieba")
	await _stop()


func test_clouds_dim_the_sun_but_storm_is_not_dark() -> void:
	await _start()
	var sunny := day.light.light_energy
	weather.set_now(Weather.Kind.STORM)
	await steps(3)
	check(day.light.light_energy < sunny * 0.6, "słońce świeci przez burzę")
	for hour in 24:
		day.hour = hour
		await steps(1)
		var bright := day.light.light_energy + day.environment.environment.ambient_light_energy
		check(bright > 0.2, "o %d w burzy jest za ciemno: %s" % [hour, bright])
	await _stop()


func test_lightning_never_flickers() -> void:
	await _start()
	weather.set_now(Weather.Kind.STORM)
	weather.lightning_pause = Vector2(1.5, 2.0)
	var flashes := 0
	var last := 0.0
	for i in 600:
		await steps(1)
		flashes += int(weather.flash > last)
		last = weather.flash
	check(flashes >= 3 and flashes <= 7, "błyskawic w 10 sekund: %d" % flashes)
	var fresh := Weather.new()
	check(fresh.lightning_pause.x >= 5.0, "błyskawice są zbyt częste")
	fresh.free()
	await _stop()


func test_weather_changes_by_itself() -> void:
	await _start()
	weather.running = true
	weather.spell = Vector2(0.1, 0.2)
	weather._left = 0.0
	var seen: Dictionary[int, bool] = {}
	for i in 1500:
		await steps(1)
		seen[weather.kind] = true
	check(seen.size() == Weather.Kind.size(), "pogody: %s" % [seen.keys()])
	await _stop()
