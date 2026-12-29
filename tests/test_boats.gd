extends TestCase
## Łódki: fale, wiatr, pomosty, wsiadanie, wysiadanie i głęboka woda.

const MAIN: PackedScene = preload("res://scenes/main.tscn")

const PATH := "user://test-lodki.json"

var main: Node
var rider: Rider
var friend: Rider
var sea: Sea


func _start(number: int = 0, path: String = "") -> void:
	main = MAIN.instantiate()
	main.world_seed = number
	main.save_path = path
	tree.root.add_child(main)
	rider = main.get_node("World/Rider1")
	friend = main.get_node("World/Rider2")
	rider.dragon.is_look_chosen = true
	friend.dragon.is_look_chosen = true
	sea = Sea.of(tree)
	await steps(3)


func _stop() -> void:
	for key: Key in [KEY_W, KEY_E, KEY_UP, KEY_A]:
		set_key(key, false)
	main.free()
	await tree.process_frame


func _docks() -> Array[Dock]:
	var found: Array[Dock] = []
	for dock: Dock in tree.get_nodes_in_group("dock"):
		found.append(dock)
	return found


func _stand_on(who: Rider, dock: Dock, along: float, side: float = 0.0) -> void:
	who.global_position = dock.to_global(Vector3(side, Dock.DECK + 0.1, -along))
	who.velocity = Vector3.ZERO


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


## Stawia łódkę na otwartym morzu, dziobem w podaną stronę.
func _put_at_sea(boat: Boat, turn: float = 0.0) -> void:
	boat.global_transform = Transform3D(Basis(Vector3.UP, turn), Vector3(480, 0, 480))


func test_every_island_has_dock_with_floating_boats() -> void:
	for number: int in [0, 1, 7, 42, 2024, 31337]:
		await _start(number)
		check(_docks().size() == 6, "świat %d: pomostów %d" % [number, _docks().size()])
		await steps(60)
		for dock in _docks():
			var title := "świat %d, %s" % [number, dock.name]
			for boat in dock.boats:
				check(sea.depth(boat.global_position) > 0.8, "%s: łódka na mieliźnie" % title)
				var moved := boat.global_position.distance_to(boat.berth.origin)
				check(moved < 1.5, "%s: łódka odpłynęła o %.1f m" % [title, moved])
			_stand_on(rider, dock, 6.0)
			await steps(15)
			check(rider.is_on_floor(), "%s: nie da się stać na pomoście" % title)
		await _stop()


func test_dock_is_reachable_from_the_beach() -> void:
	await _start()
	for dock in _docks():
		rider.global_position = dock.to_global(Vector3(0, 0, 10.0))
		var isle: Island = main.get_node("World/" + String(dock.name).trim_prefix("Dock"))
		rider.global_position.y = isle.height_at(rider.global_position) + 0.3
		rider.rotation.y = dock.global_rotation.y
		rider.velocity = Vector3.ZERO
		set_key(KEY_W, true)
		await steps(260)
		set_key(KEY_W, false)
		var spot := dock.to_local(rider.global_position)
		check(spot.z < -4.0 and spot.y > 0.8, "%s: nie wszedł, stoi %s" % [dock.name, spot])
	await _stop()


func test_boat_stays_on_the_waves() -> void:
	await _start()
	var boat := _docks()[0].boats[0]
	rider.sailor.board(boat)  # pusta, daleka łódka się nie kołysze
	_put_at_sea(boat)
	var low := INF
	var high := -INF
	for i in 600:
		await steps(1)
		var gap := absf(boat.global_position.y - sea.height(boat.global_position))
		check(gap < 0.02, "łódka oderwała się od wody o %.2f m" % gap)
		low = minf(low, boat.global_position.y)
		high = maxf(high, boat.global_position.y)
		if not failures.is_empty():
			break
	check(high - low > 0.3 and high < 1.6, "fale mają zły rozmiar: %.2f do %.2f" % [low, high])
	await _stop()


func test_sail_is_faster_with_the_wind_but_never_stops() -> void:
	await _start()
	var boat := _docks()[0].boats[1]
	rider.sailor.board(boat)
	set_key(KEY_W, true)
	var speeds: Array[float] = []
	for turn: float in [0.0, PI / 2, PI]:
		_put_at_sea(boat, sea.wind_angle + turn)
		boat.speed = 0.0
		await steps(420)
		speeds.append(boat.speed)
	check(speeds[0] > 14.0, "z wiatrem: %.1f" % speeds[0])
	check(speeds[1] > speeds[2] + 2.0, "wiatr z boku nie pomaga")
	check(speeds[2] > 5.0, "pod wiatr stoi: %.1f" % speeds[2])
	await _stop()


func test_two_rowers_are_faster_than_one() -> void:
	await _start()
	var boat := _docks()[0].boats[0]
	rider.sailor.board(boat)
	friend.sailor.board(boat)
	_put_at_sea(boat)
	set_key(KEY_W, true)
	await steps(240)
	var alone := boat.speed
	set_key(KEY_UP, true)
	await steps(240)
	check(boat.speed > alone + 2.0, "we dwóch %.1f, sam %.1f" % [boat.speed, alone])
	var gap := rider.global_position.distance_to(friend.global_position)
	check(gap > 0.8 and gap < 3.0, "gracze siedzą źle, odstęp %.1f" % gap)
	rider.sailor.abandon()
	check(boat.crew == [friend], "kolega nie przejął steru")
	await _stop()


func test_boarding_and_leaving_with_the_key() -> void:
	await _start()
	var dock := _docks()[0]
	for boat in dock.boats:
		_stand_on(rider, dock, 12.0, signf(dock.to_local(boat.global_position).x) * 1.2)
		await steps(10)
		var hud: PlayerHud = main.get_node("Hud/Player1")
		check("wsiądź do" in hud._prompt_text(), "brak podpowiedzi: %s" % hud._prompt_text())
		await _tap(KEY_E)
		check(rider.sailor.boat == boat, "nie wsiadł")
		await _tap(KEY_E)
		await steps(20)
		var spot := dock.to_local(rider.global_position)
		check(rider.sailor.boat == null and absf(spot.x) < 1.8, "nie wysiadł na pomost: %s" % spot)
		check(rider.is_on_floor(), "po wyjściu nie stoi")
	rider.sailor.board(dock.boats[0])
	_put_at_sea(dock.boats[0])
	await steps(5)
	await _tap(KEY_E)
	check(rider.sailor.boat != null, "wysiadł na środku morza")
	rider.dragon.taming.tame_now()
	rider.dragon.global_position = rider.global_position + Vector3(3, 0, 0)
	await steps(90)
	await _tap(KEY_E)
	check(rider.mount == rider.dragon and dock.boats[0].crew.is_empty(), "nie wskoczył na smoka")
	await _stop()


func test_boat_lands_on_every_island() -> void:
	await _start()
	var boat := _docks()[0].boats[0]
	rider.sailor.board(boat)
	for dock in _docks():
		# Obok pomostu, prosto na plażę.
		var from := dock.to_global(Vector3(13, 0, -34))
		boat.global_transform = Transform3D(Basis(Vector3.UP, dock.global_rotation.y + PI), from)
		boat.speed = 0.0
		set_key(KEY_W, true)
		var place := Vector3.INF
		for i in 720:
			await steps(1)
			if i % 30 == 0 and i > 120:
				place = boat.landing_place(rider)
				if place != Vector3.INF:
					break
		set_key(KEY_W, false)
		check(place != Vector3.INF, "%s: nie da się wysiąść na plaży" % dock.name)
		check(sea.depth(boat.global_position) > -0.6, "%s: łódka wjechała na ląd" % dock.name)
	await _stop()


func test_deep_water_carries_swimmer_back() -> void:
	await _start()
	var dock := _docks()[0]
	_stand_on(rider, dock, 15.0)
	await steps(20)
	rider.rotation.y = dock.global_rotation.y
	set_key(KEY_W, true)
	var farthest := 0.0
	var was_carried := false
	for i in 1500:
		await steps(1)
		farthest = maxf(farthest, -dock.to_local(rider.global_position).z)
		was_carried = was_carried or rider.sailor.is_carried
		check(rider.global_position.y > -2.6, "pływak utonął: %.1f" % rider.global_position.y)
		if not failures.is_empty():
			break
	check(rider.sailor.is_swimming or was_carried, "gracz nie pływa")
	check(farthest > 20.0 and farthest < 36.0, "odpłynął na %.0f m" % farthest)
	check(was_carried, "prąd nie zawraca")
	await _stop()


func test_nobody_falls_through_the_ground() -> void:
	await _start()
	var spot := rider.global_position
	rider.global_position = spot + Vector3.DOWN * 6.0
	await steps(60)
	check(absf(rider.global_position.y - spot.y) < 1.5, "gracz został pod ziemią")
	check(rider.is_on_floor(), "gracz nie stoi na ziemi")
	await _stop()


func test_lonely_boat_returns_to_dock() -> void:
	await _start()
	var boat := _docks()[0].boats[0]
	_put_at_sea(boat)
	boat._lonely = Boat.LONELY_TIME - 0.5
	await steps(60)
	check(boat.global_position.distance_to(boat.berth.origin) < 3.0, "łódka nie wróciła")
	await _stop()


func test_sailors_survive_restart() -> void:
	_clean()
	await _start(0, PATH)
	var boat := _docks()[0].boats[1]
	rider.sailor.board(boat)
	friend.sailor.board(boat)
	_put_at_sea(boat, 1.2)
	await steps(5)
	check((main.get_node("SaveGame") as SaveGame).save(), "nie zapisał")
	await _stop()
	await _start(0, PATH)
	boat = _docks()[0].boats[1]
	check(boat.crew == [rider, friend], "załoga po wczytaniu: %s" % [boat.crew])
	var gap := Vector2(boat.global_position.x - 480, boat.global_position.z - 480).length()
	check(gap < 2.0 and absf(boat.global_rotation.y - 1.2) < 0.1, "łódka jest gdzie indziej")
	await _stop()
	_clean()


func _clean() -> void:
	for ending: String in ["", ".kopia", ".nowy", ".stary"]:
		if FileAccess.file_exists(PATH + ending):
			DirAccess.remove_absolute(PATH + ending)
