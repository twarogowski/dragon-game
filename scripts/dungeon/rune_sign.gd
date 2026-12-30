class_name RuneSign
extends RefCounted
## Cztery znaki na płytach: każdy ma inny kształt i kolor, więc da się je odróżnić i bez kolorów.

const COLORS: Array[Color] = [Color("ff5f4a"), Color("ffd23f"), Color("5fd38a"), Color("5aa9ff")]
const CORNERS: Array[int] = [3, 4, 5, 20]
const DIM := 0.45


## Rząd znaków obok siebie, od lewej; bright: ile pierwszych już świeci.
static func row(signs: Array[int], size: float, bright: int = 99) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in signs.size():
		var middle := Vector3((i - (signs.size() - 1) / 2.0) * size * 1.25, 0, 0)
		var light := 1.0 if i < bright else DIM
		_add(tool, signs[i], middle, size / 2, light)
	return tool.commit()


## Rząd białych kropek, które mówią, który to znak po kolei.
static func dots(count: int, size: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color("f4f0ff"))
	for i in count:
		var middle := Vector3((i - (count - 1) / 2.0) * size * 1.5, 0, 0)
		for k in 10:
			tool.add_vertex(middle)
			for step: int in [k, k + 1]:
				var angle := TAU * step / 10
				tool.add_vertex(middle + Vector3(sin(angle), cos(angle), 0) * size / 2)
	return tool.commit()


## Gwiazda dla trzeciego znaku, a dla reszty wielokąt foremny.
static func _add(
	tool: SurfaceTool, sign_id: int, middle: Vector3, radius: float, light: float
) -> void:
	var corners := CORNERS[sign_id]
	var is_star := corners == 5
	var points := corners * 2 if is_star else corners
	var turn := PI / 4 if corners == 4 else 0.0
	tool.set_color(COLORS[sign_id] * Color(light, light, light))
	for i in points:
		tool.add_vertex(middle)
		for k: int in [i, i + 1]:
			var angle := turn + TAU * k / points
			var far := radius * (0.45 if is_star and k % 2 == 1 else 1.0)
			tool.add_vertex(middle + Vector3(sin(angle), cos(angle), 0) * far)


static func paint() -> StandardMaterial3D:
	var material := SpellWave.glow(Color.WHITE, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	material.vertex_color_use_as_albedo = true
	return material
