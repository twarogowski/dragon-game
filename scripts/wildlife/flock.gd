class_name Flock
extends Wildlife
## Klucz ptaków: leci w kształcie litery V dookoła wyspy, wysoko nad ziemią.

const ABOVE_GROUND := 22.0

@export_range(20, 400) var circle: float = 215.0
@export_range(0.5, 10) var spacing: float = 2.6

var altitude: float = 0.0


func _ready() -> void:
	altitude = _highest_on_circle(island.global_position, circle) + ABOVE_GROUND
	super()


func _find_place() -> Vector3:
	return island.global_position


func _fly(animal: Dictionary) -> void:
	var row := (int(animal.index) + 1) / 2
	var side := 1.0 if int(animal.index) % 2 == 0 else -1.0
	var turn := (_time * pace - row * spacing) / circle
	var far := circle + side * row * spacing
	var bob := sin(_time * 0.8 + animal.phase) * 0.35
	var view: Node3D = animal.view
	view.global_position = (
		island.global_position + Vector3(cos(turn) * far, altitude + bob, sin(turn) * far)
	)
	view.rotation = Vector3(0.0, -turn - PI, 0.0)
	var beat: float = _time * 6.5 + animal.phase
	_flap(animal, sin(beat) * 0.45, sin(beat - 1.0) * 0.4)
