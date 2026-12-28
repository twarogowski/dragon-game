class_name Trapdoor
extends Node3D
## Popękana płyta nad dołem. Gdy ktoś na niej stanie, trzęsie się i po chwili spada.

const SHAKE := 0.75
const GONE := 4.0
const DEPTH := 3.2
const THICK := 0.25
const FALLEN := -1.7  # niżej niż tyle nie da się już wrócić samemu

## Przybliżona wielkość dołu; komnata dopasowuje ją do kratki podłogi.
@export var size: Vector2 = Vector2(3.3, 3.3)

var look: DungeonKind

var _slab := StaticBody3D.new()
var _shape := CollisionShape3D.new()
var _shaking: float = 0.0
var _away: float = 0.0


func _init() -> void:
	add_child(_slab)
	_slab.add_child(_shape)


func _enter_tree() -> void:
	add_to_group("trapdoor")


## Czy punkt leży nad którymś z dołów; margin poszerza doły.
static func is_over_any(tree: SceneTree, point: Vector3, margin: float) -> bool:
	return tree.get_nodes_in_group("trapdoor").any(
		func(trap: Trapdoor) -> bool: return trap.covers(point, margin)
	)


func area() -> Rect2:
	return Rect2(Vector2(position.x, position.z) - size / 2, size)


## Wywołuje komnata, gdy wytnie już dół w podłodze.
func fit(hole: Rect2, new_look: DungeonKind) -> void:
	size = hole.size
	look = new_look
	position = Vector3(hole.get_center().x, 0, hole.get_center().y)
	_slab.collision_layer = 1 | DungeonShell.LAYER
	_shape.shape = BoxShape3D.new()
	_shape.shape.size = Vector3(size.x, THICK, size.y)
	_shape.position.y = -THICK / 2
	var stone := DungeonShell.material(look.floor_texture, look.floor_color.darkened(0.12))
	stone.vertex_color_use_as_albedo = false
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE / DungeonShell.TILE
	if look.pit_color.a > 0.0:
		_fill_with_glow()
	# Szpary między kawałkami zdradzają uważnym graczom, że to pułapka.
	var cut := size * Vector2(randf_range(0.36, 0.64), randf_range(0.36, 0.64))
	for i in 4:
		var corner := Vector2(i % 2, i / 2)
		var piece := Vector2(
			cut.x if corner.x == 0 else size.x - cut.x, cut.y if corner.y == 0 else size.y - cut.y
		)
		var middle := corner * cut + piece / 2 - size / 2
		var part := MeshInstance3D.new()
		part.mesh = BoxMesh.new()
		part.mesh.size = Vector3(piece.x - 0.09, THICK, piece.y - 0.09)
		part.material_override = stone
		part.position = Vector3(middle.x, -THICK / 2 - 0.01, middle.y)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slab.add_child(part)


## Lawa albo świecąca woda na dnie.
func _fill_with_glow() -> void:
	var pool := MeshInstance3D.new()
	pool.mesh = PlaneMesh.new()
	pool.mesh.size = size
	pool.material_override = SpellWave.glow(look.pit_color, look.pit_color.a)
	pool.position.y = -DEPTH + 0.7
	add_child(pool)


func covers(point: Vector3, margin := 0.0) -> bool:
	var way := point - global_position
	return absf(way.x) < size.x / 2 + margin and absf(way.z) < size.y / 2 + margin


func is_gone() -> bool:
	return _away > 0.0


func _physics_process(delta: float) -> void:
	if look == null:
		return
	if is_gone():
		_fall(delta)
	elif _shaking > 0.0:
		_shaking -= delta
		_slab.position = Vector3(randf_range(-0.03, 0.03), 0, randf_range(-0.03, 0.03))
		if _shaking <= 0.0:
			_away = GONE
			_shape.disabled = true
			Sounds.play_on(self, &"dragon_step", 40.0, 0.0)
	elif _riders_here().any(func(rider: Rider) -> bool: return rider.is_on_floor()):
		_shaking = SHAKE
		Sounds.play_on(self, &"land", 30.0, -4.0)


func _fall(delta: float) -> void:
	_slab.position = Vector3(0, maxf(_slab.position.y - 9.0 * delta, -DEPTH - 1.0), 0)
	for rider in _riders_here():
		if rider.global_position.y < global_position.y + FALLEN:
			rider.fighter.climb_out()
	for monster: Monster in get_tree().get_nodes_in_group("monster"):
		if covers(monster.global_position) and monster.global_position.y < global_position.y - 1.7:
			monster.take_hit(monster.max_health)
	_away -= delta
	if _away > 0.0:
		return
	if _riders_here().is_empty():
		_away = 0.0
		_slab.position = Vector3.ZERO
		_shape.disabled = false
	else:
		_away = 0.2  # ktoś jeszcze jest w dole


func _riders_here() -> Array[Rider]:
	var found: Array[Rider] = []
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.fighter.active and covers(rider.global_position):
			if absf(rider.global_position.y - global_position.y) < DEPTH + 1.0:
				found.append(rider)
	return found
