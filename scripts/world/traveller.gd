class_name Traveller
extends Node
## Pilnuje, na której wyspie jest gracz: ogłasza nowe wyspy i pokazuje, co wokół pada.

signal arrived(island: Island)

const RAIN: PackedScene = preload("res://scenes/rainfall.tscn")

@export var rider: Rider
@export var weather: Weather

var island: Island

var _particles: Dictionary[PackedScene, GPUParticles3D] = {}


func _physics_process(_delta: float) -> void:
	if rider.fighter.is_underground() or not rider.playing:  # pod ziemią nie pada
		for cloud: GPUParticles3D in _particles.values():
			cloud.emitting = false
		return
	var here := _find_island()
	if here != island:
		island = here
		if island:
			arrived.emit(island)
	_update_particles()


func _update_particles() -> void:
	var climate := island.climate if island else null
	var sky := SkyIsle.under(get_tree(), rider.global_position)
	if sky:
		climate = sky.style.climate
	var wanted: Dictionary[PackedScene, float] = {}
	if climate and climate.air:
		wanted[climate.air] = 1.0
	var amount := weather.fall_in(climate)
	if amount > 0.0:
		wanted[climate.falling if climate and climate.falling else RAIN] = amount
	for kind in wanted:
		if not _particles.has(kind):
			_particles[kind] = kind.instantiate()
			add_child(_particles[kind])
	var ahead := rider.velocity * 0.5
	for kind in _particles:
		var cloud := _particles[kind]
		cloud.emitting = wanted.has(kind)
		if cloud.emitting:
			cloud.amount_ratio = wanted[kind]
			cloud.global_position = rider.global_position + Vector3.UP * 13.0 + ahead


## Wyspa liczy się dopiero nad lądem, a nie nad morzem wokół niej.
func _find_island() -> Island:
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(rider.global_position):
			return isle if isle.height_at(rider.global_position) > -0.5 else island
	return null
