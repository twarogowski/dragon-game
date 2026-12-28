class_name SecretWall
extends StaticBody3D
## Popękana ściana, za którą jest ukryta komnata. Rozbija ją kilka ciosów miecza.

const HITS := 3
const HINT_AT := 4.5

var dungeon: Dungeon
var look: DungeonKind

var _left: int = HITS
var _hinted: bool = false


func _ready() -> void:
	add_to_group("breakable")
	collision_layer = 1 | DungeonShell.LAYER
	var view := MeshInstance3D.new()
	view.mesh = DungeonShell.cracked_panel(global_position, look)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(DungeonShell.DOOR_WIDTH, DungeonShell.DOOR_HEIGHT, 0.4)
	shape.position = Vector3(0, DungeonShell.DOOR_HEIGHT / 2, 0.2)
	add_child(shape)


func _physics_process(_delta: float) -> void:
	if _hinted:
		return
	for rider in dungeon.party:
		if rider.global_position.distance_to(global_position) < HINT_AT:
			_hinted = true
			Sounds.play_on(self, &"gust", 20.0, -14.0)
			dungeon.announced.emit("Ze szczelin w ścianie wieje…", 2.5)


func hit() -> void:
	_left -= 1
	Sounds.play_on(get_parent(), &"rubble", 40.0, 2.0)
	var middle := global_position + Vector3.UP * 1.6
	DustBurst.at(self, middle, 0.8, Color("b9b4c4"))
	if _left > 0:
		return
	for side: float in [-1.2, 1.2]:
		DustBurst.at(self, middle + basis.x * side, 1.6, Color("b9b4c4"))
	dungeon.announced.emit("Ukryta komnata!", 3.0)
	queue_free()
