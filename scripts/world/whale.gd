class_name Whale
extends Node3D
## Wieloryb, który co jakiś czas wyskakuje z morza i wpada z pluskiem.

signal jumped

const JUMP_TIME := 3.4
const LENGTH := 20.0
const DEPTH := 5.0
const HEIGHT := 7.5

@export var pause: Vector2 = Vector2(9.0, 20.0)

var _wait: float = 3.0
var _time: float = -1.0

@onready var _body: Node3D = $Whale
@onready var _rig := ModelRig.new(_body)
@onready var _splash: GPUParticles3D = $Splash


func _ready() -> void:
	var colors := {"main": Color("33485c"), "second": Color("c9d6de"), "dark": Color("0f1216")}
	for part: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 700.0
		for i in part.mesh.get_surface_count():
			var material := StandardMaterial3D.new()
			material.albedo_color = colors[part.mesh.surface_get_material(i).resource_name]
			material.albedo_texture = load("res://assets/textures/hide_albedo.webp")
			material.vertex_color_use_as_albedo = true
			material.roughness = 0.25
			part.set_surface_override_material(i, material)
	_body.hide()


func _physics_process(delta: float) -> void:
	if _time < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			jump()
		return
	var before := _time / JUMP_TIME
	_time += delta
	var t := _time / JUMP_TIME
	_body.position = _place(t)
	_body.rotation.x = atan2(_place(t + 0.01).y - _place(t).y, LENGTH * 0.01)
	_body.rotation.z = sin(t * PI) * 0.7
	_rig.turn(&"Tail", Quaternion(Vector3.RIGHT, sin(_time * 4.0) * 0.35))
	_rig.turn(&"Limb1", Quaternion(Vector3.BACK, sin(_time * 3.0) * 0.3 + 0.2))
	_rig.turn(&"Limb2", Quaternion(Vector3.BACK, -sin(_time * 3.0) * 0.3 - 0.2))
	for crossing: float in [0.2, 0.8]:
		if before < crossing and t >= crossing:
			_splash.position = Vector3(0, 0.3, _place(crossing).z)
			_splash.restart()
			Sounds.play_on(_splash, &"big_splash", 260.0)
	if t >= 1.0:
		_time = -1.0
		_wait = randf_range(pause.x, pause.y)
		_body.hide()


func jump() -> void:
	rotation.y = randf() * TAU
	_time = 0.0
	_body.show()
	jumped.emit()


## Łuk skoku: 0 to start pod wodą, 0,5 najwyższy punkt, 1 powrót pod wodę.
func _place(t: float) -> Vector3:
	return Vector3(0, -DEPTH + (DEPTH + HEIGHT) * sin(clampf(t, 0.0, 1.0) * PI), LENGTH * (0.5 - t))
