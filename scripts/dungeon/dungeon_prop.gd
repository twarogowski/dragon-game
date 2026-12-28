class_name DungeonProp
extends Node3D
## Przedmiot w komnacie: model i pudełko, przez które nie da się przejść.

@export var model: PackedScene
## Wielkość pudełka; zero oznacza, że można przez przedmiot przejść.
@export var solid: Vector3 = Vector3.ZERO
@export var paint: Color = Color("a5603c")


func _ready() -> void:
	var prop := Prop.create(model, solid, paint)
	add_child(prop)
	if solid.y > 3.0:  # za filarem kamera też się zatrzymuje
		prop.collision_layer |= DungeonShell.LAYER
