class_name FloorPlate
extends Node3D
## Płyta naciskowa: ugina się, gdy ktoś na niej stanie.

signal stepped

const MODEL: PackedScene = preload("res://assets/models/floorplate.glb")
const HALF := 1.1
const PLAIN := Color("9fd8ff")

## Numer znaku z RuneSign; -1 to zwykła płyta.
var sign_id: int = -1:
	set(value):
		sign_id = value
		_refresh()
var is_lit: bool = false:
	set(value):
		if value != is_lit:
			is_lit = value
			_refresh()
var is_pressed: bool = false

var _view := Node3D.new()
var _mark := MeshInstance3D.new()


func _init() -> void:
	add_child(_view)
	_view.add_child(_mark)


func _ready() -> void:
	var stone: Node3D = MODEL.instantiate()
	Prop.paint_model(stone, Color.WHITE)
	_view.add_child(stone)
	_mark.rotation.x = -PI / 2
	_mark.position.y = 0.1
	_mark.material_override = RuneSign.paint()
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_refresh()


func _physics_process(delta: float) -> void:
	var was_pressed := is_pressed
	is_pressed = false
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.fighter.active and holds(rider.global_position):
			is_pressed = true
	_view.position.y = move_toward(_view.position.y, -0.05 if is_pressed else 0.0, 0.5 * delta)
	if is_pressed and not was_pressed:
		stepped.emit()


func holds(point: Vector3) -> bool:
	var way := global_transform.affine_inverse() * point
	return absf(way.x) < HALF and absf(way.z) < HALF and absf(way.y) < 0.5


func _refresh() -> void:
	if sign_id >= 0:
		_mark.mesh = RuneSign.row([sign_id], 1.3, 1 if is_lit else 0)
		return
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.62
	ring.rings = 24
	ring.ring_segments = 4
	_mark.mesh = ring
	_mark.rotation.x = 0.0
	var light := 1.0 if is_lit else RuneSign.DIM
	(_mark.material_override as StandardMaterial3D).albedo_color = (
		PLAIN * Color(light, light, light)
	)
