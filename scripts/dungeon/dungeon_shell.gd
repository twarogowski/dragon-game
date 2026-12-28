class_name DungeonShell
extends RefCounted
## Buduje mury komnaty: posadzkę, ściany z przejściami, sklepienie i połowy korytarzy.

enum { WALL, FLOOR }

const HEIGHT := 5.4
const VAULT := 1.3  # o tyle sklepienie jest wyższe na środku
const DOOR_WIDTH := 4.4
const DOOR_HEIGHT := 3.8
const STEP := 1.1  # wielkość oczka siatki
const BUMP := 0.3
const TILE := 3.0  # metrów na jedno powtórzenie tekstury
const LAYER := 8  # warstwa murów, w które nie może wejść kamera

var _tools: Array[SurfaceTool] = []
var _noise := FastNoiseLite.new()
var _origin: Vector3


## doors: kierunki (jak w DungeonPlan.SIDES), w których jest przejście; reach: długość korytarza.
static func build(
	origin: Vector3, size: Vector2, doors: Array[Vector2i], reach: Vector2, look: DungeonKind
) -> StaticBody3D:
	var shell := DungeonShell.new()
	shell._origin = origin
	shell._noise.frequency = 0.35
	for i in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		shell._tools.append(tool)
	shell._room(size, doors)
	for door in doors:
		shell._corridor(size, door, reach.x if door.x != 0 else reach.y)
	return shell._finish(look)


## Bez mapy normalnych: ze światłami pochodni zostawiała na Intelu czarne dziury w murach.
static func material(texture: String, tint: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://assets/textures/%s_albedo.webp" % texture)
	paint.albedo_color = tint
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.85
	return paint


func _room(size: Vector2, doors: Array[Vector2i]) -> void:
	var half := size / 2
	_panel(FLOOR, Vector3(-half.x, 0, -half.y), Vector3(size.x, 0, 0), Vector3(0, 0, size.y), 0.0)
	_panel(
		WALL,
		Vector3(-half.x, HEIGHT, -half.y),
		Vector3(0, 0, size.y),
		Vector3(size.x, 0, 0),
		BUMP,
		VAULT
	)
	for side: Vector2i in DungeonPlan.SIDES:
		var out := Vector3(side.x, 0, side.y)
		var along := Vector3.UP.cross(out)
		var wide := size.y if side.x != 0 else size.x
		var middle := out * (half.x if side.x != 0 else half.y)
		if side not in doors:
			_wall(middle - along * wide / 2, along * wide, HEIGHT)
			continue
		var beside := (wide - DOOR_WIDTH) / 2
		_wall(middle - along * wide / 2, along * beside, HEIGHT)
		_wall(middle + along * DOOR_WIDTH / 2, along * beside, HEIGHT)
		_wall(
			middle - along * DOOR_WIDTH / 2 + Vector3.UP * DOOR_HEIGHT,
			along * DOOR_WIDTH,
			HEIGHT - DOOR_HEIGHT
		)


func _corridor(size: Vector2, side: Vector2i, length: float) -> void:
	var out := Vector3(side.x, 0, side.y)
	var along := Vector3.UP.cross(out)
	var from := out * (size.x if side.x != 0 else size.y) / 2
	var left := from - along * DOOR_WIDTH / 2
	var right := from + along * DOOR_WIDTH / 2
	_panel(FLOOR, left, along * DOOR_WIDTH, out * length, 0.0)
	_panel(WALL, left + Vector3.UP * DOOR_HEIGHT, out * length, along * DOOR_WIDTH, BUMP)
	_wall(left, out * length, DOOR_HEIGHT)
	_wall(right + out * length, -out * length, DOOR_HEIGHT)


func _wall(from: Vector3, along: Vector3, height: float) -> void:
	_panel(WALL, from, along, Vector3.UP * height, BUMP)


## Prostokąt rozpięty na u i v, zwrócony w stronę v × u. Brzegi zostają proste, żeby nie było szpar.
func _panel(
	surface: int, corner: Vector3, u: Vector3, v: Vector3, bump: float, vault := 0.0
) -> void:
	var tool := _tools[surface]
	var columns := maxi(roundi(u.length() / STEP), 1)
	var rows := maxi(roundi(v.length() / STEP), 1)
	var normal := v.cross(u).normalized()
	var points: Array[Vector3] = []
	var colors: Array[Color] = []
	var is_upright := absf(normal.y) < 0.5
	for j in rows + 1:
		for i in columns + 1:
			var s := float(i) / columns
			var t := float(j) / rows
			var spot := corner + u * s + v * t
			var edge := minf(minf(s, 1.0 - s) * u.length(), minf(t, 1.0 - t) * v.length())
			var rough := _noise.get_noise_3dv(spot + _origin)
			spot += normal * rough * bump * clampf(edge / 1.2, 0.0, 1.0)
			spot.y += vault * 16.0 * s * (1.0 - s) * t * (1.0 - t)
			points.append(spot)
			# Kąty i dół ścian są ciemniejsze, jakby od wieków zbierał się tam kurz.
			var light := 0.55 + 0.45 * smoothstep(0.0, 1.8, edge)
			if is_upright:
				light = (
					0.5 + 0.5 * smoothstep(0.0, 1.6, spot.y) - 0.3 * smoothstep(3.4, 5.4, spot.y)
				)
			light *= 0.92 + rough * 0.3
			colors.append(Color(light, light, light))
	for j in rows:
		for i in columns:
			var a := j * (columns + 1) + i
			for index: int in [a, a + 1, a + columns + 1, a + 1, a + columns + 2, a + columns + 1]:
				var column := index % (columns + 1)
				var row := index / (columns + 1)
				tool.set_color(colors[index])
				tool.set_uv(Vector2(u.length() * column / columns, -v.length() * row / rows) / TILE)
				tool.add_vertex(points[index])


func _finish(look: DungeonKind) -> StaticBody3D:
	var mesh: ArrayMesh = null
	for tool in _tools:
		tool.generate_normals()
		tool.index()
		mesh = tool.commit(mesh)
	mesh.surface_set_material(WALL, material("masonry", look.wall_color))
	mesh.surface_set_material(FLOOR, material("flagstone", look.floor_color))
	var body := StaticBody3D.new()
	body.collision_layer = 1 | LAYER
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(view)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	return body
