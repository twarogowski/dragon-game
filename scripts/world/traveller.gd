class_name Traveller
extends Node
## Pilnuje, na której wyspie jest gracz: ogłasza nowe wyspy i włącza jej pogodę.

signal arrived(island: Island)

@export var rider: Rider

var island: Island

var _weather: Dictionary[PackedScene, GPUParticles3D] = {}


func _physics_process(_delta: float) -> void:
	var here := _find_island()
	if here != island:
		island = here
		if island:
			arrived.emit(island)
	_update_weather(island.climate.weather if island else null)


func _update_weather(now: PackedScene) -> void:
	if now and not _weather.has(now):
		_weather[now] = now.instantiate()
		add_child(_weather[now])
	for kind in _weather:
		_weather[kind].emitting = kind == now
	if now:
		var ahead := rider.velocity * 0.5
		_weather[now].global_position = rider.global_position + Vector3.UP * 13.0 + ahead


## Wyspa liczy się dopiero nad lądem, a nie nad morzem wokół niej.
func _find_island() -> Island:
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(rider.global_position):
			return isle if isle.height_at(rider.global_position) > -0.5 else island
	return null
