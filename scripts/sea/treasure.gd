class_name Treasure
extends Usable
## Zakopany skarb pod czerwonym krzyżem na plaży. Trzeba kopać kilka razy.

signal dug_up

const CROSS: PackedScene = preload("res://assets/models/treasurecross.glb")
const DIGS := 3
const SAND := Color("e0c48c")

var digs: int = 0

var _cross: Node3D
var _chest: Node3D


func _ready() -> void:
	reach = 3.0
	add_to_group("treasure")
	_cross = Prop.view_of(CROSS, Color("d8362a"))
	_cross.scale = Vector3.ONE * 1.3
	_cross.position.y = 0.8  # pochylony, bo leżącego na płask nie widać z daleka
	_cross.rotation.x = 1.0
	add_child(_cross)
	_chest = Node3D.new()
	_chest.position.y = -1.1
	add_child(_chest)
	for part: PackedScene in [Chest.BASE, Chest.LID]:
		var view := Prop.view_of(part, Color.WHITE)
		_chest.add_child(view)
		if part == Chest.LID:
			view.position = Vector3(0, 0.56, 0.43)
			view.rotation.x = Chest.OPEN
	_chest.visible = false


func prompt_for(_rider: Rider) -> String:
	return "kop! (%d z %d)" % [digs + 1, DIGS] if digs < DIGS else ""


func use(_rider: Rider) -> void:
	if digs >= DIGS:
		return
	digs += 1
	Sounds.play_on(self, &"step_snow", 40.0, 4.0)
	DustBurst.at(self, global_position + Vector3.UP * 0.4, 1.3, SAND)
	_chest.visible = true
	create_tween().tween_property(_chest, "position:y", -1.1 + digs * 0.37, 0.3)
	if digs < DIGS:
		return
	_cross.visible = false
	remove_from_group("treasure")  # znika z mapki i z podpowiedzi
	Sounds.play_on(self, &"chest", 40.0, -2.0)
	Sounds.announce(get_parent(), &"coins", -4.0)
	DustBurst.at(self, global_position + Vector3.UP * 1.0, 1.4, Color("ffd76a"))
	get_tree().create_timer(8.0, false).timeout.connect(queue_free)
	dug_up.emit()
