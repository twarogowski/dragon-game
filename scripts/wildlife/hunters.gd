class_name Hunters
extends Wildlife
## Wilki i niedźwiedzie: najpierw warczą, potem gonią i przewracają jeźdźca.
## Smoków się boją, a z daleka od swojego terenu rezygnują.

const REACH := 2.0

## Z tej odległości zwierzę zaczyna warczeć na jeźdźca.
@export_range(1, 40) var bold: float = 12.0
@export_range(1, 20) var chase_speed: float = 6.0
## Tyle sekund warczy, zanim ruszy. To czas na ucieczkę.
@export_range(0, 10) var warning_time: float = 1.6
## Jak daleko od swojego domu goni.
@export_range(5, 100) var leash: float = 38.0
@export_range(0, 60) var calm_time: float = 15.0
@export var growl: String = "Grrr!"
## Co słychać nocą; puste, gdy gatunek nie wyje.
@export var howl: String = ""
## Nagrania warczenia i wycia z assets/sounds/.
@export var growl_sound: StringName
@export var howl_sound: StringName
@export var day: DayCycle

## Tekst dymka, który pokazuje SpeechBubbles.
var speech: String = ""

var _speaker: Dictionary = {}
var _speech_time: float = 0.0
var _next_howl: float = 4.0


func _ready() -> void:
	super()
	add_to_group("speaker")
	add_to_group("hunters")
	for animal in animals:
		animal.anger = 0.0
		animal.calm = 0.0
		animal.fright = 0.0
		animal.frozen = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_speech_time = maxf(_speech_time - delta, 0.0)
	if _speech_time == 0.0:
		speech = ""
	if howl == "" or day == null or not day.is_night() or animals.is_empty():
		return
	_next_howl -= delta
	if _next_howl <= 0.0:
		_next_howl = _rng.randf_range(9.0, 18.0)
		var singers := animals.filter(_can_howl)
		if not singers.is_empty():
			var singer: Dictionary = singers[_rng.randi() % singers.size()]
			singer.wait = 3.0
			_say(singer, howl, 3.0)
			_make_noise(singer, howl_sound, 260.0)


## Podmuch: zwierzęta w pobliżu uciekają i na długo tracą ochotę na polowanie.
func scare_away(point: Vector3, reach: float) -> void:
	for animal in _near(point, reach):
		animal.anger = 0.0
		animal.calm = calm_time
		animal.fright = 3.0
		animal.goal = _escape(animal.view.global_position, point)
		animal.wait = 0.0


## Mróz: zwierzęta stoją jak lodowe posągi.
func freeze_near(point: Vector3, reach: float, seconds: float) -> void:
	for animal in _near(point, reach):
		animal.frozen = seconds
		_show_ice(animal, true)


func speech_point() -> Vector3:
	return _speaker.view.global_position + Vector3.UP * 1.6 * size


func is_chasing(animal: Dictionary) -> bool:
	return animal.anger > warning_time


func _walk(animal: Dictionary, rider: Node3D, gap: float, delta: float) -> void:
	if animal.frozen > 0.0:
		animal.frozen -= delta
		if animal.frozen <= 0.0:
			_show_ice(animal, false)
		return
	super(animal, rider, gap, delta)


func _choose(animal: Dictionary, rider: Node3D, gap: float, delta: float) -> float:
	animal.calm = maxf(animal.calm - delta, 0.0)
	if animal.fright > 0.0:
		animal.fright -= delta
		return chase_speed
	if not _wants_to_hunt(animal, rider, gap):
		if animal.anger > 0.0:
			animal.anger = 0.0
			animal.goal = animal.home
			animal.wait = 0.0
		return super(animal, rider, gap, delta)

	var before: float = animal.anger
	animal.anger = before + delta
	if before == 0.0:
		_say(animal, growl, warning_time)
		_make_noise(animal, growl_sound, 60.0)
	if not is_chasing(animal):
		animal.wait = 0.1  # stoi i patrzy na jeźdźca
		_turn_to(animal, rider.global_position)
		return pace
	if gap < REACH and rider.get_hit(animal.view):
		for other in animals:  # po udanym polowaniu całe stado ma dość
			other.calm = calm_time
		return pace
	# Każdy biegnie w trochę inne miejsce, żeby stado otaczało, a nie wchodziło na siebie.
	var side := Vector3(cos(animal.phase), 0, sin(animal.phase)) * 1.2
	animal.goal = rider.global_position + side
	animal.wait = 0.0
	return chase_speed


func _near(point: Vector3, reach: float) -> Array[Dictionary]:
	return animals.filter(
		func(animal: Dictionary) -> bool:
			return animal.view.global_position.distance_to(point) < reach
	)


func _show_ice(animal: Dictionary, on: bool) -> void:
	for part: MeshInstance3D in animal.view.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = SpellWave.glow(Color(0.7, 0.92, 1.0), 0.7) if on else null


func _wants_to_hunt(animal: Dictionary, rider: Rider, gap: float) -> bool:
	if animal.calm > 0.0 or not rider.can_be_hit() or _scary_dragon(animal) != null:
		return false
	if rider.global_position.distance_to(animal.home) > leash:
		return false
	return gap < (bold * 2.2 if animal.anger > 0.0 else bold)


func _head_tilt(animal: Dictionary) -> float:
	if speech != "" and speech == howl and is_same(_speaker, animal):
		return 0.75
	return super(animal)


func _can_howl(animal: Dictionary) -> bool:
	return animal.view.visible and animal.anger == 0.0


func _make_noise(animal: Dictionary, title: StringName, reach: float) -> void:
	if title != &"":
		Sounds.play_on(animal.view, title, reach)


func _say(animal: Dictionary, text: String, seconds: float) -> void:
	_speaker = animal
	speech = text
	_speech_time = seconds
