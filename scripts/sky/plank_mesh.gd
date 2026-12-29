class_name PlankMesh
extends RefCounted
## Zbija jedną siatkę z desek, belek i lin. Każda deska ma trochę inny odcień.

## Ile metrów zajmuje tekstura (w poprzek i wzdłuż). Lina owija się nią raz.
const SCALES: Dictionary[StringName, Vector2] = {&"timber": Vector2(1.6, 3.2)}
const TILE := Vector2(3, 3)

## Prostokąt (x i z), na którym leży malowany znak platformy.
var mark := Rect2(0, 0, 1, 1)

var _tools: Dictionary[StringName, SurfaceTool] = {}
var _rng := RandomNumberGenerator.new()


func _init(title: String) -> void:
	_rng.seed = hash(title)


## Belka od punktu do punktu; wide to szerokość w poziomie, thick grubość.
func beam(slot: StringName, from: Vector3, to: Vector3, wide: float, thick: float) -> void:
	var along := to - from
	var length := along.length()
	var forward := along / length
	var side := forward.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var up := side.cross(forward)
	box(slot, (from + to) / 2, Basis(side * wide, up * thick, -forward * length))


## Prostopadłościan; kolumny basis to jego trzy krawędzie.
func box(slot: StringName, middle: Vector3, edges: Basis) -> void:
	var tool := _tool(slot)
	var tile: Vector2 = SCALES.get(slot, TILE)
	var shade := _rng.randf_range(0.72, 1.0)
	var warm := _rng.randf_range(-0.05, 0.05)
	var shift := Vector2(_rng.randi_range(0, 6) / 7.0, _rng.randf())  # tekstura ma siedem desek
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var out := edges[axis] * way * 0.5
			# Dłuższy bok ściany idzie wzdłuż słojów tekstury.
			var one := edges[(axis + 1) % 3]
			var two := edges[(axis + 2) % 3]
			if one.length() < two.length():
				var swap := one
				one = two
				two = swap
			if one.cross(two).dot(out) > 0.0:
				two = -two
			var light := shade * (1.0 if out.y > 0.0 else 0.72)
			tool.set_color(Color(light * (1.0 + warm), light, light * (1.0 - warm)))
			tool.set_normal(out.normalized())
			var corners: Array[Vector2] = [
				Vector2(-1, -1),
				Vector2(1, -1),
				Vector2(1, 1),
				Vector2(-1, -1),
				Vector2(1, 1),
				Vector2(-1, 1)
			]
			for corner in corners:
				var spot := Vector2(corner.y * two.length(), corner.x * one.length())
				if slot == &"rope":
					tile = Vector2.ONE * two.length()
					tile.y *= 4.0
				tool.set_uv(spot / 2.0 / tile + shift)
				var point := middle + out + one * corner.x * 0.5 + two * corner.y * 0.5
				tool.set_uv2((Vector2(point.x, point.z) - mark.position) / mark.size)
				tool.add_vertex(point)


## Zwisająca lina.
func rope(from: Vector3, to: Vector3, sag: float, thick: float = 0.06, parts: int = 4) -> void:
	var last := from
	for i in range(1, parts + 1):
		var t := float(i) / parts
		var next := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		beam(&"rope", last, next, thick, thick)
		last = next


func build() -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for slot in _tools:
		_tools[slot].commit(mesh)
		var material := StandardMaterial3D.new()
		material.resource_name = slot
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	return view


func _tool(slot: StringName) -> SurfaceTool:
	if not _tools.has(slot):
		_tools[slot] = SurfaceTool.new()
		_tools[slot].begin(Mesh.PRIMITIVE_TRIANGLES)
	return _tools[slot]
