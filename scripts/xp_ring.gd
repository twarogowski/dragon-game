class_name XpRing
extends Area3D
## Świecąca obręcz. Smok, który przez nią przeleci, zdobywa doświadczenie.

@export_range(1, 500) var xp: int = 25
@export_range(0, 100) var coins: int = 3
@export_range(1, 120) var respawn_time: float = 20.0

var ready_to_collect: bool = true

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_mesh.rotate_object_local(Vector3.UP, delta)


func _on_body_entered(body: Node3D) -> void:
	var dragon := body as Dragon
	if dragon == null or dragon.profile == null or not ready_to_collect:
		return
	ready_to_collect = false
	hide()
	dragon.profile.gain_xp(xp)
	dragon.profile.bag.coins += coins
	Sounds.play_on(self, &"ring", 120.0)
	get_tree().create_timer(respawn_time, false).timeout.connect(_respawn)


func _respawn() -> void:
	ready_to_collect = true
	show()
