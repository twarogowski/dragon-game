class_name SkyIsle
extends Node3D
## Podniebna wyspa: wisi w miejscu, ma łąkę, drzewa, staw i wodospad spadający w chmury.

const STYLES: Array[String] = [
	"res://resources/isles/blossom.tres", "res://resources/isles/glow.tres"
]
const CELL := 34.0  # rośliny rysujemy w kwadratach tej wielkości
const TREE_VIEW := 330.0
const TRIES := 30
const ROOM := 3.4  # najmniejszy odstęp między drzewami
const FALL := 46.0  # tyle metrów spada woda, zanim zmieni się w mgłę
const VINES := 64
const CRUMBS := 6  # małe skały obok wyspy
const MIST: Shader = preload("res://shaders/waterfall.gdshader")

var style: SkyIsleStyle
var ground: SkyIsleGround
var rescue := SkyRescue.new()
## Ktoś już tu był.
var discovered: bool = false
## Gdzie co rośnie: nazwa modelu i miejsca względem środka wyspy.
var plants: Dictionary[String, PackedVector3Array] = {}
## Miejsca z pniem, w który można uderzyć.
var trees: Array[Vector2] = []
var colony: DragonColony
var ruins: SkyRuins

var _solid := StaticBody3D.new()
var _trunks := StaticBody3D.new()
var _rng := RandomNumberGenerator.new()


## Stawia wszystkie podniebne wyspy świata.
static func place_all(world: Node3D) -> void:
	for path in STYLES:
		var isle := SkyIsle.new(load(path))
		isle.name = "SkyIsle" + path.get_file().get_basename().to_pascal_case()
		world.add_child(isle)


## Wyspa pod punktem albo null. Pod samą skałą też jest null.
static func under(tree: SceneTree, point: Vector3) -> SkyIsle:
	for isle: SkyIsle in tree.get_nodes_in_group("sky_isle"):
		if point.y > isle.ground_at(point) - 3.0 and isle.ground_at(point) > -INF:
			return isle
	return null


func _init(new_style: SkyIsleStyle) -> void:
	style = new_style
	ground = SkyIsleGround.new(style)
	position = style.place
	add_to_group("sky_isle")
	add_child(rescue)


func _ready() -> void:
	_rng.seed = style.noise_seed
	_trunks.collision_layer = Island.TREE_LAYER
	for body: StaticBody3D in [_solid, _trunks]:
		body.collision_mask = 0
		add_child(body)
	var paint := _paint()
	_add_rock(ground.top_mesh(), Transform3D.IDENTITY, paint)
	_add_rock(ground.root_mesh(), Transform3D.IDENTITY, paint)
	_add_crumbs(paint)
	if style.ruins:  # przed roślinami i smokami, bo zostawiają im miejsce
		ruins = EchoRuins.new(self) if style.ruins.puzzle == 1 else SkyRuins.new(self)
		add_child(ruins)
	_plant_all()
	_hang_vines()
	var water := _waterfall()
	add_child(water)
	colony = DragonColony.new(self)
	add_child(colony)
	Sounds.loop_on(water, &"river", 45.0, -8.0).position = ground.lip


func discover() -> void:
	discovered = true


## Wysokość łąki w świecie albo -INF, gdy obok jest tylko powietrze. inset to metry od krawędzi.
func ground_at(point: Vector3, inset: float = 0.0) -> float:
	var local := point - global_position
	if ground.reach(local.x, local.z) > 1.0 - inset / style.radius:
		return -INF
	return ground.height(local.x, local.z) + global_position.y


## Czy ktoś stoi na wyspie albo tuż nad nią.
func carries(point: Vector3) -> bool:
	var top := ground_at(point)
	return point.y > top - 0.6 and point.y < top + 4.0


## Ten sam shader co na zwykłych wyspach, bez plaży i śniegu.
func _paint() -> ShaderMaterial:
	var climate := style.climate
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/terrain.gdshader")
	var layers := {
		"grass": "grass",
		"sand": "sand",
		"rock": "rock",
		"cliff_side": climate.cliff_texture,
		"dry_grass": "meadow",
		"litter": "litter",
		"snow_cover": "snow",
		"foam": "foam",
	}
	for slot: String in layers:
		paint.set_shader_parameter(
			slot, load("res://assets/textures/%s_albedo.webp" % layers[slot])
		)
	for slot: String in ["grass_tint", "sand_tint", "rock_tint", "bare_rock"]:
		paint.set_shader_parameter(slot, climate.get(slot))
	for slot: String in ["beach_height", "snow_height", "river_color", "river_speed"]:
		paint.set_shader_parameter(slot, climate.get(slot))
	paint.set_shader_parameter("litter_amount", climate.litter)
	paint.set_shader_parameter("features", ground.water_map())
	paint.set_shader_parameter("map_size", SkyIsleGround.MAP)
	paint.set_shader_parameter("wet_shore", 0.0)
	return paint


func _add_rock(mesh: Mesh, where: Transform3D, paint: Material) -> void:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.transform = where
	view.material_override = paint
	add_child(view)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	shape.transform = where
	_solid.add_child(shape)


## Kilka małych wysepek unosi się obok dużej.
func _add_crumbs(paint: Material) -> void:
	for i in CRUMBS:
		var small := SkyIsleStyle.new()
		small.noise_seed = style.noise_seed + i + 1
		small.radius = _rng.randf_range(3.0, 7.5)
		small.depth = small.radius * _rng.randf_range(1.1, 1.7)
		small.pond = Vector3(0, 0, -50)
		var angle := (i + _rng.randf_range(0.1, 0.9)) * TAU / CRUMBS
		if absf(angle_difference(angle, deg_to_rad(style.fall_angle))) < 0.5:
			angle += 0.8  # nie w wodospadzie
		var out := Vector2.from_angle(angle) * (ground.edge(angle) + _rng.randf_range(9.0, 20.0))
		var where := Transform3D(
			Basis.IDENTITY, Vector3(out.x, _rng.randf_range(-20.0, 5.0), out.y)
		)
		var shape := SkyIsleGround.new(small)
		_add_rock(shape.top_mesh(), where, paint)
		_add_rock(shape.root_mesh(), where, paint)


func _plant_all() -> void:
	for item in style.climate.extras:
		var groves := FastNoiseLite.new()
		groves.seed = style.noise_seed + hash(item.model) % 1000
		groves.frequency = 0.03
		var places: Array[Transform3D] = []
		for attempt in item.count * TRIES:
			if places.size() >= item.count:
				break
			var spot := (
				Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * style.radius * 1.2
			)
			if item.grove > 0.0:
				if groves.get_noise_2dv(spot) < lerpf(-0.6, 0.3, item.grove):
					continue
			if not _may_grow(item, spot):
				continue
			var big := _rng.randf_range(item.scale_from, item.scale_to)
			var where := Vector3(spot.x, ground.height(spot.x, spot.y), spot.y)
			if item.trunk > 0.0:
				trees.append(spot)
				_add_trunk(where, item.trunk * big)
			var turn := Basis(Vector3.UP, _rng.randf() * TAU)
			var tall := Vector3(big, big * _rng.randf_range(0.85, 1.2), big)
			places.append(Transform3D(turn * Basis.from_scale(tall), where))
		_plant(item, places)


func _may_grow(item: ScatterItem, spot: Vector2) -> bool:
	if ground.reach(spot.x, spot.y) > 0.93 or ground.water_gap(spot) < 0.8:
		return false
	var top := ground.height(spot.x, spot.y)
	if top < item.low or top > item.high or ground.normal(spot.x, spot.y).y < item.flatness:
		return false
	if not item.in_village:
		for gap in style.clearings:
			if spot.distance_to(Vector2(gap.x, gap.y)) < gap.z:
				return false
	if ruins:
		for gap in ruins.footprints:
			if spot.distance_to(Vector2(gap.x, gap.y)) < gap.z:
				return false
	if item.trunk > 0.0:
		return trees.all(func(other: Vector2) -> bool: return other.distance_to(spot) > ROOM)
	return true


func _add_trunk(spot: Vector3, radius: float) -> void:
	var trunk := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 5.0
	trunk.shape = cylinder
	trunk.position = spot + Vector3.UP * 2.0
	_trunks.add_child(trunk)


func _plant(item: ScatterItem, places: Array[Transform3D]) -> void:
	var blooms := item.accent if item.accent.a > 0.0 else style.climate.flower_tint
	var meshes: Array[Mesh] = []
	for variant: String in ["", "_b", "_c"]:
		var path := "res://assets/models/%s%s.glb" % [item.model, variant]
		if ResourceLoader.exists(path):
			meshes.append(PlantMesh.create(path, item.model, item.tint, "", blooms))
	if not plants.has(item.model):
		plants[item.model] = PackedVector3Array()
	var groups: Dictionary[Vector3i, Array] = {}
	for i in places.size():
		var spot := places[i].origin
		plants[item.model].append(spot)
		var cell := (Vector2(spot.x, spot.z) / CELL).floor()
		groups.get_or_add(Vector3i(int(cell.x), int(cell.y), i % meshes.size()), []).append(
			places[i]
		)
	for key in groups:
		var middle := Vector3((key.x + 0.5) * CELL, 0, (key.y + 0.5) * CELL)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = meshes[key.z]
		multi.instance_count = groups[key].size()
		for i in multi.instance_count:
			var place: Transform3D = groups[key][i]
			multi.set_instance_transform(i, place.translated(-middle))
			multi.set_instance_color(i, PlantMesh.shade_of(place.origin))
		var view := MultiMeshInstance3D.new()
		view.multimesh = multi
		view.position = middle
		view.visibility_range_end = (item.view if item.view > 0.0 else TREE_VIEW) + CELL
		if item.trunk == 0.0:
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)


## Pnącza zwisające z krawędzi.
func _hang_vines() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in VINES:
		var angle := (i + _rng.randf()) * TAU / VINES
		if absf(angle_difference(angle, deg_to_rad(style.fall_angle))) < 0.12:
			continue
		var out := Vector2.from_angle(angle)
		var rim := out * ground.edge(angle)
		var from := Vector3(rim.x, ground.height(rim.x, rim.y) + 0.25, rim.y)
		var side := Vector3(-out.y, 0, out.x) * _rng.randf_range(0.35, 0.9)
		var long := _rng.randf_range(3.0, 10.0)
		var last := from - Vector3(out.x, 0, out.y) * 0.7
		for k in 4:
			var down := long * (k + 1) / 4.0
			var next := from + Vector3(out.x, 0, out.y) * (0.45 - 0.1 * k) + Vector3.DOWN * down
			var thin := 1.0 - 0.22 * k
			var wide := [last - side * thin, last + side * thin]
			var tight := [next - side * (thin - 0.22), next + side * (thin - 0.22)]
			var corners: Array[Vector3] = [wide[0], wide[1], tight[1], tight[0]]
			for id: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(Vector3(out.x, 0.6, out.y).normalized())
				tool.set_color(Color.WHITE * lerpf(1.0, 0.6, k / 4.0))
				tool.set_uv(Vector2(1.0 if id in [1, 2] else 0.0, (k + (1 if id > 1 else 0)) * 0.8))
				tool.add_vertex(corners[id])
			last = next
	var view := MeshInstance3D.new()
	view.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://assets/textures/leaves_albedo.webp")
	paint.albedo_color = style.climate.grass_tint
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end = 260.0
	add_child(view)


## Wygięta wstęga wody, która zaczyna się na końcu strumienia.
func _waterfall() -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := Vector3(ground.way.x, 0, ground.way.y)
	var side := out.cross(Vector3.UP)
	const STEPS := 14
	const WIDE := 4
	for k in STEPS + 1:
		var down := float(k) / STEPS
		var spot := (
			ground.lip + out * (7.0 * sqrt(down) - 1.2) + Vector3.UP * (0.3 - FALL * down * down)
		)
		for i in WIDE + 1:
			var across := float(i) / WIDE * 2.0 - 1.0
			var bulge := out * (1.0 - across * across) * lerpf(0.5, 2.5, down)
			tool.set_normal((out + side * across * 0.6 + Vector3.UP * 0.5).normalized())
			tool.set_uv(Vector2(float(i) / WIDE, down))
			tool.add_vertex(spot + side * across * lerpf(2.2, 6.0, down) + bulge)
	for k in STEPS:
		for i in WIDE:
			var a := k * (WIDE + 1) + i
			for id: int in [a, a + 1, a + WIDE + 2, a, a + WIDE + 2, a + WIDE + 1]:
				tool.add_index(id)
	var view := MeshInstance3D.new()
	view.name = "Waterfall"
	view.mesh = tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = MIST
	paint.set_shader_parameter("foam", Island.FOAM)
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view
