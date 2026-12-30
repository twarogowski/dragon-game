class_name BurnerFire
extends Node3D
## Płomień palnika pod balonem.

var _sound: AudioStreamPlayer3D

@onready var _light: OmniLight3D = $Light
@onready var _flames: GPUParticles3D = $Flames


func _ready() -> void:
	_sound = Sounds.loop_on(self, &"campfire", 35.0, -7.0)


func set_lit(value: bool) -> void:
	_flames.emitting = value
	_light.visible = value
	if _sound:
		_sound.stream_paused = not value


func _process(_delta: float) -> void:
	_light.light_energy = randf_range(2.2, 3.0)
