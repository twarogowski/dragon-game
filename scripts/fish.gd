class_name Fish
extends Area3D
## Ryba do podniesienia. Zbiera ją jeździec, który na nią wejdzie.

@export_range(0, 100) var xp: int = 5
@export_range(1, 300) var respawn_time: float = 30.0

var _time: float = 0.0

@onready var _model: Node3D = $Model


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_model.position.y = 0.65 + sin(_time * 2.5) * 0.12
	_model.rotate_y(delta * 1.6)


func _on_body_entered(body: Node3D) -> void:
	var rider := body as Rider
	if rider == null or rider.profile == null or not visible:
		return
	hide()
	rider.profile.fish += 1
	Sounds.play_on(self, &"fish", 40.0, -4.0)
	rider.profile.gain_xp(xp)
	get_tree().create_timer(respawn_time, false).timeout.connect(show)
