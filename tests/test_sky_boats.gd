extends TestCase
## Latające łódki: cumowanie przy płynącym mieście, lot, lądowanie, odbijanie i powrót.

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const PATH := "user://test-latajace-lodki.json"
const KEYS: Array[Key] = [KEY_W, KEY_S, KEY_A, KEY_E, KEY_SPACE, KEY_C, KEY_F, KEY_P]

var main: Node
var city: SkyCity
var rider: Rider
var friend: Rider
var boat: SkyBoat


func _start(path: String = "") -> void:
	main = MAIN.instantiate()
	main.save_path = path
	tree.root.add_child(main)
	city = SkyCity.of(tree)
	rider = main.get_node("World/Rider1")
	friend = main.get_node("World/Rider2")
	rider.dragon.is_look_chosen = true
	friend.dragon.is_look_chosen = true
	boat = main.get_node("World/SkyBoat1")
	await steps(3)


func _stop() -> void:
	for key in KEYS:
		set_key(key, false)
	main.free()
	await tree.process_frame


func _tap(key: Key) -> void:
	set_key(key, true)
	await steps(2)
	set_key(key, false)
	await steps(2)


func _boats() -> Array[SkyBoat]:
	var found: Array[SkyBoat] = []
	for i in 4:
		found.append(main.get_node("World/SkyBoat%d" % (i + 1)))
	return found


## Stawia łódkę z załogą w podanym miejscu, dziobem na północ.
func _launch_at(place: Vector3) -> void:
	rider.sailor.board(boat)
	boat.global_transform = Transform3D(Basis.IDENTITY, place)
	await steps(2)


func test_boats_stay_moored_to_the_moving_city() -> void:
	await _start()
	city.route.rest = 0.0
	var before := city.global_position
	await steps(1200)
	check(before.distance_to(city.global_position) > 10.0, "miasto nie płynie")
	for one in _boats():
		var gap := one.global_position.distance_to(one.home().origin)
		check(gap < 0.2, "%s odstaje od cumy o %.2f m" % [one.name, gap])
		var pier := city.global_position + one.berth.origin + Vector3(0, 0.3, 2.2)
		check(city.ground_at(pier) > -INF, "%s nie stoi przy pirsie" % one.name)
	await _stop()


func test_berths_leave_room_for_landing_dragons() -> void:
	await _start()
	for id: StringName in [&"pier_west", &"pier_east"]:
		for along in DragonAutopilot.PIER_SPOTS:
			var spot: Vector3 = city.layout.decks[id].at + Vector3.RIGHT * along
			for one in _boats():
				var gap := Vector2(spot.x - one.berth.origin.x, spot.z - one.berth.origin.z)
				check(absf(gap.y) > 7.5, "%s stoi na lądowisku" % one.name)
	await _stop()


func test_boarding_flying_and_stepping_out_at_the_pier() -> void:
	await _start()
	rider.global_position = city.global_position + boat.berth.origin + Vector3(0, 0.5, 2.6)
	rider.velocity = Vector3.ZERO
	await steps(20)
	check(rider.sailor.boat_nearby() == boat, "z pirsu nie da się wsiąść")
	await _tap(KEY_E)
	check(rider.sailor.boat == boat, "gracz nie wsiadł")
	await steps(60)
	check(boat.global_position.distance_to(boat.home().origin) < 0.5, "łódka nie wisi w miejscu")
	set_key(KEY_SPACE, true)
	await steps(120)
	set_key(KEY_SPACE, false)
	check(boat.global_position.y > boat.home().origin.y + 6.0, "łódka się nie wznosi")
	check(rider.sailor.boat == boat, "gracz wypadł")
	check(not rider.dragon.autopilot.is_catching, "smok łapie gracza, który siedzi w łódce")
	await steps(30)
	await _tap(KEY_E)
	check(rider.sailor.boat == boat, "gracz wysiadł w powietrzu")
	set_key(KEY_W, true)
	await steps(300)
	set_key(KEY_W, false)
	check(boat.speed > 11.0 and boat.speed < 16.0, "szybkość %.1f" % boat.speed)
	boat.global_transform = boat.home()
	boat.speed = 0.0
	await steps(20)
	await _tap(KEY_E)
	check(rider.sailor.boat == null, "przy pirsie nie da się wysiąść")
	await steps(30)
	check(city.carries(rider.global_position), "gracz nie stoi na pirsie")
	await steps(300)
	check(boat.is_moored, "zostawiona przy pirsie łódka nie wróciła do cumy")
	await _stop()


func test_lands_on_water_and_on_the_beach() -> void:
	await _start()
	await _launch_at(Vector3(480, 12, 480))
	set_key(KEY_C, true)
	await steps(240)
	set_key(KEY_C, false)
	await steps(30)
	check(boat.is_landed, "łódka nie usiadła na wodzie")
	check(
		absf(boat.global_position.y) < 1.5, "łódka jest na wysokości %.1f" % boat.global_position.y
	)
	set_key(KEY_SPACE, true)
	await steps(120)
	set_key(KEY_SPACE, false)
	check(boat.global_position.y > 5.0, "łódka nie wystartowała z wody")
	var dock: Dock = main.get_node("World/DockIsland")
	var shore := dock.to_global(Vector3(0, 0, 10))
	boat.global_position = Vector3(shore.x, 12, shore.z)
	set_key(KEY_C, true)
	await steps(240)
	set_key(KEY_C, false)
	await steps(20)
	check(boat.is_landed, "łódka nie usiadła na plaży")
	await _tap(KEY_E)
	check(rider.sailor.boat == null, "na plaży nie da się wysiąść")
	await steps(60)
	check(rider.is_on_floor(), "gracz nie stoi na plaży")
	await _stop()


func test_bounces_off_the_rock() -> void:
	await _start()
	var isle: Island = main.get_node("World/Island")
	var peak := isle.global_position
	var top := -INF
	for x in range(-150, 151, 5):
		for z in range(-150, 151, 5):
			var spot := isle.global_position + Vector3(x, 0, z)
			if isle.contains(spot) and isle.height_at(spot) > top:
				top = isle.height_at(spot)
				peak = Vector3(spot.x, top, spot.z)
	await _launch_at(Vector3(peak.x, top - 8.0, peak.z + 90.0))
	set_key(KEY_W, true)
	var bounced := false
	for i in 90:
		await steps(10)
		bounced = bounced or boat.speed < -1.0
	check(bounced, "łódka nie odbiła się od góry")
	var ground := isle.height_at(boat.global_position)
	check(boat.global_position.y > ground - 0.5, "łódka wleciała w górę")
	check(rider.sailor.boat == boat, "gracz wypadł po zderzeniu")
	await _stop()


func test_empty_boat_sinks_and_returns() -> void:
	await _start()
	await _launch_at(Vector3(480, 20, 480))
	rider.sailor.abandon()
	rider.global_position = boat.global_position + Vector3(20, -19, 0)
	await steps(600)
	check(boat.is_landed, "pusta łódka wisi na wysokości %.1f" % boat.global_position.y)
	rider.global_position = Vector3(0, 60, 0)
	boat._lonely = Boat.LONELY_TIME
	await steps(5)
	check(boat.is_moored, "porzucona łódka nie wróciła na przystań")
	await _stop()


func test_two_fly_together_and_the_game_is_saved() -> void:
	await _start(PATH)
	await _launch_at(Vector3(300, 40, 480))
	friend.sailor.board(boat)
	await steps(5)
	check(friend.global_position.z < rider.global_position.z, "pasażer nie siedzi z przodu")
	var save: SaveGame = main.get_node("SaveGame")
	check(save.save(), "zapis się nie udał")
	await _stop()
	await _start(PATH)
	check(rider.sailor.boat == boat and friend.sailor.boat == boat, "gracze nie wrócili do łódki")
	check(
		boat.global_position.distance_to(Vector3(300, 40, 480)) < 3.0,
		"łódka jest w %s" % boat.global_position
	)
	await _stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_ship_far_below_is_not_in_reach() -> void:
	await _start()
	var ship: Ship = Fleet.of(tree).ships[0]
	await _launch_at(ship.global_position + Vector3(0, 40, 0))
	check(rider.sailor.ship_nearby() == null, "z wysoka można wejść na statek")
	await _stop()


## Stawia łódkę 45 m od piratów, dziobem w ich stronę.
func _face_pirates() -> Ship:
	var pirates := Fleet.of(tree).find(&"pirate")
	await _launch_at(pirates.global_position + Vector3(0, 32, 45))
	return pirates


func test_three_shots_chase_the_pirates_away() -> void:
	await _start()
	var pirates := await _face_pirates()
	await steps(10)
	check(boat.cannon.target == pirates, "działko nie widzi piratów")
	set_key(KEY_F, true)
	for i in 60:
		await steps(10)
		if pirates.raid.mood == Raid.Mood.FLEE:
			break
	set_key(KEY_F, false)
	check(pirates.raid.mood == Raid.Mood.FLEE, "piraci mają trafień: %d" % pirates.raid.hits)
	check(not tree.get_nodes_in_group("floating_chest").is_empty(), "piraci nie zostawili skrzyni")
	await _stop()


func test_only_the_passenger_shoots_when_two_fly() -> void:
	await _start()
	await _launch_at(Vector3(480, 40, 480))
	friend.sailor.board(boat)
	var shots: Array[SkyShot] = []
	boat.cannon.fired.connect(func(shot: SkyShot) -> void: shots.append(shot))
	await _tap(KEY_F)
	check(shots.is_empty(), "strzelił sternik, choć ma pasażera")
	set_key(KEY_P, true)
	await steps(150)
	set_key(KEY_P, false)
	check(shots.size() == 2, "strzałów w 2,5 sekundy: %d" % shots.size())
	await _stop()


func test_ball_falls_where_the_sight_shows() -> void:
	await _start()
	await _launch_at(Vector3(480, 30, 480))
	await steps(15)
	var shown := boat.cannon.aim
	var fell: Array[Vector3] = []
	boat.cannon.shoot(rider)
	for shot: Node in main.get_node("World").get_children():
		if shot is SkyShot:
			(shot as SkyShot).landed.connect(func(spot: Vector3) -> void: fell.append(spot))
	await steps(300)
	check(fell.size() == 1, "kula nie spadła")
	if fell.size() == 1:
		check(
			fell[0].distance_to(shown) < 4.0, "o %.1f m od celownika" % fell[0].distance_to(shown)
		)
	await _stop()


func test_hit_friend_only_slows_down() -> void:
	await _start()
	friend.profile.bag.coins = 50
	await _launch_at(Vector3(480, 40, 480))
	var other: SkyBoat = main.get_node("World/SkyBoat2")
	friend.sailor.board(other)
	other.global_position = Vector3(480, 44, 450)
	other.speed = 6.0
	await steps(10)
	check(boat.cannon.target == other, "działko nie widzi drugiej łódki")
	boat.cannon.shoot(rider)
	var slowest := other.speed
	var rocked := false
	for i in 60:
		await steps(1)
		slowest = minf(slowest, other.speed)
		rocked = rocked or other.model._jolt > 0.0
	check(rocked, "trafiona łódka się nie kołysze")
	check(friend.profile.bag.coins == 50, "drugi gracz stracił monety")
	check(friend.sailor.boat == other, "drugi gracz wypadł")
	await _stop()


func test_friendly_ship_ignores_the_ball() -> void:
	await _start()
	var trader := Fleet.of(tree).find(&"fishing")
	await _launch_at(trader.global_position + Vector3(0, 25, 45))
	await steps(10)
	check(boat.cannon.target != trader, "działko celuje w przyjazny statek")
	await _stop()


func test_pirates_shoot_only_at_low_airships() -> void:
	await _start()
	var pirates := await _face_pirates()
	check(not pirates.raid._is_fair(rider, Raid.SIGHT), "piraci gonią łódkę lecącą wysoko")
	boat.global_position.y = 15.0
	await steps(3)
	check(pirates.raid._is_fair(rider, Raid.SIGHT), "piraci nie widzą łódki lecącej nisko")
	await _stop()
