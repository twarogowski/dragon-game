class_name SkyBalloon
extends Node3D
## Wielki balon nad platformą: kołysze się na wietrze, a nocą świeci od palnika.

const MODEL: PackedScene = preload("res://assets/models/skyballoon.glb")
const FIRE: PackedScene = preload("res://scenes/burner_fire.tscn")
const RADIUS := 13.0
const BURNER := -22.4  # palnik pod środkiem czaszy
const GLOW := 0.5
const SWAY := 0.02  # radiany

var day: DayCycle

## Czy palnik płonie. Zgasły balon nie świeci w nocy.
var is_lit: bool = true:
	set(value):
		is_lit = value
		_fire.set_lit(value)

var _cloth: Array[StandardMaterial3D] = []
var _time: float = 0.0
var _model: Node3D
var _fire: BurnerFire


static func create(paint: Color, size: float) -> SkyBalloon:
	var balloon := SkyBalloon.new()
	balloon.scale = Vector3.ONE * size
	balloon._dress(paint)
	return balloon


## Miejsce palnika w świecie.
func burner() -> Vector3:
	return _fire.global_position


func _process(delta: float) -> void:
	_time += delta
	_model.rotation.x = sin(_time * 0.41) * SWAY
	_model.rotation.z = sin(_time * 0.33 + 1.7) * SWAY
	var night := day.night_amount() if day and is_lit else 0.0
	var flicker := 0.9 + 0.1 * sin(_time * 7.0) * sin(_time * 3.1)
	for material in _cloth:
		material.emission_energy_multiplier = night * GLOW * flicker


func _dress(paint: Color) -> void:
	_time = paint.h * 40.0  # każdy kołysze się w swoim rytmie
	_model = MODEL.instantiate()
	add_child(_model)
	Prop.paint_model(_model, paint)
	var shell: MeshInstance3D = _model.find_child("Shell", true, false)
	for i in shell.mesh.get_surface_count():
		var material: StandardMaterial3D = shell.get_surface_override_material(i).duplicate()
		material.emission_enabled = true
		material.emission = material.albedo_color.lerp(Color("ff9a3c"), 0.45)
		material.emission_energy_multiplier = 0.0
		shell.set_surface_override_material(i, material)
		_cloth.append(material)
	(_model.find_child("Net", true, false) as MeshInstance3D).visibility_range_end = 420.0
	_fire = FIRE.instantiate()
	_fire.position.y = BURNER
	_model.add_child(_fire)
