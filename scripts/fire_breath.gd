class_name FireBreath
extends Node3D
## Płomień z paszczy: cząsteczki i migoczące światło.

const LIGHT_ENERGY := 5.0

var active: bool = false:
	set(value):
		active = value
		if is_node_ready():
			_flames.emitting = value

## Zasięg i wielkość płomienia; 1 to smok bez dołożonych punktów mocy.
var power: float = 1.0:
	set(value):
		power = value
		if is_node_ready():
			_flames.scale = Vector3.ONE * power

@onready var _flames: GPUParticles3D = $Flames
@onready var _light: OmniLight3D = $Light


func _process(delta: float) -> void:
	var target := LIGHT_ENERGY * power * randf_range(0.7, 1.2) if active else 0.0
	_light.light_energy = lerpf(_light.light_energy, target, 1.0 - exp(-14.0 * delta))
	_light.visible = _light.light_energy > 0.05
