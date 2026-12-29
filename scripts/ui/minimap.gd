class_name Minimap
extends Control
## Okrągła mapka w rogu ekranu gracza. Góra mapki to kierunek, w którym patrzy gracz.

const RADIUS := 84.0
const EDGE := RADIUS - 11.0  # tu zatrzymują się znaki rzeczy, które są dalej
const ON_FOOT := 110.0  # tyle metrów widać od środka do brzegu
const ON_DRAGON := 360.0
const INK := Color(0.05, 0.08, 0.14, 0.9)
const GOLD := Color("ffd35c")
const TORCH := Color("ff8a2b")
const GATE := Color("c08cff")
const DOCK := Color("f4f1e4")
const PIRATE := Color("ff5a4a")
const CITY := Color("ff9d6b")
const PAINT: Shader = preload("res://shaders/minimap.gdshader")

var rider: Rider
var metres := ON_FOOT
## Co widać na mapce: kind, place (od środka, w pikselach), color.
var marks: Array[Dictionary] = []

var _ground := ColorRect.new()
var _paint := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -RADIUS * 2.0 - 16.0
	offset_top = -RADIUS * 2.0 - 16.0
	offset_right = -16.0
	offset_bottom = -16.0
	_paint.shader = PAINT
	_ground.material = _paint
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.show_behind_parent = true
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ground)


func show_world(map: Texture2D) -> void:
	_paint.set_shader_parameter("world", map)
	_paint.set_shader_parameter("world_size", WorldMap.SIZE)


func _process(delta: float) -> void:
	if rider == null or not is_visible_in_tree():
		return
	var wanted := ON_DRAGON if rider.mount or rider.sailor.boat else ON_FOOT
	metres = lerpf(metres, wanted, 1.0 - exp(-3.0 * delta))
	var here := rider.global_position
	_paint.set_shader_parameter("center", Vector2(here.x, here.z))
	_paint.set_shader_parameter("turn", rider.global_rotation.y)
	_paint.set_shader_parameter("metres", metres)
	_collect()
	queue_redraw()


## Miejsce na mapce względem jej środka, w pikselach.
func place_of(point: Vector3) -> Vector2:
	var away := point - rider.global_position
	return Vector2(away.x, away.z).rotated(rider.global_rotation.y) * RADIUS / metres


func _collect() -> void:
	marks.clear()
	for merchant: Node3D in get_tree().get_nodes_in_group("merchant"):
		_mark(&"shop", merchant.global_position, GOLD, false)
	for gate: DungeonGate in get_tree().get_nodes_in_group("dungeon_gate"):
		_mark(&"dungeon", gate.global_position, GATE, false)
	for island: Island in get_tree().get_nodes_in_group("island"):
		if not island.discovered:
			_mark(&"unknown", island.global_position, Color.WHITE, true)
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		var color := isle.style.climate.flower_tint if isle.discovered else Color.WHITE
		_mark(&"isle", isle.global_position, color, true)
	var city := SkyCity.of(get_tree())
	if city:
		_mark(&"city", city.global_position, CITY, city.is_known)
	for dock: Dock in get_tree().get_nodes_in_group("dock"):
		_mark(&"dock", dock.deck_place(), DOCK, false)
	for ship: Ship in get_tree().get_nodes_in_group("ship"):
		var is_hunting := ship.raid != null and ship.raid.mood == Raid.Mood.CHASE
		_mark(&"ship", ship.global_position, PIRATE if ship.raid else DOCK, is_hunting)
	for thing: Drifter in get_tree().get_nodes_in_group("drifter"):
		_mark(&"find", thing.global_position, thing.shine, false)
	for treasure: Treasure in get_tree().get_nodes_in_group("treasure"):
		_mark(&"treasure", treasure.global_position, PIRATE, true)
	for portal: Portal in get_tree().get_nodes_in_group("portal"):
		var is_open := portal.state != Portal.State.ASLEEP
		var tint := portal.style.tint if is_open else Color("8d93a0")
		_mark(&"portal", portal.global_position, tint, is_open)
	var nearest: Torch = null
	var best := INF
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		var gap := torch.global_position.distance_to(rider.global_position)
		if not torch.is_lit and gap < best:
			best = gap
			nearest = torch
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		if not torch.is_lit:
			_mark(&"torch", torch.global_position, TORCH, torch == nearest)
	for other: Rider in get_tree().get_nodes_in_group("rider"):
		if other != rider and other.look:
			_mark(&"friend", other.global_position, other.look.tunic.lightened(0.25), true)
	if rider.mount == null and rider.dragon:
		_mark(&"dragon", rider.dragon.global_position, rider.look.tunic.lightened(0.25), true)


## Dalekie rzeczy znikają, chyba że mają zostać na brzegu i pokazywać kierunek.
func _mark(kind: StringName, point: Vector3, color: Color, keep: bool) -> void:
	var place := place_of(point)
	if place.length() > EDGE:
		if not keep:
			return
		place = place.limit_length(EDGE)
	marks.append({kind = kind, place = place, color = color})


func _draw() -> void:
	var middle := size / 2
	for mark in marks:
		var at: Vector2 = middle + mark.place
		match mark.kind:
			&"shop":
				_dot(at, 6.0, mark.color)
				_letter(at, "$", 11, INK)
			&"dungeon":  # łuk bramy
				var arch: Array[Vector2] = [
					Vector2(-6, 7), Vector2(-6, -3), Vector2(0, -9), Vector2(6, -3), Vector2(6, 7)
				]
				_shape(at, arch, mark.color)
			&"city":  # balon z koszem
				draw_line(at + Vector2(-4, 1), at + Vector2(-2, 9), INK, 1.5, true)
				draw_line(at + Vector2(4, 1), at + Vector2(2, 9), INK, 1.5, true)
				_dot(at + Vector2(0, -3), 6.5, mark.color)
				draw_rect(Rect2(at + Vector2(-3, 7), Vector2(6, 5)), INK)
			&"isle":  # skała wisząca w powietrzu
				_shape(
					at,
					[
						Vector2(-10, -3),
						Vector2(0, -6),
						Vector2(10, -3),
						Vector2(3, 4),
						Vector2(0, 11)
					],
					mark.color
				)
			&"dock":  # kotwica
				for width: float in [5.0, 2.2]:
					var paint: Color = INK if width > 3.0 else mark.color
					draw_arc(at + Vector2(0, -6), 2.2, 0.0, TAU, 12, paint, width, true)
					draw_line(at + Vector2(0, -4), at + Vector2(0, 7), paint, width, true)
					draw_line(at + Vector2(-4, -1), at + Vector2(4, -1), paint, width, true)
					draw_arc(at + Vector2(0, 1), 6.0, 0.35, PI - 0.35, 12, paint, width, true)
			&"find":  # skrzynia albo butelka na wodzie
				_shape(
					at, [Vector2(-5, -4), Vector2(5, -4), Vector2(5, 4), Vector2(-5, 4)], mark.color
				)
			&"treasure":  # krzyżyk z mapy
				for width: float in [7.0, 4.0]:
					var ink: Color = INK if width > 5.0 else mark.color
					draw_line(at - Vector2(6, 6), at + Vector2(6, 6), ink, width, true)
					draw_line(at + Vector2(-6, 6), at + Vector2(6, -6), ink, width, true)
			&"ship":  # kadłub i żagiel
				var hull: Array[Vector2] = [
					Vector2(-9, 3), Vector2(9, 3), Vector2(5, 8), Vector2(-6, 8)
				]
				_shape(at, hull, mark.color)
				_shape(at, [Vector2(0, -9), Vector2(8, 0), Vector2(0, 0)], mark.color)
			&"portal":  # krąg
				draw_arc(at, 6.0, 0.0, TAU, 20, INK, 6.0, true)
				draw_arc(at, 6.0, 0.0, TAU, 20, mark.color, 3.0, true)
			&"unknown":
				_letter(at, "?", 20, mark.color, 6)
			&"torch":
				_shape(
					at, [Vector2(0, -8), Vector2(5, 3), Vector2(0, 7), Vector2(-5, 3)], mark.color
				)
			&"friend":
				_dot(at, 5.0, mark.color)
			&"dragon":
				_shape(
					at,
					[
						Vector2(-10, -4),
						Vector2(0, -1),
						Vector2(10, -4),
						Vector2(3, 5),
						Vector2(-3, 5)
					],
					mark.color
				)
	var north := middle + Vector2.UP.rotated(rider.global_rotation.y) * (RADIUS - 1.0)
	_letter(north, "N", 15, Color.WHITE, 6)
	_shape(middle, [Vector2(0, -9), Vector2(6, 7), Vector2(0, 4), Vector2(-6, 7)], Color.WHITE)


func _dot(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius + 2.0, INK, true, -1.0, true)
	draw_circle(at, radius, color, true, -1.0, true)


func _shape(at: Vector2, corners: Array[Vector2], color: Color) -> void:
	var points := PackedVector2Array(corners.map(func(p: Vector2) -> Vector2: return at + p))
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, INK, 1.5, true)


func _letter(at: Vector2, text: String, font_size: int, color: Color, outline: int = 0) -> void:
	var font := get_theme_default_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var spot := at + Vector2(-wide / 2, font_size * 0.36)
	if outline:
		draw_string_outline(
			font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, INK
		)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
