class_name Ambience
extends Node
## Tło świata: morze, wiatr, deszcz, rzeka i zwierzęta krainy. Obaj gracze mają wspólne
## głośniki, więc każdy odgłos jest tak głośny, jak słyszy go gracz, który ma do niego bliżej.

const SHORE_REACH := 90.0  # tyle metrów od brzegu słychać morze
const RIVER_REACH := 38.0
const CHECK_TIME := 0.25
const FADE_TIME := 2.5
const SILENCE := 0.01
## Głośność nagrań, gdy odgłos jest najbliżej.
const LOUDNESS: Dictionary[StringName, float] = {
	&"sea": 0.55,
	&"wind": 0.5,
	&"cold_wind": 0.4,
	&"rain": 0.6,
	&"river": 0.5,
	&"lava": 0.6,
	&"cave": 0.5
}
const CREATURES := 0.4

@export var travellers: Array[Traveller] = []
@export var weather: Weather
@export var day: DayCycle
@export var dungeon: Dungeon

## Jak głośny ma być każdy odgłos, od 0 do 1.
var wanted: Dictionary[StringName, float] = {}

var _layers: Dictionary[StringName, AudioStreamPlayer] = {}
var _levels: Dictionary[StringName, float] = {}
var _check: float = 0.0


func _ready() -> void:
	weather.lightning.connect(_on_lightning)


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_TIME
		listen()
	for title: StringName in _layers.keys() + wanted.keys():
		_fade(title, delta)


## Sprawdza, co słychać wokół obu graczy.
func listen() -> void:
	wanted.clear()
	for traveller in travellers:
		if not traveller.rider.playing:
			continue
		if traveller.rider.fighter.is_underground():
			if dungeon.is_active():
				_hear(dungeon.kind.ambience, 0.8)
			continue
		var spot := traveller.rider.global_position
		var isle := traveller.island
		var climate := isle.climate if isle else null
		var ground := maxf(isle.height_at(spot), 0.0) if isle else 0.0
		var low := 1.0 - smoothstep(15.0, 90.0, spot.y - ground)  # w górze ziemię słychać słabiej
		_hear(&"sea", _shore(isle, spot) * (1.0 - smoothstep(15.0, 120.0, spot.y)))
		_hear(&"wind", smoothstep(25.0, 130.0, spot.y) * 0.8 + weather.fall * 0.2)
		var fall := weather.fall_in(climate)
		if climate == null or climate.falling == null:
			_hear(&"rain", sqrt(fall))
		if climate == null:
			continue
		if climate.windy:
			_hear(&"cold_wind", 0.7 + 0.3 * fall)
		var creatures := climate.night_sound if day.is_night() else climate.day_sound
		if creatures != &"":
			_hear(creatures, low * (1.0 - fall))
		if climate.river_speed > 0.0:
			_hear(&"river", _near_path(isle, isle.river, spot) * low)
		_hear(&"lava", _near_path(isle, isle.lava, spot) * low)


func _hear(title: StringName, level: float) -> void:
	wanted[title] = maxf(wanted.get(title, 0.0), clampf(level, 0.0, 1.0))


## 1 nad morzem i na plaży, 0 daleko w głębi wyspy.
func _shore(isle: Island, spot: Vector3) -> float:
	if isle == null or isle.height_at(spot) < 0.3:
		return 1.0
	for away: float in [8.0, 16.0, 28.0, 42.0, 60.0, 78.0]:
		for i in 8:
			var way := Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8))
			if isle.height_at(spot + way * away) < 0.0:
				return 1.0 - away / SHORE_REACH
	return 0.0


func _near_path(isle: Island, path: PackedVector2Array, spot: Vector3) -> float:
	var local := Vector2(spot.x - isle.global_position.x, spot.z - isle.global_position.z)
	var gap := RIVER_REACH
	for point in path:
		gap = minf(gap, point.distance_to(local))
	return 1.0 - gap / RIVER_REACH


func _fade(title: StringName, delta: float) -> void:
	var level: float = move_toward(
		_levels.get(title, 0.0), wanted.get(title, 0.0), delta / FADE_TIME
	)
	_levels[title] = level
	if level > SILENCE and not _layers.has(title):
		_layers[title] = _create_layer(title)
	if _layers.has(title):
		var layer := _layers[title]
		layer.volume_linear = level * LOUDNESS.get(title, CREATURES)
		layer.stream_paused = level <= SILENCE


func _create_layer(title: StringName) -> AudioStreamPlayer:
	var layer := AudioStreamPlayer.new()
	layer.stream = Sounds.variants(title)[0]
	layer.bus = Sounds.AMBIENCE
	Sounds.make_endless(layer.stream)
	add_child(layer)
	layer.play(randf() * layer.stream.get_length())
	return layer


## Grzmot przychodzi chwilę po błysku, tak jak w prawdziwej burzy.
func _on_lightning() -> void:
	await get_tree().create_timer(randf_range(0.8, 2.6), false).timeout
	if is_inside_tree():
		Sounds.announce(self, &"thunder", randf_range(-8.0, -2.0))
