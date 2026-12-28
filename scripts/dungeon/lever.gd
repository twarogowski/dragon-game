class_name Lever
extends Usable
## Dźwignia na kamiennym słupku.

signal pulled

const BASE: PackedScene = preload("res://assets/models/leverbase.glb")
const ARM: PackedScene = preload("res://assets/models/leverarm.glb")
const TILT := 0.65

## Taką dźwignię można pociągnąć tylko raz.
@export var once: bool = true

var is_down: bool = false

var _arm: Node3D


func _ready() -> void:
	reach = 2.4
	add_child(Prop.create(BASE, Vector3(0.8, 1.2, 0.8), Color.WHITE))
	_arm = ARM.instantiate()
	Prop.paint_model(_arm, Color("d8483a"))
	add_child(_arm)
	_arm.position.y = 0.75
	_arm.rotation.x = -TILT


func _physics_process(delta: float) -> void:
	_arm.rotation.x = move_toward(_arm.rotation.x, TILT if is_down else -TILT, 5.0 * delta)


func prompt_for(rider: Rider) -> String:
	return "" if not rider.fighter.active or (once and is_down) else "pociągnij dźwignię"


func use(_rider: Rider) -> void:
	is_down = not is_down
	Sounds.play_on(self, &"lever", 40.0, 0.0)
	pulled.emit()
