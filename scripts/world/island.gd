@tool
class_name Island
extends Node3D
## Buduje wyspę z IslandShape i ClimateZone: teren, kolizję, rośliny i morze.
## Obiekty z grupy "on_ground" stawia na terenie; ich y to wysokość nad ziemią.

const CELLS := 256
const CELL_SIZE := 2.5
const SIZE := CELLS * CELL_SIZE
const CHUNKS := 8
const LEAVES: Shader = preload("res://shaders/leaves.gdshader")
const FOAM: Texture2D = preload("res://assets/textures/foam_albedo.webp")
const MAP_SIZE := 512  # piksele mapy rzek i czarnego piasku
const TREE_LAYER := 2  # z drzewami zderzają się tylko jeźdźcy
const WATER_LAYER := 16  # po wodzie brodzą smoki; jeźdźcy pływają, a łódki unoszą się same
const SEA_TILES := 8
const SEA_CELL := 2.5
const SEA_DETAIL := 230.0
const PLANT_DISTANCE := 260.0
const MAX_LEAN := 0.09  # radiany
const SHADE_MAKEUP := 1.3  # wyrównuje przyciemnienie z wierzchołków
const TREE_ROOM := 3.2
const RIVER_BANK := 11.0
const CLEARING := 1.25  # polana wokół bramy lochu, razy jej metadata/room
## Materiały o stałym kolorze, takim samym w każdej strefie.
const PLAIN_COLORS: Dictionary[String, Color] = {
	"frost": Color("f3f3ee"), "dark": Color("33281f"), "stem": Color("86a04a")
}
## Tekstury materiałów; gatunki z SPECIES mają własne.
const SLOT_TEXTURES: Dictionary[String, String] = {
	"leaves": "leaves", "bark": "bark", "rock": "rock", "snow": "snow", "frost": "snow"
}
const SPECIES: Dictionary[String, Dictionary] = {
	"pine": {"leaves": "needles", "bark": "bark_pine"},
	"snowpine": {"leaves": "needles", "bark": "bark_pine"},
	"juniper": {"leaves": "needles", "bark": "bark_pine"},
	"birch": {"frost": "bark_birch"},
	"palm": {"leaves": "blade", "bark": "bark_palm"},
	"fern": {"leaves": "blade", "bark": "bark_palm"},
	"banana": {"leaves": "blade", "bark": "bark_palm"},
	"bamboo": {"leaves": "blade"},
	"bigleaf": {"leaves": "blade"},
	"agave": {"leaves": "blade"},
	"tuft": {"leaves": "blade"},
	"reeds": {"leaves": "blade"},
	"basalt": {"rock": "basalt"},
	"waterlily": {"leaves": "blade"},
	"pumpkin": {"leaves": "blade"},
}
## Na grubych pniach wzór kory trzeba zagęścić.
const THICK_TRUNKS: Array[String] = ["oak", "banyan", "willow", "kapok"]
## Wiersz atlasu gałązek: 0 owalne, 1 drobne, 2 klapowane, 3 wąskie.
const SPRIG_KINDS: Dictionary[String, int] = {
	"birch": 1,
	"appletree": 1,
	"blossom": 1,
	"berrybush": 1,
	"oak": 2,
	"mangrove": 1,
	"willow": 3,
	"lavender": 3
}
## Liście z jednej warstwy trzeba rysować z obu stron.
const THIN_LEAVES: Array[String] = [
	"palm",
	"fern",
	"tuft",
	"willow",
	"reeds",
	"banana",
	"bamboo",
	"bigleaf",
	"mangrove",
	"waterlily",
	"pumpkin"
]

static var _known: Dictionary[String, Dictionary] = {}

## Nazwa, którą gracz widzi po dotarciu na wyspę.
@export var title: String = "Wyspa"
@export var shape: IslandShape
@export var climate: ClimateZone
@export var sea: SeaSettings
## Kliknij w edytorze, żeby przebudować wyspę po zmianie ustawień.
@export_tool_button("Przebuduj wyspę") var rebuild_button: Callable = rebuild_from_scratch

## Czy gracze już tu byli.
var discovered: bool = false
## Biegi rzeki i lawy, od źródła do morza.
var river: PackedVector2Array = []
var lava: PackedVector2Array = []
## Gdzie co rośnie: nazwa modelu i miejsca względem środka wyspy.
var plants: Dictionary[String, PackedVector3Array] = {}
## Kry na morzu: x i z to miejsce na mapie wyspy, y to promień.
var icebergs: PackedVector3Array = []

var _clearings: Array[Vector3] = []  # x i y to miejsce, z to promień
var _measured: IslandShape
var _flow: Image
var _heights := PackedFloat32Array()
var _parts: Node3D


func _ready() -> void:
	rebuild()
	if not Engine.is_editor_hint():
		for node: Node3D in get_tree().get_nodes_in_group("on_ground"):
			if contains(node.global_position):
				node.global_position.y += height_at(node.global_position)


## Wysokość terenu pod punktem, taka sama jak w siatce i kolizji.
func height_at(point: Vector3) -> float:
	var local := point - global_position if is_inside_tree() else point - position
	return local_height(local.x, local.z)


## Czy punkt leży na kwadracie mapy tej wyspy.
func contains(point: Vector3) -> bool:
	return contains_local(point - global_position)


func contains_local(local: Vector3) -> bool:
	return absf(local.x) <= SIZE / 2 and absf(local.z) <= SIZE / 2


## Jak daleko jest z miejsca na mapie do rzeki albo lawy.
func distance_to_flow(spot: Vector2) -> float:
	var gap := INF
	for path: PackedVector2Array in [river, lava]:
		for point in path:
			gap = minf(gap, point.distance_to(spot))
	return gap


func local_height(at_x: float, at_z: float) -> float:
	var x := clampf((at_x + SIZE / 2) / CELL_SIZE, 0.0, CELLS - 0.001)
	var z := clampf((at_z + SIZE / 2) / CELL_SIZE, 0.0, CELLS - 0.001)
	var ix := int(x)
	var iz := int(z)
	var top := lerpf(_height(ix, iz), _height(ix + 1, iz), x - ix)
	var bottom := lerpf(_height(ix, iz + 1), _height(ix + 1, iz + 1), x - ix)
	return lerpf(top, bottom, z - iz)


func rebuild() -> void:
	if shape == null or climate == null or sea == null:
		return
	if _parts:
		_parts.free()
	_parts = Node3D.new()
	add_child(_parts)
	measure()
	_flow = _paint_features()
	_build_terrain()
	_build_collision()
	_build_sea()
	_find_clearings()
	_scatter_plants()


func rebuild_from_scratch() -> void:
	_known.clear()
	_measured = null
	rebuild()


## Liczy teren, rzekę i lawę. Można wywołać przed zbudowaniem wyspy.
func measure() -> void:
	if _measured == shape:
		return
	_measured = shape
	shape.prepare()
	var key := shape.id if shape.id else shape.resource_path
	if key != "" and _known.has(key):
		_heights = _known[key].heights
		river = _known[key].river
		lava = _known[key].lava
		return
	_heights = PackedFloat32Array()
	_heights.resize((CELLS + 1) * (CELLS + 1))
	for iz in CELLS + 1:
		for ix in CELLS + 1:
			var x := ix * CELL_SIZE - SIZE / 2
			var z := iz * CELL_SIZE - SIZE / 2
			_heights[iz * (CELLS + 1) + ix] = shape.height(x, z)
	river = _trace_down(shape.river_start)
	lava = _trace_down(shape.lava_start)
	_carve(river)
	_carve(lava)
	if key != "":
		_known[key] = {heights = _heights, river = river, lava = lava}


## Żłobi koryto, które nigdzie nie biegnie pod górę.
func _carve(path: PackedVector2Array) -> void:
	var level := INF
	for spot in path:
		level = minf(level - 0.01, local_height(spot.x, spot.y) - 0.35)
		level = maxf(level, -1.0)
		var middle := (spot + Vector2.ONE * SIZE / 2) / CELL_SIZE
		for iz in range(int(middle.y) - 4, int(middle.y) + 6):
			for ix in range(int(middle.x) - 4, int(middle.x) + 6):
				if ix < 0 or iz < 0 or ix > CELLS or iz > CELLS:
					continue
				var away := Vector2(ix, iz).distance_to(middle) * CELL_SIZE
				var bank := level + maxf(away - 3.0, 0.0) * 0.9
				var at := iz * (CELLS + 1) + ix
				_heights[at] = minf(_heights[at], bank)


## Wysokość w węźle siatki terenu, od 0 do CELLS.
func grid_height(ix: int, iz: int) -> float:
	return _height(ix, iz)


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
	var layers := {
		"cliff_side": climate.cliff_texture,
		"dry_grass": "meadow",
		"litter": "litter",
		"snow_cover": "snow",
	}
	for slot: String in layers:
		var path := "res://assets/textures/%s_albedo.webp" % layers[slot]
		material.set_shader_parameter(slot, load(path))
	material.set_shader_parameter("beach_height", climate.beach_height)
	material.set_shader_parameter("bare_rock", climate.bare_rock)
	material.set_shader_parameter("litter_amount", climate.litter)
	material.set_shader_parameter("snow_height", climate.snow_height)
	material.set_shader_parameter("features", ImageTexture.create_from_image(_flow))
	material.set_shader_parameter("foam", FOAM)
	material.set_shader_parameter("map_size", SIZE)
	material.set_shader_parameter("river_color", climate.river_color)
	material.set_shader_parameter("river_speed", climate.river_speed)
	# Osobne kawałki, żeby karta graficzna pomijała te poza kadrem.
	var step := CELLS / CHUNKS
	for cz in CHUNKS:
		for cx in CHUNKS:
			var chunk := MeshInstance3D.new()
			chunk.mesh = _terrain_chunk(cx * step, cz * step, step)
			chunk.material_override = material
			# Cienie to najdroższa część obrazu, a cień samego terenu prawie nie jest widoczny.
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_parts.add_child(chunk)


## Bieg wody od źródła: zawsze w dół, a z zagłębień na zewnątrz wyspy.
func _trace_down(from: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	if from == Vector2.ZERO:
		return path
	var spot := from
	var heading := from.normalized()
	for step in 400:
		path.append(spot)
		if local_height(spot.x, spot.y) < -0.8:
			break
		var gap := CELL_SIZE * 1.5
		var slope := Vector2(
			local_height(spot.x - gap, spot.y) - local_height(spot.x + gap, spot.y),
			local_height(spot.x, spot.y - gap) - local_height(spot.x, spot.y + gap)
		)
		var pull := slope.limit_length(1.0) + spot.normalized() * (0.3 + step * 0.004)
		var from_village := spot - Vector2(shape.meadow.x, shape.meadow.y)
		if from_village.length() < shape.meadow.w * 1.05:
			pull += from_village.normalized() * 2.5
		heading = (heading * 0.55 + pull * 0.45).normalized()
		spot += heading * 2.0
	return path


## Mapa: czerwony to rzeka, zielony lawa, niebieski czarny piasek.
func _paint_features() -> Image:
	var image := Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGB8)
	_paint_path(image, river, 3.4, 0)
	_paint_path(image, lava, 4.2, 1)
	if shape.black_beach.z > 0.0:
		var middle := Vector2(shape.black_beach.x, shape.black_beach.y)
		_paint_spot(image, middle, shape.black_beach.z, 2)
	return image


func _paint_path(image: Image, path: PackedVector2Array, wide: float, channel: int) -> void:
	for i in path.size():
		_paint_spot(image, path[i], wide * (0.75 + 0.6 * float(i) / path.size()), channel)


func _paint_spot(image: Image, middle: Vector2, wide: float, channel: int) -> void:
	var pixel := SIZE / MAP_SIZE
	var center := (middle + Vector2.ONE * SIZE / 2) / pixel
	var reach := int(ceilf(wide / pixel)) + 1
	for y in range(int(center.y) - reach, int(center.y) + reach + 1):
		for x in range(int(center.x) - reach, int(center.x) + reach + 1):
			if x < 0 or y < 0 or x >= MAP_SIZE or y >= MAP_SIZE:
				continue
			var strength := clampf(1.0 - Vector2(x, y).distance_to(center) * pixel / wide, 0.0, 1.0)
			var color := image.get_pixel(x, y)
			color[channel] = maxf(color[channel], strength)
			image.set_pixel(x, y, color)


## Czy miejsce leży w korycie rzeki albo lawy.
func _is_in_flow(x: float, z: float) -> bool:
	var pixel := Vector2i((Vector2(x, z) + Vector2.ONE * SIZE / 2) / SIZE * MAP_SIZE)
	pixel = pixel.clampi(0, MAP_SIZE - 1)
	var color := _flow.get_pixel(pixel.x, pixel.y)
	return color.r + color.g > 0.02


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
	# Dno tuż pod powierzchnią, na którym smok może wylądować na morzu.
	var floor_shape := WorldBoundaryShape3D.new()
	floor_shape.plane = Plane(Vector3.UP, -0.7)
	_add_body(floor_shape, WATER_LAYER)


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
	var image := Image.create(CELLS + 1, CELLS + 1, false, Image.FORMAT_RH)
	for iz in CELLS + 1:
		for ix in CELLS + 1:
			image.set_pixel(ix, iz, Color(_height(ix, iz), 0, 0))
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sea.gdshader")
	material.set_shader_parameter("ripples", load("res://assets/textures/ocean_normal.webp"))
	material.set_shader_parameter("foam_texture", FOAM)
	material.set_shader_parameter("seabed", ImageTexture.create_from_image(image))
	material.set_shader_parameter("island_size", SIZE)
	material.set_shader_parameter("wave_height", sea.wave_height)
	material.set_shader_parameter("surf", sea.surf)
	material.set_shader_parameter("foam_amount", sea.foam)
	material.set_shader_parameter("deep_color", sea.deep_color)
	material.set_shader_parameter("shallow_color", sea.shallow_color)

	# Gęsta siatka z bliska, rzadka z daleka. Otwarte morze między wyspami rysuje Ocean.
	var tile := SIZE / SEA_TILES
	for tz in SEA_TILES:
		for tx in SEA_TILES:
			var from := Vector2(tx, tz) * tile - Vector2.ONE * SIZE / 2
			if not _is_all_land(Rect2(from, Vector2.ONE * tile)):
				var area := Rect2(from, Vector2.ONE * tile)
				_add_sea(area, int(tile / SEA_CELL), material).visibility_range_end = SEA_DETAIL
				_add_sea(area, 8, material).visibility_range_begin = SEA_DETAIL


func _add_sea(area: Rect2, cells: int, material: Material) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = area.size
	plane.subdivide_width = cells - 1
	plane.subdivide_depth = cells - 1
	var middle := area.get_center()
	plane.center_offset = Vector3(middle.x, 0, middle.y)
	plane.material = material
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 3.0
	_parts.add_child(node)
	return node


## Kawałka morza, który leży cały pod lądem, nie trzeba rysować.
func _is_all_land(area: Rect2) -> bool:
	var step := CELL_SIZE * 2
	for z in range(int(area.position.y), int(area.end.y) + 1, int(step)):
		for x in range(int(area.position.x), int(area.end.x) + 1, int(step)):
			if local_height(x, z) < 1.2:
				return false
	return true


func _scatter_plants() -> void:
	plants.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = shape.noise_seed
	var trunks := StaticBody3D.new()
	trunks.collision_layer = TREE_LAYER
	trunks.collision_mask = 0
	_parts.add_child(trunks)

	var taken: Dictionary[Vector2i, bool] = {}
	var broad: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.tree_count, 0.80, climate.tree_limit, climate.tree_from):
		var big := rng.randf_range(0.95, 1.7)
		var where := _plant_transform(rng, spot, big)
		var is_pine := spot.y > climate.pine_height + rng.randf_range(-8.0, 8.0)
		(pines if is_pine else broad).append(where)
		_add_trunk(trunks, spot, 0.35 * big)
		taken[_tree_cell(spot)] = true
	_plant(climate.tree_model, broad, climate.leaf_tint)
	_plant("pine", pines, climate.pine_tint)

	var bushes: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.bush_count, 0.80, climate.tree_limit):
		bushes.append(_plant_transform(rng, spot, rng.randf_range(0.6, 1.5)))
	_plant(climate.bush_model, bushes, climate.leaf_tint)

	var boulders: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.boulder_count, 0.55, 200.0):
		boulders.append(_plant_transform(rng, spot, rng.randf_range(0.5, 2.6)))
	_plant("boulder", boulders, climate.rock_tint)

	for item in climate.extras:
		_scatter(rng, item, trunks, taken)

	var crystals: Array[Transform3D] = []
	for spot in _find_spots(rng, climate.crystal_count, 0.6, 200.0):
		crystals.append(_plant_transform(rng, spot, rng.randf_range(0.5, 1.8)))
	_plant("icecrystals", crystals, Color(0.55, 0.85, 1.0))

	icebergs.clear()
	var floes: Array[Transform3D] = []
	for attempt in climate.iceberg_count * 20:
		if floes.size() >= climate.iceberg_count:
			break
		var x := rng.randf_range(-0.47, 0.47) * SIZE
		var z := rng.randf_range(-0.47, 0.47) * SIZE
		if local_height(x, z) < -3.0:
			var big := rng.randf_range(1.5, 7.0) * rng.randf_range(0.6, 1.2)
			floes.append(_plant_transform(rng, Vector3(x, -0.35 * big, z), big))
			icebergs.append(Vector3(x, big * 1.2, z))
	_plant("boulder", floes, Color(0.82, 0.95, 1.15), "snow")


## Przed bramą lochu i na dolocie do portalu nic nie rośnie.
## Reszta lasu zostaje taka sama, bo losowanie się nie zmienia.
func _find_clearings() -> void:
	_clearings.clear()
	for gate: Node3D in get_tree().get_nodes_in_group("dungeon_gate"):
		if gate.has_meta("room") and contains(gate.global_position):
			var local := gate.global_position - global_position
			_clearings.append(Vector3(local.x, local.z, gate.get_meta("room") * CLEARING))
	for portal: Portal in get_tree().get_nodes_in_group("portal"):
		if portal.get_parent() == get_parent() and contains(portal.global_position):
			for gap in PortalSites.clearings(portal):
				_clearings.append(gap - Vector3(position.x, position.z, 0))
	for dock: Dock in get_tree().get_nodes_in_group("dock"):
		if contains(dock.global_position):
			_clearings.append(DockSites.clearing(dock) - Vector3(position.x, position.z, 0))


func _may_grow(spot: Vector3) -> bool:
	return _clearings.all(
		func(gap: Vector3) -> bool:
			return Vector2(spot.x, spot.z).distance_to(Vector2(gap.x, gap.y)) > gap.z
	)


func _add_trunk(trunks: StaticBody3D, spot: Vector3, radius: float) -> void:
	if not _may_grow(spot):
		return
	var trunk := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 5.0
	trunk.shape = cylinder
	trunk.position = spot + Vector3.UP * 2.0
	trunks.add_child(trunk)


## Kratka mapy, w której mieści się najwyżej jedno drzewo z listy extras.
func _tree_cell(spot: Vector3) -> Vector2i:
	return Vector2i((Vector2(spot.x, spot.z) / TREE_ROOM).floor())


func _scatter(
	rng: RandomNumberGenerator,
	item: ScatterItem,
	trunks: StaticBody3D,
	taken: Dictionary[Vector2i, bool]
) -> void:
	if item.by_river and river.is_empty():
		return
	var groves := FastNoiseLite.new()
	groves.seed = shape.noise_seed + hash(item.model + str(item.accent)) % 1000
	groves.frequency = 0.014
	var places: Array[Transform3D] = []
	for attempt in item.count * (60 if item.grove > 0.0 or item.by_river else 8):
		if places.size() >= item.count:
			break
		var x := rng.randf_range(-0.42, 0.42) * SIZE
		var z := rng.randf_range(-0.42, 0.42) * SIZE
		if item.by_river:
			var bank := river[rng.randi() % river.size()]
			x = bank.x + rng.randf_range(-RIVER_BANK, RIVER_BANK)
			z = bank.y + rng.randf_range(-RIVER_BANK, RIVER_BANK)
		if item.grove > 0.0 and groves.get_noise_2d(x, z) < lerpf(-0.6, 0.3, item.grove):
			continue
		var y := local_height(x, z)
		if y < item.low or y > item.high:
			continue
		var ix := clampi(roundi((x + SIZE / 2) / CELL_SIZE), 0, CELLS)
		var iz := clampi(roundi((z + SIZE / 2) / CELL_SIZE), 0, CELLS)
		if _normal(ix, iz).y < item.flatness or shape.is_summit(x, z) or _is_in_flow(x, z):
			continue
		var middle := Vector2(shape.meadow.x, shape.meadow.y)
		if not item.in_village and middle.distance_to(Vector2(x, z)) < shape.meadow.w * 0.8:
			continue
		var big := rng.randf_range(item.scale_from, item.scale_to)
		if item.trunk > 0.0:
			var cell := _tree_cell(Vector3(x, y, z))
			if taken.has(cell):
				continue
			taken[cell] = true
			_add_trunk(trunks, Vector3(x, y, z), item.trunk * big)
		if item.floating:
			y = 0.04
		places.append(_plant_transform(rng, Vector3(x, y, z), big))
	var accent := item.accent if item.accent.a > 0.0 else climate.flower_tint
	_plant(item.model, places, item.tint, "", accent, item.view, item.trunk > 0.0)


## Losuje miejsca na lądzie: nie na plaży, nie na stromiźnie i nie na łące startowej.
func _find_spots(
	rng: RandomNumberGenerator, count: int, flatness: float, limit: float, from: float = 0.6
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
		var y := local_height(x, z)
		var meadow := Vector2(x - shape.meadow.x, z - shape.meadow.y).length()
		if y < climate.beach_height + from or y > limit or _normal(ix, iz).y < flatness:
			continue
		if (
			meadow < shape.meadow.w * 0.72
			or forest.get_noise_2d(x, z) < rng.randf_range(-0.45, 0.25)
		):
			continue
		if shape.is_summit(x, z) or _is_in_flow(x, z):
			continue
		spots.append(Vector3(x, y, z))
	return spots


func _plant_transform(rng: RandomNumberGenerator, spot: Vector3, big: float) -> Transform3D:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var wide := rng.randf_range(0.86, 1.16)
	var tall := Vector3(big * wide, big * rng.randf_range(0.8, 1.25), big / wide)
	var lean_way := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
	var lean := Basis(lean_way, rng.randf_range(0.0, MAX_LEAN))
	return Transform3D(lean * turn * Basis.from_scale(tall), spot)


## Każda roślina ma trochę inny odcień: jaśniejszy, ciemniejszy, cieplejszy albo chłodniejszy.
func _shade_of(place: Vector3) -> Color:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(place)
	var light := rng.randf_range(0.76, 1.0)
	var warm := rng.randf_range(-0.1, 0.1)
	return Color(minf(light * (1.0 + warm), 1.0), light, maxf(light * (1.0 - warm), 0.0))


## Rysuje wiele kopii jednej rośliny naraz, w kawałkach mapy.
func _plant(
	model: String,
	places: Array[Transform3D],
	tint: Color,
	only_slot := "",
	accent := Color(0, 0, 0, 0),
	view := 0.0,
	is_tree := true
) -> void:
	places = places.filter(func(where: Transform3D) -> bool: return _may_grow(where.origin))
	var meshes: Array[Mesh] = []
	for variant: String in ["", "_b", "_c"]:  # warianty jednego gatunku z assets/models/
		var path := "res://assets/models/%s%s.glb" % [model, variant]
		if ResourceLoader.exists(path):
			meshes.append(_plant_mesh(path, model, tint, only_slot, accent))
	var groups: Dictionary[Vector2i, Array] = {}
	var parts := 5.0
	if view > 0.0 and view <= 120.0:
		parts = 20.0 if view < 60.0 else 10.0
	var cell := SIZE / parts
	if not plants.has(model):
		plants[model] = PackedVector3Array()
	for place in places:
		plants[model].append(place.origin)
		var key := Vector2i((Vector2(place.origin.x, place.origin.z) / cell).floor())
		groups.get_or_add(key, []).append(place)
	for key in groups:
		var middle := Vector3((key.x + 0.5) * cell, 0, (key.y + 0.5) * cell)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = meshes[posmod(hash(key), meshes.size())]
		multi.instance_count = groups[key].size()
		for i in multi.instance_count:
			var place: Transform3D = groups[key][i]
			multi.set_instance_transform(i, place.translated(-middle))
			multi.set_instance_color(i, _shade_of(place.origin))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.position = middle
		if not is_tree or model in ["bush", "flowers", "boulder"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = (
			PLANT_DISTANCE + (120.0 if is_tree and model not in ["bush", "flowers"] else 0.0)
		)
		if view > 0.0:
			node.visibility_range_end = view + cell
		_parts.add_child(node)


func _plant_mesh(
	path: String, model: String, tint: Color, only_slot: String, accent: Color
) -> Mesh:
	var scene: Node = load(path).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = source.mesh.duplicate()
	scene.free()
	for i in mesh.get_surface_count():
		var slot := only_slot if only_slot else mesh.surface_get_material(i).resource_name
		if slot == "sprig":
			mesh.surface_set_material(i, _sprig_material(tint, SPRIG_KINDS.get(model, 0)))
			continue
		var material := StandardMaterial3D.new()
		var texture: String = SPECIES.get(model, {}).get(slot, SLOT_TEXTURES.get(slot, ""))
		if texture:
			material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % texture)
			if slot == "bark" and model in THICK_TRUNKS:
				material.uv1_scale = Vector3(2, 2, 1)
		material.albedo_color = Color.WHITE if slot == "bark" else tint
		if slot in ["flower", "fruit"]:
			material.albedo_color = accent if accent.a > 0.0 else climate.flower_tint
		if PLAIN_COLORS.has(slot):
			material.albedo_color = PLAIN_COLORS[slot]
		if texture == "snow" and slot == "frost":
			material.albedo_color = Color(1.25, 1.36, 1.5)  # chłodna biel mimo ciepłych cieni
		material.vertex_color_use_as_albedo = true
		material.albedo_color *= Color(SHADE_MAKEUP, SHADE_MAKEUP, SHADE_MAKEUP)
		material.roughness = 0.35 if slot == "snow" else 0.9
		if model == "icecrystals":
			material.emission_enabled = true
			material.emission = Color(0.12, 0.32, 0.45)
		if model in THIN_LEAVES:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(i, material)
	return mesh


func _sprig_material(tint: Color, kind: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAVES
	material.set_shader_parameter("sprigs", load("res://assets/textures/sprigs_albedo.webp"))
	material.set_shader_parameter("kind", float(kind))
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b) * SHADE_MAKEUP)
	return material
