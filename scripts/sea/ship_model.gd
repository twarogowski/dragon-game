class_name ShipModel
extends Node3D
## Wygląd dużego statku: kołysanie, bandera, wiosła i piana. Z daleka jest jedną prostą bryłą.

const NEAR := 170.0
const FAR := 1300.0
const ROCK := 0.45  # duży statek kołysze się słabiej niż łódka
const TEXTURE_SHADE := 0.76  # średnia jasność tekstur, których z daleka nie ma

static var _far_meshes: Dictionary[StringName, ArrayMesh] = {}

var ship: Ship

var _flag: Node3D
var _oars: Array[Node3D] = []
var _oar_places: Array[Vector3] = []
var _wake: Wake
var _time: float = 0.0


static func create(owner_ship: Ship) -> ShipModel:
	var model := ShipModel.new()
	model.ship = owner_ship
	var kind := owner_ship.kind
	var view: Node3D = kind.model.instantiate()
	model.add_child(view)
	Prop.paint_model(view, kind.paint)
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = NEAR
		match String(part.name):
			"Flag":
				model._flag = part
			"OarsL", "OarsR":
				model._oars.append(part)
				model._oar_places.append(part.position)
			"Lid":
				BoatModel.hide_water(part)
			"Hull":
				var far := MeshInstance3D.new()
				far.mesh = _far_mesh(kind.id, part)
				far.visibility_range_begin = NEAR
				far.visibility_range_end = FAR
				far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				model.add_child(far)
	model._wake = Wake.create(kind.half_width * 0.8, kind.length * 0.42, 420)
	model.add_child(model._wake)
	return model


func _process(delta: float) -> void:
	_wake.emitting = ship.is_lively and ship.speed > 1.5
	if not ship.is_lively:
		return
	var sea := Sea.of(get_tree())
	_time += delta * clampf(ship.speed / 4.0, 0.0, 1.0)
	_ride_waves(sea, delta)
	BoatModel.fly_flag(_flag, sea)
	for i in _oars.size():
		var side := -1.0 if i == 0 else 1.0
		var phase := _time * 1.7
		# Rząd wioseł przesuwa się do tyłu w wodzie, a do przodu nad wodą.
		_oars[i].position = _oar_places[i] + Vector3(0, 0, -cos(phase) * 0.45)
		_oars[i].rotation.z = side * (0.08 + sin(phase) * 0.13)


func _ride_waves(sea: Sea, delta: float) -> void:
	var here := ship.global_transform
	var far := ship.kind.length * 0.4
	var wide := ship.kind.half_width
	var bow := sea.height(here * Vector3(0, 0, -far))
	var stern := sea.height(here * Vector3(0, 0, far))
	var port := sea.height(here * Vector3(-wide, 0, 0))
	var starboard := sea.height(here * Vector3(wide, 0, 0))
	var pitch := atan2(bow - stern, far * 2.0) * ROCK
	var roll := atan2(starboard - port, wide * 2.0) * ROCK + ship.steer * 0.03
	var ease_out := 1.0 - exp(-2.5 * delta)
	rotation.x = lerp_angle(rotation.x, pitch, ease_out)
	rotation.z = lerp_angle(rotation.z, roll, ease_out)


## Cały kadłub z żaglami w jednym materiale, z kolorami w wierzchołkach.
static func _far_mesh(id: StringName, part: MeshInstance3D) -> ArrayMesh:
	if _far_meshes.has(id):
		return _far_meshes[id]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var corners := PackedInt32Array()
	for i in part.mesh.get_surface_count():
		var material: StandardMaterial3D = part.get_active_material(i)
		var paint := material.albedo_color * (TEXTURE_SHADE if material.albedo_texture else 1.0)
		var surface := part.mesh.surface_get_arrays(i)
		var first := points.size()
		points.append_array(surface[Mesh.ARRAY_VERTEX])
		normals.append_array(surface[Mesh.ARRAY_NORMAL])
		for corner: int in surface[Mesh.ARRAY_INDEX]:
			corners.append(first + corner)
		var shades: Variant = surface[Mesh.ARRAY_COLOR]
		for k in points.size() - first:
			var shade: Color = shades[k] if shades else Color.WHITE
			colors.append(paint * shade.linear_to_srgb())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = corners
	var draft := ImporterMesh.new()
	draft.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	draft.generate_lods(60.0, 25.0, [])
	var mesh := draft.get_mesh()
	var material := StandardMaterial3D.new()
	material.roughness = 0.85
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	mesh.surface_set_material(0, material)
	_far_meshes[id] = mesh
	return mesh
