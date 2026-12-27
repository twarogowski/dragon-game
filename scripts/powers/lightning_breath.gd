class_name LightningBreath
extends DragonPower
## Iskry elektryczne: poszarpane błyskawice, które co chwilę zmieniają kształt.

const BOLTS := 4
const SEGMENTS := 10
const REDRAW_TIME := 0.045

var _wait: float = 0.0
var _mesh := ImmediateMesh.new()

@onready var _bolts: MeshInstance3D = $Bolts
@onready var _sparks: GPUParticles3D = $Sparks
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	_bolts.mesh = _mesh


func _process(delta: float) -> void:
	_sparks.emitting = active
	_bolts.visible = active
	_light.visible = active
	if not active:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = REDRAW_TIME
		_light.light_energy = randf_range(2.0, 7.0)
		_draw_bolts()


func _draw_bolts() -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := reach * strength
	var wide := far * tan(deg_to_rad(spread)) * 0.8
	for i in BOLTS:
		var angle := randf() * TAU
		var end := Vector3(cos(angle), sin(angle), 0.0) * wide * sqrt(randf())
		end.z = -far * randf_range(0.7, 1.0)
		var points := _bolt(Vector3.ZERO, end, 0.9)
		_add_ribbon(points, 0.055)
		var fork := points[randi_range(3, SEGMENTS - 3)]
		var side := Vector3(randf_range(-2, 2), randf_range(-2, 2), -randf_range(1.5, 4))
		_add_ribbon(_bolt(fork, fork + side, 0.45), 0.03)
	_mesh.surface_end()


func _bolt(from: Vector3, to: Vector3, jitter: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-0.4, 0.4))
		points.append(from.lerp(to, t) + shake * jitter * sin(t * PI))
	return points


## Rysuje jasny rdzeń i szerszą poświatę, na krzyż, żeby było je widać z każdej strony.
func _add_ribbon(points: PackedVector3Array, width: float) -> void:
	for layer: Array in [[width * 4.5, Color(color, 0.28)], [width, Color(0.95, 0.98, 1.0, 1.0)]]:
		for across: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			var edge: Vector3 = across * layer[0]
			_mesh.surface_set_color(layer[1])
			for i in points.size() - 1:
				var a := points[i]
				var b := points[i + 1]
				for corner: Vector3 in [a - edge, a + edge, b + edge, a - edge, b + edge, b - edge]:
					_mesh.surface_add_vertex(corner)
