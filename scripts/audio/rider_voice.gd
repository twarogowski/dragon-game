class_name RiderVoice
extends Node3D
## Odgłosy jeźdźca: kroki zależne od podłoża, gwizd i uderzenia.

const STRIDE := 1.5  # metry między krokami

@export var rider: Rider

var _walked: float = 0.0
var _was_swimming: bool = false


func _ready() -> void:
	rider.was_hit.connect(_on_was_hit)
	rider.whistled.connect(func(_heard: bool) -> void: Sounds.play_on(self, &"whistle", 80.0, -4.0))


func _physics_process(delta: float) -> void:
	if rider.sailor.is_swimming != _was_swimming:
		_was_swimming = rider.sailor.is_swimming
		if _was_swimming:
			Sounds.play_on(self, &"splash", 40.0, -8.0)
	if rider.mount or not rider.is_on_floor():
		return
	_walked += Vector2(rider.velocity.x, rider.velocity.z).length() * delta
	if _walked > STRIDE:
		_walked = 0.0
		Sounds.play_on(self, ground_sound(), 25.0, -12.0)


## Po czym idzie jeździec: po wodzie, śniegu czy trawie.
func ground_sound() -> StringName:
	var spot := rider.global_position
	if rider.fighter.is_underground():
		return rider.fighter.step_sound
	var city := SkyCity.of(get_tree())
	if city and city.carries(spot):
		return &"step_wood"
	if spot.y < 0.1:
		return &"step_water"
	if SkyIsle.under(get_tree(), spot):
		return &"step_grass"
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(spot) and spot.y > isle.climate.snow_height:
			return &"step_snow"
	return &"step_grass"


func _on_was_hit(_stolen: bool) -> void:
	Sounds.play_on(self, &"punch", 50.0)
	Sounds.play_on(self, &"ow", 50.0, -4.0)
