class_name TestPawn
extends Node3D
## Tymczasowy pionek do sprawdzania sterowania. Zastąpią go jeździec (T-007) i smok (T-008).

const AREA := 14.0
const MAX_HEIGHT := 6.0

@export_range(1, 2) var player_id: int = 1
@export var speed: float = 8.0

var controls: PlayerInput

@onready var _fire: Node3D = $Fire


func _ready() -> void:
	controls = PlayerInput.new(player_id)


func _process(delta: float) -> void:
	var move := controls.move()
	position += Vector3(move.x, controls.climb(), move.y) * speed * delta
	position = position.clamp(Vector3(-AREA, 0, -AREA), Vector3(AREA, MAX_HEIGHT, AREA))
	if move != Vector2.ZERO:
		rotation.y = atan2(-move.x, -move.y)
	_fire.visible = controls.is_held(&"fire")
	scale = Vector3.ONE * (1.25 if controls.is_held(&"interact") else 1.0)
