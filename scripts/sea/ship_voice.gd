class_name ShipVoice
extends Node3D
## Odgłosy dużego statku: skrzypienie kadłuba i łopot żagli. Śpi razem z załogą.


func _ready() -> void:
	var ship: Ship = get_parent()
	Sounds.loop_on(self, &"boat_creak", 60.0, -9.0)
	if ship.kind.length > 15.0:
		var sails := Node3D.new()
		sails.position.y = 9.0
		add_child(sails)
		Sounds.loop_on(sails, &"sail_flap", 70.0, -15.0)


## Śpiący węzeł zatrzymuje też swoje odtwarzacze.
func wake(is_awake: bool) -> void:
	var mode := Node.PROCESS_MODE_INHERIT if is_awake else Node.PROCESS_MODE_DISABLED
	if process_mode != mode:
		process_mode = mode
