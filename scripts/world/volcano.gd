class_name Volcano
extends Node3D
## Krater z lawą. Co jakiś czas wyrzuca kawałki lawy; są niegroźne.

signal erupted

@export var pause: Vector2 = Vector2(25.0, 60.0)

var _wait: float = 8.0

@onready var _burst: GPUParticles3D = $Burst
@onready var _light: OmniLight3D = $Light


func _process(delta: float) -> void:
	_light.light_energy = 5.0 + sin(Time.get_ticks_msec() * 0.004) * 1.2
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(pause.x, pause.y)
		erupt()


func erupt() -> void:
	_burst.restart()
	erupted.emit()
