class_name DungeonGate
extends Usable
## Wejście do lochu na wyspie. Wchodzą razem wszyscy, którzy grają.

const TOGETHER := 9.0  # tak blisko muszą stać wszyscy

@export var kind: DungeonKind
@export var model: PackedScene
@export var dungeon: Dungeon


func _ready() -> void:
	add_to_group("dungeon_gate")
	reach = 6.5
	add_child(Prop.create(model, Vector3.ZERO, Color.WHITE))
	for box: Array in [
		[Vector3(-2.0, 2.0, 0.6), Vector3(1.6, 4.0, 4.6)],
		[Vector3(2.0, 2.0, 0.6), Vector3(1.6, 4.0, 4.6)],
		[Vector3(0, 2.0, 1.4), Vector3(5.0, 4.0, 3.0)],
	]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[1]
		body.position = box[0]
		body.add_child(shape)
		add_child(body)


func prompt_for(rider: Rider) -> String:
	if rider.mount or rider.fighter.active:
		return ""
	return kind.enter_text if can_use(rider) else "Poczekaj przy bramie na drugiego gracza"


func can_use(_rider: Rider) -> bool:
	return is_party_here(TOGETHER)


func use(_rider: Rider) -> void:
	dungeon.enter(self)


## Miejsce przed bramą dla wracającego gracza.
func doorstep(index: int) -> Transform3D:
	var side := -1.2 if index == 0 else 1.2
	var spot := global_transform * Vector3(side, 0.0, -5.0)
	for island: Island in get_tree().get_nodes_in_group("island"):
		if island.contains(spot):
			spot.y = maxf(island.height_at(spot), 0.0) + 0.1
	return Transform3D(Basis(Vector3.UP, global_rotation.y), spot)
