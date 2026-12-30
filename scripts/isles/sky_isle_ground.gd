class_name SkyIsleGround
extends RefCounted
## Kształt podniebnej wyspy: brzeg, wysokość łąki i skała pod spodem. Wszystko względem środka.

const SECTORS := 96
const RINGS := 22
const ROOT_RINGS := 14
const WATER := 0.9  # wysokość stawu
const STREAM := 1.7  # połowa szerokości strumienia
const MAP := 160.0  # bok mapy wody w metrach
const MAP_PIXELS := 256

## Koniec strumienia na krawędzi, skąd spada wodospad.
var lip: Vector3
var way: Vector2

var _style: SkyIsleStyle
var _noise := FastNoiseLite.new()
var _pond: Vector2
var _edge := PackedVector2Array()  # krawędź w kolejnych kierunkach
var _spots := PackedVector3Array()  # wierzchołki łąki, pierścień po pierścieniu


func _init(style: SkyIsleStyle) -> void:
	_style = style
	_noise.seed = style.noise_seed
	_noise.frequency = 0.02
	_pond = Vector2(style.pond.x, style.pond.y)
	var angle := deg_to_rad(style.fall_angle)
	var end := Vector2.from_angle(angle) * edge(angle)
	way = (end - _pond).normalized()
	for i in SECTORS:
		_edge.append(Vector2.from_angle(i * TAU / SECTORS) * edge(i * TAU / SECTORS))
	for k in RINGS + 1:
		for i in SECTORS:
			var spot := _edge[i] * float(k) / RINGS
			_spots.append(Vector3(spot.x, _shape(spot.x, spot.y), spot.y))
	lip = Vector3(end.x, _shape(end.x, end.y), end.y)


## Odległość od środka do krawędzi w danym kierunku.
func edge(angle: float) -> float:
	var out := Vector2.from_angle(angle)
	var wave := _noise.get_noise_2d(out.x * 60.0 + 300.0, out.y * 60.0)
	var teeth := _noise.get_noise_2d(out.x * 260.0, out.y * 260.0 + 300.0)
	return _style.radius * (1.0 + wave * 0.24 + teeth * 0.07)


## Jak blisko krawędzi jest punkt: 0 to środek, 1 krawędź, więcej to już powietrze.
func reach(x: float, z: float) -> float:
	var spot := Vector2(x, z)
	if spot.is_zero_approx():
		return 0.0
	var i := _sector(spot)
	var one := _edge[i]
	var side := _edge[(i + 1) % SECTORS] - one
	return side.cross(spot) / side.cross(one)


func _sector(spot: Vector2) -> int:
	return int(fposmod(spot.angle(), TAU) / TAU * SECTORS) % SECTORS


## Wysokość dokładnie tego trójkąta, po którym chodzi gracz.
func height(x: float, z: float) -> float:
	var spot := Vector2(x, z)
	var i := _sector(spot)
	var next := (i + 1) % SECTORS
	var k := clampi(int(reach(x, z) * RINGS), 0, RINGS - 1)
	var near := _spots[k * SECTORS + i]
	var far := _spots[(k + 1) * SECTORS + next]
	var way_out := Vector2(far.x - near.x, far.z - near.z)
	var is_left := way_out.cross(spot - Vector2(near.x, near.z)) < 0.0
	var third := _spots[(k + 1) * SECTORS + i] if is_left or k == 0 else _spots[k * SECTORS + next]
	var up := (far - near).cross(third - near)
	return near.y - (up.x * (x - near.x) + up.z * (z - near.z)) / up.y


## Zaokrąglone wzgórza, staw i brzeg, z których powstają wierzchołki.
func _shape(x: float, z: float) -> float:
	var spot := Vector2(x, z)
	var top := 2.4 + _noise.get_noise_2d(x * 1.6, z * 1.6) * 1.5
	for hill in _style.hills:
		var away := spot.distance_to(Vector2(hill.x, hill.y))
		away += _noise.get_noise_2d(x * 3.0 + hill.x, z * 3.0) * 5.0
		var part := 1.0 - smoothstep(hill.w, hill.w + _style.slope, away)
		top = lerpf(top, hill.z + _noise.get_noise_2d(x * 4.0, z * 4.0) * 0.5, part)
	top -= 3.5 * smoothstep(0.88, 1.0, reach(x, z))
	var gap := water_gap(spot)
	return lerpf(
		top,
		minf(top, WATER - 2.0 * smoothstep(0.93, 1.0, reach(x, z))),
		1.0 - smoothstep(0.0, 4.5, gap)
	)


## Ile metrów jest do wody; ujemne znaczy, że punkt leży w stawie albo w strumieniu.
func water_gap(spot: Vector2) -> float:
	var lake := spot.distance_to(_pond) - _style.pond.z
	var along := maxf((spot - _pond).dot(way), 0.0)
	var bend := sin(along * 0.16) * 2.2 * smoothstep(0.0, 12.0, along)
	bend *= smoothstep(1.0, 0.8, reach(spot.x, spot.y))
	var stream := spot.distance_to(_pond + way * along + way.orthogonal() * bend) - STREAM
	return minf(lake, stream)


func normal(x: float, z: float) -> Vector3:
	var step := 1.2
	return (
		Vector3(
			height(x - step, z) - height(x + step, z),
			step * 2.0,
			height(x, z - step) - height(x, z + step)
		)
		. normalized()
	)


## Łąka z wierzchu.
func top_mesh() -> ArrayMesh:
	var ring := func(k: int, angle: float) -> Vector3:
		return _spots[k * SECTORS + roundi(angle / TAU * SECTORS)]
	return _wheel(ring, RINGS, false)


## Poszarpana skała, która zwęża się ku dołowi.
func root_mesh() -> ArrayMesh:
	var ring := func(k: int, angle: float) -> Vector3:
		var down := 1.0 - float(k) / ROOT_RINGS  # 0 przy krawędzi, 1 na czubku
		var rim := edge(angle)
		var out := Vector2.from_angle(angle)
		var top := _shape(out.x * rim, out.y * rim)
		var rough := _noise.get_noise_3d(out.x * 110.0, down * 170.0, out.y * 110.0)
		# Półki: skała na przemian cofa się i zwisa, a przy czubku wszystko schodzi się w jeden punkt.
		var ledge := 0.05 if k % 3 == 1 else -0.03
		var middle := sin(down * PI)
		var wide := rim * (pow(1.0 - down, 0.8) + (rough * 0.24 + ledge) * middle)
		var hang := _noise.get_noise_2d(out.x * 90.0, out.y * 90.0) * 0.3 * middle
		return Vector3(out.x * wide, lerpf(top, -_style.depth, down * (1.0 + hang)), out.y * wide)
	return _wheel(ring, ROOT_RINGS, true)


## Czerwony kanał to woda; czyta go shader terenu, taki sam jak na zwykłych wyspach.
func water_map() -> ImageTexture:
	var image := Image.create(MAP_PIXELS, MAP_PIXELS, false, Image.FORMAT_RGB8)
	for py in MAP_PIXELS:
		for px in MAP_PIXELS:
			var spot := (
				(Vector2(px, py) + Vector2.ONE * 0.5) / MAP_PIXELS * MAP - Vector2.ONE * MAP / 2
			)
			image.set_pixel(px, py, Color(clampf(0.5 - water_gap(spot) * 0.3, 0.0, 1.0), 0, 0))
	return ImageTexture.create_from_image(image)


## Siatka z pierścieni: pierwszy to jeden punkt w środku, ostatni leży na krawędzi.
func _wheel(ring: Callable, rings: int, is_under: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings + 1:
		for i in SECTORS:
			tool.add_vertex(ring.call(k, i * TAU / SECTORS))
	for k in rings:
		for i in SECTORS:
			var next := (i + 1) % SECTORS
			var a := k * SECTORS + i
			var b := k * SECTORS + next
			var c := (k + 1) * SECTORS + next
			var d := (k + 1) * SECTORS + i
			var order: Array[int] = [a, d, c]
			if k > 0:
				order.append_array([a, c, b])
			if is_under:
				order.reverse()
			for id in order:
				tool.add_index(id)
	tool.generate_normals()
	return tool.commit()
