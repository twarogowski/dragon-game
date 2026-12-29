class_name BurnerFire
extends Node3D
## Płomień palnika pod balonem.

@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	Sounds.loop_on(self, &"campfire", 35.0, -7.0)


func _process(_delta: float) -> void:
	_light.light_energy = randf_range(2.2, 3.0)
