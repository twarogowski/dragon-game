class_name Torch
extends StaticBody3D
## Wielki znicz na szczycie. Zapala go tylko ogień smoka.

signal lit
signal wrong_power

## Ile sekund trzeba w niego ziać.
@export_range(0.1, 10) var ignite_time: float = 0.8

var is_lit: bool = false

var _heat: float = 0.0
var _heated_now: bool = false
var _wrong_pause: float = 0.0

@onready var _flames: GPUParticles3D = $Flames
@onready var _light: OmniLight3D = $Light
@onready var _beam: MeshInstance3D = $Beam
@onready var _fireworks: GPUParticles3D = $Fireworks


func _physics_process(delta: float) -> void:
	_wrong_pause = maxf(_wrong_pause - delta, 0.0)
	if is_lit:
		return
	_heat = _heat + delta if _heated_now else maxf(_heat - delta, 0.0)
	_heated_now = false
	if _heat >= ignite_time:
		ignite()


func _process(_delta: float) -> void:
	if is_lit:
		_light.light_energy = randf_range(5.0, 7.0)


func power_point() -> Vector3:
	return global_position + Vector3.UP * 3.6


func power_radius() -> float:
	return 2.6


func receive_power(id: StringName, _from: Dragon = null) -> void:
	if is_lit:
		return
	if id == &"fire":
		_heated_now = true
	elif _wrong_pause == 0.0:
		_wrong_pause = 4.0
		wrong_power.emit()


## Po wczytaniu gry znicz zapala się po cichu, bez zaliczania questa.
func ignite(quietly: bool = false) -> void:
	if is_lit:
		return
	is_lit = true
	_flames.emitting = true
	_light.show()
	_beam.set_instance_shader_parameter("tint", Color(1.0, 0.5, 0.12, 0.8))
	Sounds.loop_on(self, &"campfire", 70.0)
	if not quietly:
		Sounds.play_on(self, &"ignite", 160.0)
		lit.emit()


func celebrate() -> void:
	_fireworks.emitting = true
	Sounds.play_on(self, &"firework", 900.0)
