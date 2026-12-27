class_name ChaseCamera
extends Camera3D
## Kamera lecąca za smokiem. Przy dużej prędkości poszerza widok.

@export var target: Dragon
@export_range(3, 40) var distance: float = 11.5
@export_range(0, 20) var height: float = 4.2
## Większa wartość oznacza, że kamera szybciej nadąża.
@export_range(0.5, 20) var follow_speed: float = 5.0
@export_range(40, 100) var base_fov: float = 65.0
@export_range(0, 40) var speed_fov: float = 16.0


func _ready() -> void:
	if target:
		global_position = _wanted_position()
		look_at(_look_point())


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var follow := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(_wanted_position(), follow)
	global_position.y = maxf(global_position.y, 0.8)
	look_at(_look_point())
	var rush := clampf(target.velocity.length() / target.flight.max_speed, 0.0, 1.4)
	fov = lerpf(fov, base_fov + speed_fov * rush, 1.0 - exp(-3.0 * delta))


func _wanted_position() -> Vector3:
	return target.global_position - target.forward() * distance + Vector3.UP * height


func _look_point() -> Vector3:
	return target.global_position + target.forward() * 5.0 + Vector3.UP * 1.8
