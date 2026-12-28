class_name Geyser
extends Node3D
## Gorące źródło, które co chwilę strzela wodą. Kto stoi w środku, leci w górę.

signal erupted

const PUSH := 21.0

@export_range(3, 120) var pause: float = 11.0
@export_range(0.5, 10) var length: float = 2.6

var _clock: float = 0.0
var _was_on: bool = false

@onready var _water: GPUParticles3D = $Water


func _ready() -> void:
	_clock = randf() * pause * 0.5


func _physics_process(delta: float) -> void:
	_clock = fposmod(_clock + delta, pause + length)
	var on := _clock > pause
	if on and not _was_on:
		erupted.emit()
		Sounds.play_on(self, &"geyser", 90.0)
	_was_on = on
	_water.emitting = on
	if not on:
		return
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var away := rider.global_position - global_position
		if rider.mount == null and Vector2(away.x, away.z).length() < 2.6 and away.y < 3.0:
			rider.velocity.y = PUSH
