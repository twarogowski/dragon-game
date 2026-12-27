class_name RiderModel
extends Node3D
## Porusza rękami, nogami i peleryną jeźdźca. Nie wpływa na ruch postaci.

var speed: float = 0.0
var airborne: bool = false
var sitting: bool = false

var _step: float = 0.0
var _time: float = 0.0

@onready var _root: Node3D = $Rider
@onready var _torso: Node3D = $Rider/Torso
@onready var _head: Node3D = $Rider/Torso/Head
@onready var _cape: Node3D = $Rider/Torso/Cape


func _process(delta: float) -> void:
	_time += delta
	_step += delta * (3.0 + speed * 1.15) if speed > 0.2 else 0.0
	var stride := clampf(speed / 6.0, 0.0, 1.0)
	var ease_out := 1.0 - exp(-14.0 * delta)
	for side: float in [1.0, -1.0]:
		var letter := "R" if side > 0.0 else "L"
		var thigh := Vector3.ZERO
		var shin := 0.0
		var arm := Vector3(0.0, 0.0, side * 0.12)
		if sitting:
			thigh = Vector3(1.15, 0.0, side * 0.62)
			shin = -1.2
			arm = Vector3(0.95, 0.0, side * 0.05)
		elif airborne:
			thigh.x = 0.7 if side > 0.0 else -0.25
			shin = -0.9
			arm = Vector3(-0.3, 0.0, side * 1.1)
		else:
			var swing := sin(_step) * side
			thigh.x = swing * 0.85 * stride
			shin = -maxf(-cos(_step) * side, 0.0) * 1.1 * stride
			arm.x = -swing * 0.9 * stride
		_blend("Rider/Thigh" + letter, thigh, ease_out)
		_blend("Rider/Thigh%s/Shin%s" % [letter, letter], Vector3(shin, 0.0, 0.0), ease_out)
		_blend("Rider/Torso/Arm" + letter, arm, ease_out)
	var lean := -0.16 * stride if not sitting else -0.12
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, ease_out)
	_head.rotation.x = -_torso.rotation.x * 0.8 + sin(_time * 1.4) * 0.02
	var wind := 0.75 if sitting or airborne else stride * 0.6
	_cape.rotation.x = lerpf(_cape.rotation.x, -wind + sin(_time * 5.0) * 0.06, ease_out)
	_root.position.y = absf(sin(_step)) * 0.05 * stride


func _blend(path: NodePath, target: Vector3, weight: float) -> void:
	var part: Node3D = get_node(path)
	part.rotation = part.rotation.lerp(target, weight)
