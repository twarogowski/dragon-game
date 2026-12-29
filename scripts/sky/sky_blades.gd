class_name SkyBlades
extends Node3D
## Śmigło wieży wiatrowej.


func _process(delta: float) -> void:
	rotate_z(delta * 0.9)
