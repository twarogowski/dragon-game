class_name WorldMap
extends RefCounted
## Rysuje mapę całego świata z góry, raz na początku gry, z prawdziwego terenu wysp.

const PIXEL := 5.0  # metrów na piksel
const SIZE := 3400.0  # bok mapy w metrach; środek to środek świata
const STEP := int(PIXEL / Island.CELL_SIZE)
const SEA := Color("2f7fa8")
const SHALLOWS := Color("58b9c9")
const SAND := Color("e6d29c")
const GRASS := Color("7fa84a")
const ROCK := Color("9a958c")
const SNOW := Color("f4f8fc")
const LAVA := Color("ff6a1f")


static func paint(islands: Array[Node]) -> Image:
	var side := int(SIZE / PIXEL)
	var image := Image.create(side, side, false, Image.FORMAT_RGB8)
	image.fill(SEA)
	for island: Island in islands:
		var corner := island.global_position - Vector3(1, 0, 1) * Island.SIZE / 2
		var from := Vector2i(to_pixel(corner))
		for iz in Island.CELLS / STEP:
			for ix in Island.CELLS / STEP:
				var spot := from + Vector2i(ix, iz)
				if spot.x >= 0 and spot.y >= 0 and spot.x < side and spot.y < side:
					image.set_pixelv(spot, _ground(island, ix * STEP, iz * STEP))
		_paint_path(image, island, island.river, island.climate.river_color)
		_paint_path(image, island, island.lava, LAVA)
	return image


static func to_pixel(point: Vector3) -> Vector2:
	return (Vector2(point.x, point.z) + Vector2.ONE * SIZE / 2) / PIXEL


static func _ground(island: Island, ix: int, iz: int) -> Color:
	var height := island.grid_height(ix, iz)
	var climate := island.climate
	if height < 0.0:
		return SHALLOWS.lerp(SEA, clampf(height / -6.0, 0.0, 1.0))
	var slope := height - island.grid_height(ix + STEP, iz + STEP)  # plus: stok od słońca
	var color := GRASS * climate.grass_tint
	if height < climate.beach_height:
		color = SAND * climate.sand_tint
	elif height > climate.snow_height:
		color = SNOW
	elif absf(slope) > 3.4:
		color = ROCK * climate.rock_tint
	color *= clampf(1.0 - slope * 0.07, 0.65, 1.25)
	color.a = 1.0
	return color.clamp()


static func _paint_path(
	image: Image, island: Island, path: PackedVector2Array, color: Color
) -> void:
	for spot in path:
		var pixel := Vector2i(to_pixel(island.global_position + Vector3(spot.x, 0, spot.y)))
		if island.local_height(spot.x, spot.y) > -0.5:
			image.fill_rect(Rect2i(pixel, Vector2i(2, 2)), color)
