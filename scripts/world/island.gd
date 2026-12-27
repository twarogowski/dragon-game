@tool
class_name Island
extends Node3D
## Buduje wyspę z IslandShape i ClimateZone: teren, kolizję, rośliny i morze.
## Obiekty z grupy "on_ground" stawia na terenie; ich y to wysokość nad ziemią.

const CELLS := 256
const CELL_SIZE := 2.5
const SIZE := CELLS * CELL_SIZE
const CHUNKS := 8
const TREE_LAYER := 2  # z drzewami zderzają się tylko jeźdźcy
const PLANT_DISTANCE := 260.0

@export var shape: IslandShape
@export var climate: ClimateZone
## Kliknij w edytorze, żeby przebudować wyspę po zmianie ustawień.
@export_tool_button("Przebuduj wyspę") var rebuild_button: Callable = rebuild

var _heights := PackedFloat32Array()
var _parts: Node3D


func _ready() -> void:
	rebuild()
	if not Engine.is_editor_hint():
		for node: Node3D in get_tree().get_nodes_in_group("on_ground"):
			node.global_position.y += height_at(node.global_position)


## Wysokość terenu pod punktem, taka sama jak w siatce i kolizji.
func height_at(point: Vector3) -> float:
	var x := clampf((point.x + SIZE / 2) / CELL_SIZE, 0.0, CELLS - 0.001)
	var z := clampf((point.z + SIZE / 2) / CELL_SIZE, 0.0, CELLS - 0.001)
	var ix := int(x)
	var iz := int(z)
	var top := lerpf(_height(ix, iz), _height(ix + 1, iz), x - ix)
	var bottom := lerpf(_height(ix, iz + 1), _height(ix + 1, iz + 1), x - ix)
	return lerpf(top, bottom, z - iz)


func rebuild() -> void:
	if shape == null or climate == null:
		return
	if _parts:
		_parts.free()
	_parts = Node3D.new()
	add_child(_parts)
	shape.prepare()
	_heights.resize((CELLS + 1) * (CELLS + 1))
	for iz in CELLS + 1:
		for ix in CELLS + 1:
			var x := ix * CELL_SIZE - SIZE / 2
			var z := iz * CELL_SIZE - SIZE / 2
			_heights[iz * (CELLS + 1) + ix] = shape.height(x, z)
	_build_terrain()
	_build_collision()
	_build_sea()
	_scatter_plants()


func _height(ix: int, iz: int) -> float:
	return _heights[iz * (CELLS + 1) + ix]


func _normal(ix: int, iz: int) -> Vector3:
	var left := _height(maxi(ix - 1, 0), iz)
	var right := _height(mini(ix + 1, CELLS), iz)
	var back := _height(ix, maxi(iz - 1, 0))
	var front := _height(ix, mini(iz + 1, CELLS))
	return Vector3(left - right, 2.0 * CELL_SIZE, back - front).normalized()


func _build_terrain() -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/terrain.gdshader")
	for slot: String in ["grass", "sand", "rock"]:
		material.set_shader_parameter(slot, load("res://assets/textures/%s_albedo.webp" % slot))
		material.set_shader_parameter(slot + "_tint", climate.get(slot + "_tint"))
	material.set_shader_parameter("beach_height", climate.beach_height)
	material.set_shader_parameter("snow_height", climate.snow_height)
	# Osobne kawałki, żeby karta graficzna pomijała te poza kadrem.
	var step := CELLS / CHUNKS
	for cz in CHUNKS:
		for cx in CHUNKS:
			var chunk := MeshInstance3D.new()
			chunk.mesh = _terrain_chunk(cx * step, cz * step, step)
			chunk.material_override = material
			_parts.add_child(chunk)


func _terrain_chunk(from_x: int, from_z: int, step: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for iz in range(from_z, from_z + step + 1):
		for ix in range(from_x, from_x + step + 1):
			vertices.append(
				Vector3(ix * CELL_SIZE - SIZE / 2, _height(ix, iz), iz * CELL_SIZE - SIZE / 2)
			)
			normals.append(_normal(ix, iz))
	var row := step + 1
	for z in step:
		for x in step:
			var i := z * row + x
			indices.append_array([i, i + 1, i + row, i + 1, i + row + 1, i + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_collision() -> void:
	# Mapa wysokości ma oczka 1 m, więc skalujemy ją w całości do CELL_SIZE.
	var scaled := PackedFloat32Array(_heights)
	for i in scaled.size():
		scaled[i] /= CELL_SIZE
	var map := HeightMapShape3D.new()
	map.map_width = CELLS + 1
	map.map_depth = CELLS + 1
	map.map_data = scaled
	_add_body(map, 1).scale = Vector3.ONE * CELL_SIZE
	# Dno morza tuż pod powierzchnią: można brodzić, ale nie utonąć.
	var floor_shape := WorldBoundaryShape3D.new()
	floor_shape.plane = Plane(Vector3.UP, -0.7)
	_add_body(floor_shape, 1)


func _add_body(collision: Shape3D, layer: int) -> CollisionShape3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var node := CollisionShape3D.new()
	node.shape = collision
	body.add_child(node)
	_parts.add_child(body)
	return node


func _build_sea() -> void:
	var image := Image.create(CELLS + 1, CELLS + 1, false, Image.FORMAT_RF)
	for iz in CELLS + 1:
		for ix in CELLS + 1:
			image.set_pixel(ix, iz, Color(_height(ix, iz), 0, 0))
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sea.gdshader")
	material.set_shader_parameter("ripples", load("res://assets/textures/water_albedo.webp"))
	material.set_shader_parameter("seabed", ImageTexture.create_from_image(image))
	material.set_shader_parameter("island_size", SIZE)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3000.0
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	plane.material = material
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = plane
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parts.add_child(sea)


func _scatter_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = shape.noise_seed
	var trunks := StaticBody3D.new()
	trunks.collision_layer = TREE_LAYER
	trunks.collision_mask = 0
	_parts.add_child(trunks)

	var broad: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.tree_count, 0.80, climate.tree_limit):
		var big := rng.randf_range(0.95, 1.7)
		var where := _plant_transform(rng, spot, big)
		var is_pine := spot.y > climate.pine_height + rng.randf_range(-8.0, 8.0)
		(pines if is_pine else broad).append(where)
		var trunk := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.35 * big
		cylinder.height = 5.0
		trunk.shape = cylinder
		trunk.position = spot + Vector3.UP * 2.0
		trunks.add_child(trunk)
	_plant("tree", broad, climate.leaf_tint)
	_plant("pine", pines, climate.pine_tint)

	var bushes: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.bush_count, 0.80, climate.tree_limit):
		bushes.append(_plant_transform(rng, spot, rng.randf_range(0.6, 1.5)))
	_plant("bush", bushes, climate.leaf_tint)

	var boulders: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.boulder_count, 0.55, 200.0):
		boulders.append(_plant_transform(rng, spot, rng.randf_range(0.5, 2.6)))
	_plant("boulder", boulders, climate.rock_tint)


## Losuje miejsca na lądzie: nie na plaży, nie na stromiźnie i nie na łące startowej.
func _find_spots(
	rng: RandomNumberGenerator, count: int, flatness: float, limit: float
) -> Array[Vector3]:
	var forest := FastNoiseLite.new()
	forest.seed = shape.noise_seed + 5
	forest.frequency = 0.012
	var spots: Array[Vector3] = []
	for attempt in count * 14:
		if spots.size() >= count:
			break
		var ix := rng.randi_range(2, CELLS - 2)
		var iz := rng.randi_range(2, CELLS - 2)
		var x := (ix + rng.randf()) * CELL_SIZE - SIZE / 2
		var z := (iz + rng.randf()) * CELL_SIZE - SIZE / 2
		var y := height_at(Vector3(x, 0, z))
		var meadow := Vector2(x - shape.meadow.x, z - shape.meadow.y).length()
		if y < climate.beach_height + 0.6 or y > limit or _normal(ix, iz).y < flatness:
			continue
		if (
			meadow < shape.meadow.w * 0.72
			or forest.get_noise_2d(x, z) < rng.randf_range(-0.45, 0.25)
		):
			continue
		spots.append(Vector3(x, y, z))
	return spots


func _plant_transform(rng: RandomNumberGenerator, spot: Vector3, big: float) -> Transform3D:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var tall := Vector3(big, big * rng.randf_range(0.85, 1.2), big)
	return Transform3D(turn.scaled(tall), spot)


## Rysuje wiele kopii jednej rośliny naraz, w kawałkach mapy.
func _plant(model: String, places: Array[Transform3D], tint: Color) -> void:
	var scene: Node = load("res://assets/models/%s.glb" % model).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = source.mesh.duplicate()
	scene.free()
	for i in mesh.get_surface_count():
		var slot := mesh.surface_get_material(i).resource_name
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % slot)
		material.albedo_color = tint if slot != "bark" else Color.WHITE
		material.roughness = 0.9
		mesh.surface_set_material(i, material)
	var groups: Dictionary[Vector2i, Array] = {}
	var cell := SIZE / 5.0
	for place in places:
		var key := Vector2i((Vector2(place.origin.x, place.origin.z) / cell).floor())
		groups.get_or_add(key, []).append(place)
	for key in groups:
		var middle := Vector3((key.x + 0.5) * cell, 0, (key.y + 0.5) * cell)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = groups[key].size()
		for i in multi.instance_count:
			var place: Transform3D = groups[key][i]
			multi.set_instance_transform(i, place.translated(-middle))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.position = middle
		node.visibility_range_end = PLANT_DISTANCE + (120.0 if model in ["tree", "pine"] else 0.0)
		_parts.add_child(node)
