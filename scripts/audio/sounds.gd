class_name Sounds
extends RefCounted
## Odtwarza nagrania po nazwie. Dźwięk „goose” to plik assets/sounds/goose.ogg
## albo kilka odmian: goose_1.ogg, goose_2.ogg, z których za każdym razem losuje się inna.

const FOLDER := "res://assets/sounds/"
const EFFECTS := &"Effects"
const AMBIENCE := &"Ambience"
## Tyle razy ciszej słychać dźwięk na granicy zasięgu niż tuż obok.
const FADE := 12.0
## Słucha kamera, która leci kilka metrów za graczem; bliżej niż tyle nic nie cichnie.
const EAR_DISTANCE := 7.0

static var _library: Dictionary[StringName, Array] = {}


## Wszystkie odmiany dźwięku; pusta lista, gdy nie ma takiego pliku.
static func variants(title: StringName) -> Array:
	if not _library.has(title):
		var found: Array[AudioStream] = []
		if ResourceLoader.exists(FOLDER + title + ".ogg"):
			found.append(load(FOLDER + title + ".ogg"))
		while ResourceLoader.exists("%s%s_%d.ogg" % [FOLDER, title, found.size() + 1]):
			found.append(load("%s%s_%d.ogg" % [FOLDER, title, found.size() + 1]))
		if found.is_empty():
			push_error("Brak dźwięku: %s" % title)
		_library[title] = found
	return _library[title]


## Zwalnia wczytane nagrania, np. przy zamykaniu gry.
static func forget() -> void:
	_library.clear()


## Dźwięk w świecie: cichnie z odległością i podąża za źródłem.
static func play_on(
	source: Node3D, title: StringName, reach: float = 60.0, volume: float = 0.0
) -> AudioStreamPlayer3D:
	var player := _create(source, title, reach)
	if player == null:
		return null
	player.volume_db = volume
	player.pitch_scale = randf_range(0.93, 1.07)
	player.finished.connect(player.queue_free)
	player.play()
	return player


## Dźwięk w świecie, który trwa bez końca, np. ognisko.
static func loop_on(
	source: Node3D, title: StringName, reach: float = 60.0, volume: float = 0.0
) -> AudioStreamPlayer3D:
	var player := _create(source, title, reach)
	if player == null:
		return null
	player.volume_db = volume
	make_endless(player.stream)
	# Losowy początek, żeby dwa ogniska nie grały równo.
	player.play(randf() * player.stream.get_length())
	return player


## Dźwięk dla obu graczy, niezależny od miejsca, np. ukończony quest.
static func announce(source: Node, title: StringName, volume: float = 0.0) -> AudioStreamPlayer:
	var streams := variants(title)
	if streams.is_empty():
		return null
	var player := AudioStreamPlayer.new()
	player.stream = streams.pick_random()
	player.bus = EFFECTS
	player.volume_db = volume
	player.finished.connect(player.queue_free)
	source.add_child(player)
	player.play()
	return player


static func make_endless(stream: AudioStream) -> void:
	(stream as AudioStreamOggVorbis).loop = true


static func _create(source: Node3D, title: StringName, reach: float) -> AudioStreamPlayer3D:
	var streams := variants(title)
	if streams.is_empty():
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = streams.pick_random()
	player.bus = EFFECTS
	player.max_distance = reach
	player.unit_size = maxf(reach / FADE, EAR_DISTANCE)
	source.add_child(player)
	return player
