class_name Campfire
extends Node3D
## Ognisko w środku wioski.

@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	var view := Prop.create(
		preload("res://assets/models/bonfire.glb"), Vector3(2.0, 0.8, 2.0), Color.WHITE
	)
	add_child(view)
	Sounds.loop_on(self, &"campfire", 40.0, -4.0)


func _process(_delta: float) -> void:
	_light.light_energy = randf_range(2.6, 3.4)
