class_name Dock
extends StaticBody3D
## Pomost z dwiema łódkami. Początek stoi na plaży, a koniec, w stronę -Z, na głębokiej wodzie.

const MODEL: PackedScene = preload("res://assets/models/dock.glb")
const LENGTH := 16.0
const DECK := 1.0  # wysokość desek nad wodą

@export var cloth: Color = Color.WHITE

var boats: Array[Boat] = []


func _init() -> void:
	add_to_group("dock")
	collision_mask = 0


func _ready() -> void:
	var view := Prop.view_of(MODEL, cloth)
	add_child(view)
	_add_box(
		Vector3(3.2, 0.5, LENGTH + 0.6), Transform3D(Basis(), Vector3(0, DECK - 0.25, -LENGTH / 2))
	)
	var slope := atan2(1.32, 4.4)
	var ramp := Transform3D(Basis(Vector3.RIGHT, slope), Vector3(0, DECK - 0.92, 2.7))
	_add_box(Vector3(3.2, 0.5, 5.2), ramp)
	var light := OmniLight3D.new()
	light.position = Vector3(1.15, 3.3, -15.6)
	light.light_color = Color("ffcf8a")
	light.omni_range = 9.0
	light.light_energy = 1.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 60.0
	light.distance_fade_length = 20.0
	add_child(light)


## Łódki należą do świata, bo odpływają od pomostu.
func launch(world: Node3D) -> void:
	for has_sail: bool in [false, true]:
		var boat := Boat.new()
		boat.has_sail = has_sail
		boat.dock = self
		boat.cloth = cloth
		boat.name = String(name) + ("Sail" if has_sail else "Row")
		var side := 3.5 if has_sail else -3.0
		boat.transform = transform.translated_local(Vector3(side, -position.y, -12.2))
		world.add_child(boat)
		boats.append(boat)


## Środek desek, na których można bezpiecznie stanąć.
func deck_place() -> Vector3:
	return to_global(Vector3(0, DECK + 0.1, -8.0))


func _add_box(size: Vector3, place: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = place
	add_child(shape)
