class_name WallTorch
extends Node3D
## Pochodnia na ścianie z migoczącym światłem. Świeci tylko wtedy, gdy ktoś jest w pobliżu.

const MODEL: PackedScene = preload("res://assets/models/walltorch.glb")
const FLAME: Shader = preload("res://shaders/flame.gdshader")

var color := Color("ff9a48")

var _light := OmniLight3D.new()
var _phase: float = randf() * 100.0


func _ready() -> void:
	var view: Node3D = MODEL.instantiate()
	Prop.paint_model(view, Color.WHITE)
	add_child(view)
	var flame := make_flame(color, 1.0)
	add_child(flame)
	flame.position = Vector3(0, 0.82, -0.37)
	_light.light_color = color
	_light.omni_range = 7.5
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 32.0
	_light.distance_fade_length = 8.0
	add_child(_light)
	_light.position = Vector3(0, 0.9, -0.8)


## Płomień o danej wysokości; punkt zaczepienia jest w jego środku.
static func make_flame(tint: Color, height: float) -> MeshInstance3D:
	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 1.0) * height
	flame.mesh = quad
	var fire := ShaderMaterial.new()
	fire.shader = FLAME
	fire.set_shader_parameter("tint", tint)
	fire.set_shader_parameter("phase", randf() * 100.0)
	flame.material_override = fire
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flame


func _process(delta: float) -> void:
	_phase += delta
	_light.light_energy = 1.2 + 0.15 * sin(_phase * 9.0) + 0.1 * sin(_phase * 23.0)
