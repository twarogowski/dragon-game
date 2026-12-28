class_name HeartDrop
extends Node3D
## Serce, które zostało po potworze. Podnosi je pierwszy ranny jeździec.

const MODEL: PackedScene = preload("res://assets/models/healheart.glb")

var _time: float = 0.0
var _view: Node3D


func _ready() -> void:
	_view = MODEL.instantiate()
	Prop.paint_model(_view, Color("ff3b4e"))
	add_child(_view)


func _physics_process(delta: float) -> void:
	_time += delta
	_view.rotation.y = _time * 2.0
	_view.position.y = 0.8 + sin(_time * 3.0) * 0.1
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var fighter := rider.fighter
		if not fighter.active or fighter.is_down or fighter.hearts >= Fighter.HEARTS:
			continue
		if rider.global_position.distance_to(global_position) < 1.3:
			fighter.heal(1)
			Sounds.play_on(rider, &"potion", 30.0, -4.0)
			queue_free()
			return
