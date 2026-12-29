class_name Ocean
extends MeshInstance3D
## Otwarte morze między wyspami: kwadraty wszędzie tam, gdzie nie ma wyspy.
## Tam, dokąd dopływa się łódką, kwadrat z bliska ma gęstą siatkę i faluje.

const CELL := 320.0
const REACH := 10  # kwadratów w każdą stronę
const SAILED := 6  # tyle kwadratów od środka świata można pływać
const WAVE_CELL := 5.0
const DETAIL := 400.0  # bliżej środka kwadratu niż tyle widać fale

@export var sea: SeaSettings


func _ready() -> void:
	var islands: Array[Node] = get_tree().get_nodes_in_group("island")
	var material := _create_material()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(-REACH, REACH):
		for ix in range(-REACH, REACH):
			var from := Vector3(ix, 0, iz) * CELL
			var middle := from + Vector3(CELL, 0, CELL) / 2
			if islands.any(func(isle: Island) -> bool: return isle.contains(middle)):
				continue
			if maxi(absi(2 * ix + 1), absi(2 * iz + 1)) < 2 * SAILED:
				_add_tile(middle, int(CELL / WAVE_CELL), material).visibility_range_end = DETAIL
				_add_tile(middle, 1, material).visibility_range_begin = DETAIL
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
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_tile(middle: Vector3, cells: int, material: Material) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * CELL
	plane.subdivide_width = cells - 1
	plane.subdivide_depth = cells - 1
	plane.center_offset = middle
	plane.material = material
	var tile := MeshInstance3D.new()
	tile.mesh = plane
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.extra_cull_margin = 3.0
	add_child(tile)
	return tile


func _create_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sea.gdshader")
	material.set_shader_parameter("ripples", load("res://assets/textures/ocean_normal.webp"))
	material.set_shader_parameter("foam_texture", load("res://assets/textures/foam_albedo.webp"))
	material.set_shader_parameter("island_size", 1.0)  # poza mapą wyspy jest głębia
	material.set_shader_parameter("deep_color", sea.deep_color)
	material.set_shader_parameter("shallow_color", sea.shallow_color)
	return material
