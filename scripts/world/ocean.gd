class_name Ocean
extends MeshInstance3D
## Otwarte morze między wyspami: płaskie kwadraty wszędzie tam, gdzie nie ma wyspy.

const CELL := 320.0
const REACH := 10  # kwadratów w każdą stronę

@export var sea: SeaSettings


func _ready() -> void:
	var islands: Array[Node] = get_tree().get_nodes_in_group("island")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(-REACH, REACH):
		for ix in range(-REACH, REACH):
			var from := Vector3(ix, 0, iz) * CELL
			var middle := from + Vector3(CELL, 0, CELL) / 2
			if islands.any(func(isle: Island) -> bool: return isle.contains(middle)):
				continue
			for corner: Vector3 in [
				Vector3.ZERO,
				Vector3.RIGHT,
				Vector3.BACK,
				Vector3.RIGHT,
				Vector3(1, 0, 1),
				Vector3.BACK
			]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(from + corner * CELL)
	mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sea.gdshader")
	material.set_shader_parameter("ripples", load("res://assets/textures/ocean_normal.webp"))
	material.set_shader_parameter("foam_texture", load("res://assets/textures/foam_albedo.webp"))
	material.set_shader_parameter("island_size", 1.0)  # poza mapą wyspy jest głębia
	material.set_shader_parameter("deep_color", sea.deep_color)
	material.set_shader_parameter("shallow_color", sea.shallow_color)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
