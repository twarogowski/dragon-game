extends TestCase

const FOLDER := "res://assets/sounds/"

var main: Node
var weather: Weather
var day: DayCycle
var ambience: Ambience
var rider: Rider


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	weather = main.get_node("World/Weather")
	weather.running = false
	weather.set_now(Weather.Kind.CLEAR)
	day = main.get_node("World/DayCycle")
	day.running = false
	day.hour = 12.0
	ambience = main.get_node("World/Ambience")
	rider = main.get_node("World/Rider1")
	await steps(3)


func _stop() -> void:
	main.free()
	await tree.process_frame


## Stawia pierwszego gracza na wyspie. Drugi zostaje na startowej.
func _visit(title: String) -> void:
	var isle: Island = main.get_node("World/" + title)
	var meadow := isle.shape.meadow
	rider.global_position = isle.global_position + Vector3(meadow.x, 0, meadow.y)
	rider.global_position.y = isle.height_at(rider.global_position) + 0.3
	await steps(3)
	ambience.listen()


func _heard(title: StringName) -> float:
	return ambience.wanted.get(title, 0.0)


## Ile dźwięków o tej nazwie gra teraz pod węzłem.
func _playing(under: Node, title: StringName) -> int:
	var count := 0
	for kind in ["AudioStreamPlayer3D", "AudioStreamPlayer"]:
		for player in under.find_children("*", kind, true, false):
			if player.stream in Sounds.variants(title) and player.playing:
				count += 1
	return count


func test_every_sound_named_in_game_has_a_file() -> void:
	await _start()
	var names: Array[StringName] = []
	for herd in main.find_children("*", "Wildlife", true, false):
		names.append(herd.voice)
		if herd is Hunters:
			names.append_array([herd.growl_sound, herd.howl_sound])
	for village: Village in main.find_children("*", "Village", true, false):
		var culture := village.culture
		names.append_array([culture.music, culture.shout_sound, culture.victory_sound])
	for isle: Island in tree.get_nodes_in_group("island"):
		names.append_array([isle.climate.day_sound, isle.climate.night_sound])
	names.append_array(Ambience.LOUDNESS.keys())
	names.append_array(DragonVoice.BREATHS.values())
	var pattern := RegEx.create_from_string('(?:play_on|loop_on|announce|_cry)\\([^&\\n]*&"(\\w+)"')
	for kind in _monster_kinds():
		names.append_array([kind.voice, kind.hurt_sound, kind.death_sound])
	for kind in dungeon_kinds():
		names.append_array([kind.ambience, kind.step_sound])
	for folder in DirAccess.get_directories_at("res://scripts/") + PackedStringArray([""]):
		folder += "/" if folder else ""
		for file in DirAccess.get_files_at("res://scripts/" + folder):
			if file.ends_with(".gd"):
				var code := FileAccess.get_file_as_string("res://scripts/" + folder + file)
				for found in pattern.search_all(code):
					names.append(StringName(found.get_string(1)))
	check(names.size() > 40, "za mało nazw: %d" % names.size())
	for title in names:
		check(title == &"" or not Sounds.variants(title).is_empty(), "brak pliku: %s" % title)
	await _stop()


func test_every_recording_has_author_and_free_licence() -> void:
	var notes := FileAccess.get_file_as_string("res://assets/sounds/README.md")
	var count := 0
	for file in DirAccess.get_files_at(FOLDER):
		if not file.ends_with(".ogg"):
			continue
		count += 1
		var row := ""
		for line in notes.split("\n"):
			if line.begins_with("| `%s` |" % file.get_basename()):
				row = line
		check("https://freesound.org/s/" in row and "CC0" in row, "%s: brak źródła" % file)
	check(count > 40, "za mało nagrań: %d" % count)


func test_each_island_sounds_different() -> void:
	await _start()
	await _visit("Island")
	check(_heard(&"birds") > 0.5, "na łąkach nie śpiewają ptaki")
	check(_heard(&"cold_wind") == 0.0, "na łąkach wyje mróz")
	await _visit("JungleIsland")
	check(_heard(&"jungle") > 0.5, "cicho w dżungli")
	await _visit("SwampIsland")
	check(_heard(&"swamp") > 0.5, "cicho na bagnach")
	await _visit("IceIsland")
	check(_heard(&"cold_wind") > 0.5, "na lodowej wyspie nie wieje")
	await _stop()


func test_night_brings_crickets_instead_of_birds() -> void:
	await _start()
	day.hour = 0.0
	await _visit("Island")
	check(_heard(&"crickets") > 0.5, "nocą nie grają świerszcze")
	check(_heard(&"birds") == 0.0, "nocą śpiewają ptaki")
	await _stop()


func test_sea_is_loud_on_shore_and_quiet_inland() -> void:
	await _start()
	var isle: Island = main.get_node("World/Island")
	var other: Rider = main.get_node("World/Rider2")
	var peak := Vector3.ZERO
	for i in 400:
		var spot := Vector3((i % 20 - 10) * 20, 0, (i / 20 - 10) * 20)
		if isle.height_at(spot) > isle.height_at(peak):
			peak = spot
	for person: Rider in [rider, other]:
		person.process_mode = Node.PROCESS_MODE_DISABLED
		person.global_position = Vector3(peak.x, isle.height_at(peak), peak.z)
	await steps(3)
	ambience.listen()
	var inland := _heard(&"sea")
	rider.global_position = isle.global_position + Vector3(330, 2, 0)
	await steps(3)
	ambience.listen()
	check(_heard(&"sea") > 0.9, "nad morzem cicho: %s" % _heard(&"sea"))
	check(inland < 0.5, "w górach głośne morze: %s" % inland)
	await _stop()


func test_rain_is_heard_but_snow_is_silent() -> void:
	await _start()
	weather.set_now(Weather.Kind.STORM)
	await _visit("Island")
	check(_heard(&"rain") > 0.8, "nie słychać deszczu")
	check(_heard(&"birds") < 0.1, "ptaki śpiewają w burzy")
	(main.get_node("World/Rider2") as Rider).global_position = rider.global_position
	await _visit("IceIsland")
	(main.get_node("World/Rider2") as Rider).global_position = rider.global_position
	await steps(3)
	ambience.listen()
	check(_heard(&"rain") == 0.0, "śnieg szumi jak deszcz")
	await _stop()


func test_layers_fade_in_and_stop() -> void:
	await _start()
	weather.set_now(Weather.Kind.STORM)
	await steps(240)
	var rain: AudioStreamPlayer = ambience._layers[&"rain"]
	check(rain.playing and rain.volume_linear > 0.3, "deszcz się nie rozkręcił")
	weather.set_now(Weather.Kind.CLEAR)
	await steps(240)
	check(rain.stream_paused, "deszcz gra dalej po ulewie")
	await _stop()


func test_dragon_flaps_breathes_and_falls_silent() -> void:
	await _start()
	var dragon: Dragon = main.get_node("World/Dragon1")
	var voice: DragonVoice = dragon.get_node("Voice")
	dragon.taming.tame_now()
	rider.mount_up()
	dragon.start_flying_at(Vector3(0, 90, 0), Vector3(0, 90, -500))
	check(_playing(voice, &"roar") == 1, "smok nie zaryczał na starcie")
	var beats := [0]
	dragon.model.flapped.connect(func(_power: float) -> void: beats[0] += 1)
	set_key(KEY_F, true)
	await steps(150)
	var fire := voice._breaths[&"fire"]
	check(beats[0] >= 1 and beats[0] < 8, "dziwna liczba machnięć: %d" % beats[0])
	check(voice._wind.volume_db > -20.0, "nie słychać pędu powietrza")
	check(not fire.stream_paused and fire.volume_db > -1.0, "ogień nie huczy")
	check(voice._breaths[&"lightning"].stream_paused, "iskry trzeszczą razem z ogniem")
	set_key(KEY_F, false)
	await steps(60)
	check(fire.stream_paused, "ogień huczy po puszczeniu klawisza")
	await _stop()


func test_steps_follow_the_ground() -> void:
	await _start()
	var voice: RiderVoice = rider.get_node("Voice")
	await _visit("Island")
	check(voice.ground_sound() == &"step_grass", "trawa brzmi jak %s" % voice.ground_sound())
	await _visit("IceIsland")
	check(voice.ground_sound() == &"step_snow", "śnieg brzmi jak %s" % voice.ground_sound())
	rider.global_position.y = -0.5
	check(voice.ground_sound() == &"step_water", "woda brzmi jak %s" % voice.ground_sound())
	rider.global_position = SkyCity.of(tree).global_position + Vector3(4, 0.1, 6)
	check(voice.ground_sound() == &"step_wood", "deski brzmią jak %s" % voice.ground_sound())
	await _stop()


func test_each_dungeon_has_its_own_floor_and_background() -> void:
	await _start()
	var dungeon: Dungeon = main.get_node("World/Dungeon")
	var voice: RiderVoice = rider.get_node("Voice")
	for title: String in ["CryptGate", "SunkenGate"]:
		dungeon.enter(main.get_node("World/" + title))
		await steps(3)
		ambience.listen()
		var kind := dungeon.kind
		check(voice.ground_sound() == kind.step_sound, "złe kroki: %s" % voice.ground_sound())
		check(_heard(kind.ambience) > 0.5, "cicho w lochu %s" % kind.title)
		check(_heard(&"birds") == 0.0 and _heard(&"sea") == 0.0, "pod ziemią słychać wyspę")
		dungeon.leave()
	check(voice.ground_sound() == &"step_grass", "na trawie słychać kamień")
	await _stop()


func test_monsters_speak_with_their_own_voice() -> void:
	await _start()
	var voices: Array[StringName] = []
	for kind in _monster_kinds():
		if kind.resource_path.ends_with("slimelet.tres"):
			continue  # mały szlam to ten sam szlam, tylko piszczy wyżej
		check(kind.voice not in voices, "%s ma cudzy głos" % kind.title)
		voices.append(kind.voice)
		var place := Node3D.new()
		main.get_node("World").add_child(place)
		var monster := Monster.create(kind, 1)
		place.add_child(monster)
		monster.wake()
		check(_playing(monster, kind.voice) == 1, "%s budzi się po cichu" % kind.title)
		monster.take_hit(0.1)
		check(_playing(monster, kind.hurt_sound) == 1, "nie słychać ciosu: %s" % kind.title)
		monster.take_hit(999.0)
		await steps(2)
		check(_playing(place, kind.death_sound) >= 1, "%s znika bez dźwięku" % kind.title)
		place.free()
	await _stop()


func _monster_kinds() -> Array[MonsterKind]:
	var found: Array[MonsterKind] = []
	for file in DirAccess.get_files_at("res://resources/monsters/"):
		found.append(load("res://resources/monsters/" + file))
	return found


func test_animals_and_hunters_have_voices() -> void:
	await _start()
	var wolves: Hunters = main.get_node("World/Wolves")
	var wolf: Dictionary = wolves.animals[0]
	wolves._say(wolf, wolves.growl, 1.0)
	wolves._make_noise(wolf, wolves.growl_sound, 60.0)
	check(_playing(wolf.view, &"wolf_growl") == 1, "wilk nie warczy")
	var frogs: Wildlife = main.get_node("World/Frogs")
	rider.process_mode = Node.PROCESS_MODE_DISABLED
	rider.global_position = frogs.animals[0].view.global_position
	frogs._next_voice = 0.0
	await steps(2)
	check(_playing(frogs, &"frog") == 1, "żaby milczą")
	await _stop()


func test_village_plays_music_only_when_someone_is_near() -> void:
	await _start()
	var village: Village = main.get_node("World/IslanderVillage")
	await steps(40)
	check(village._music.stream_paused, "muzyka gra bez słuchaczy")
	rider.global_position = village.global_position + Vector3(6, 1, 0)
	await steps(40)
	check(not village._music.stream_paused, "przy ognisku nie słychać muzyki")
	await _stop()


func test_both_screens_listen_and_key_mutes() -> void:
	await _start()
	for id in [1, 2]:
		var view: SubViewport = main.get_node("Screen/View%d/Viewport" % id)
		check(view.audio_listener_enable_3d, "gracz %d nic nie słyszy" % id)
	set_key(KEY_M, true)
	set_key(KEY_M, false)
	await steps(2)
	check(AudioServer.is_bus_mute(0), "M nie wycisza")
	set_key(KEY_M, true)
	set_key(KEY_M, false)
	await steps(2)
	check(not AudioServer.is_bus_mute(0), "M nie włącza dźwięku z powrotem")
	await _stop()


func test_finished_sounds_clean_up() -> void:
	await _start()
	var player := Sounds.play_on(rider, &"punch")
	player.finished.emit()
	await steps(2)
	check(not is_instance_valid(player), "skończony dźwięk zostaje w świecie")
	await _stop()
