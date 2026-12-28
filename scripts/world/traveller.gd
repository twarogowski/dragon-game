class_name Traveller
extends Node
## Pilnuje, na której wyspie jest gracz: ogłasza nowe wyspy i włącza śnieg.

signal arrived(island: Island)

@export var rider: Rider

var island: Island

var _snow: GPUParticles3D


func _ready() -> void:
	_snow = preload("res://scenes/snowfall.tscn").instantiate()
	add_child(_snow)


func _physics_process(_delta: float) -> void:
	var here := _find_island()
	if here != island:
		island = here
		if island:
			arrived.emit(island)
	var snowing := island != null and island.climate.snowfall
	_snow.emitting = snowing
	if snowing:
		_snow.global_position = rider.global_position + Vector3.UP * 13.0 + rider.velocity * 0.5


## Wyspa liczy się dopiero nad lądem, a nie nad morzem wokół niej.
func _find_island() -> Island:
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(rider.global_position):
			return isle if isle.height_at(rider.global_position) > -0.5 else island
	return null
