class_name FarBody
extends RefCounted
## Postać widziana z daleka: ten sam kształt i szkielet, ale jeden materiał zamiast jedenastu.
## Kolory siedzą w wierzchołkach, więc cała osoba rysuje się za jednym razem i bez cienia.

const NEAR := 32.0  # do tylu metrów widać pełny model
const FAR := 150.0
const TEXTURE_SHADE := 0.76  # średnia jasność tekstur ubrań, których tu nie ma

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _paint: StandardMaterial3D


## Wywołaj po nałożeniu stroju, bo kolory pochodzą z materiałów postaci.
static func add_to(model: Node3D, near: float = NEAR) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var far := MeshInstance3D.new()
		far.name = "Far"
		far.mesh = _mesh_of(part)
		far.skin = part.skin
		far.transform = part.transform
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = near
		far.visibility_range_begin = near
		far.visibility_range_end = FAR
		part.get_parent().add_child(far)
		far.skeleton = part.skeleton


static func _mesh_of(part: MeshInstance3D) -> ArrayMesh:
	var colors: Array[Color] = []
	var key := str(part.mesh.get_rid().get_id())
	for i in part.mesh.get_surface_count():
		var material: StandardMaterial3D = part.get_active_material(i)
		var color := material.albedo_color
		if material.albedo_texture:
			color *= TEXTURE_SHADE
		colors.append(color)
		key += color.to_html()
	if not _meshes.has(key):
		_meshes[key] = _merge(part.mesh, colors)
	return _meshes[key]


static func _merge(mesh: Mesh, paint: Array[Color]) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var corners := PackedInt32Array()
	for i in mesh.get_surface_count():
		var surface := mesh.surface_get_arrays(i)
		var first := points.size()
		points.append_array(surface[Mesh.ARRAY_VERTEX])
		normals.append_array(surface[Mesh.ARRAY_NORMAL])
		bones.append_array(surface[Mesh.ARRAY_BONES])
		weights.append_array(surface[Mesh.ARRAY_WEIGHTS])
		for corner: int in surface[Mesh.ARRAY_INDEX]:
			corners.append(first + corner)
		var shades: Variant = surface[Mesh.ARRAY_COLOR]
		for k in points.size() - first:
			var shade: Color = shades[k] if shades else Color.WHITE
			colors.append(paint[i] * shade.linear_to_srgb())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = corners
	var draft := ImporterMesh.new()
	draft.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	draft.generate_lods(60.0, 25.0, [])  # im dalej, tym mniej trójkątów
	var merged := draft.get_mesh()
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.roughness = 0.75
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
	merged.surface_set_material(0, _paint)
	return merged
