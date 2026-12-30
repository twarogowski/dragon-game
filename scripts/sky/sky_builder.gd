class_name SkyBuilder
extends RefCounted
## Buduje platformy, schody, mosty i poręcze miasta: wygląd i kolizję.
## Kolizje należą do jednego ciała, bo tylko wtedy miasto wiezie tych, którzy na nim stoją.

const BOARD := 0.85
const THICK := 0.22
const RAIL := 0.95
const POST_GAP := 2.3
const RAIL_SIGHT := 280.0  # dalej cienkie liny tylko by migotały

const MARK: Shader = preload("res://shaders/deck_mark.gdshader")
const MARKS: Dictionary[StringName, Texture2D] = {
	&"deck_market": preload("res://assets/textures/mark_compass_albedo.webp"),
	&"deck_pier": preload("res://assets/textures/mark_landing_albedo.webp"),
}
const PIER_MARK := Vector2(29, 14)  # pomost razem z wystającymi deskami

var _layout: SkyLayout
var _body: AnimatableBody3D
var _rng := RandomNumberGenerator.new()


func _init(layout: SkyLayout, body: AnimatableBody3D) -> void:
	_layout = layout
	_body = body
	_rng.seed = 41


func build() -> void:
	for deck: SkyLayout.Deck in _layout.decks.values():
		_build_deck(deck)
	for link in _layout.links:
		if not link.is_seam:
			_build_link(link)


func _build_deck(deck: SkyLayout.Deck) -> void:
	var wood := PlankMesh.new(deck.id)
	var boards := _boards(deck)
	var top := deck.at.y - THICK / 2
	var along := Vector2.from_angle(deck.grain)
	var across := along.orthogonal()
	var middle := Vector2(deck.at.x, deck.at.z)
	var reach := deck.radius * 1.5
	for i in range(-ceili(reach / BOARD), ceili(reach / BOARD) + 1):
		var line := middle + across * i * BOARD
		var span := _span(deck, line, along)
		if span.y - span.x < 0.8:
			continue
		# Deski wystają nierówno, ale tylko na zewnątrz, więc nigdzie nie ma dziur.
		var from := line + along * (span.x - _rng.randf_range(0.05, 0.45))
		var to := line + along * (span.y + _rng.randf_range(0.05, 0.45))
		var lift := _rng.randf_range(-0.025, 0.0)
		wood.beam(boards, _flat(from, top + lift), _flat(to, top + lift), BOARD * 0.97, THICK)
	_build_frame(deck, wood, across)
	_paint_mark(deck, boards, _add_view(wood))
	var rail := PlankMesh.new("rail " + deck.id)
	_build_rail(deck, rail)
	_add_view(rail, RAIL_SIGHT)
	var points := PackedVector3Array()
	for spot in deck.outline:
		points.append(_flat(spot, deck.at.y))
		points.append(_flat(spot, deck.at.y - 0.8))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_add_shape(shape, Transform3D.IDENTITY)


## Każda platforma ma własne deski: tekstura nazywa się jak slot materiału.
func _boards(deck: SkyLayout.Deck) -> StringName:
	if deck.id == &"gate":
		return &"deck_harbour"  # placyk portalu przy przystani
	return &"deck_pier" if deck.outline.size() == 4 else StringName("deck_" + deck.id)


## Gdzie prosta wchodzi w obrys platformy i gdzie z niego wychodzi.
func _span(deck: SkyLayout.Deck, line: Vector2, along: Vector2) -> Vector2:
	var low := INF
	var high := -INF
	for i in deck.outline.size():
		var a := deck.outline[i]
		var b := deck.outline[(i + 1) % deck.outline.size()]
		var hit: Variant = Geometry2D.segment_intersects_segment(
			line - along * 100.0, line + along * 100.0, a, b
		)
		if hit != null:
			var t: float = (hit as Vector2 - line).dot(along)
			low = minf(low, t)
			high = maxf(high, t)
	return Vector2(low, high)


## Belki pod deskami i zastrzały, które schodzą się pod środkiem.
func _build_frame(deck: SkyLayout.Deck, wood: PlankMesh, across: Vector2) -> void:
	var middle := Vector2(deck.at.x, deck.at.z)
	var along := across.orthogonal()
	var low := deck.at.y - THICK - 0.25
	var is_pier := deck.outline.size() == 4
	for i in range(-2, 3):
		var line := middle + along * i * deck.radius * 0.38
		var span := _span(deck, line, across)
		if span.x < span.y:
			wood.beam(
				&"timber",
				_flat(line + across * span.x, low),
				_flat(line + across * span.y, low),
				0.45,
				0.5
			)
	var root := deck.at + Vector3.DOWN * (deck.radius * 0.34 + 1.0)
	var count := deck.outline.size()
	for i in count:
		var a := deck.outline[i]
		var b := deck.outline[(i + 1) % count]
		wood.beam(&"timber", _flat(a, low + 0.1), _flat(b, low + 0.1), 0.4, 0.55)
		if not is_pier and i % 2 == 0:
			wood.beam(&"timber", _flat(a.lerp(middle, 0.08), low), root, 0.32, 0.32)
	if not is_pier:
		wood.beam(&"timber", root + Vector3.DOWN * 0.9, deck.at + Vector3.DOWN * 0.3, 0.9, 0.9)


## Słupki z liną dookoła platformy, z przerwami na schody, mosty i pomosty.
func _build_rail(deck: SkyLayout.Deck, wood: PlankMesh) -> void:
	var count := deck.outline.size()
	var lamp := 0
	for i in count:
		var a := deck.outline[i]
		var b := deck.outline[(i + 1) % count]
		var parts := maxi(1, roundi(a.distance_to(b) / POST_GAP))
		for k in parts:
			var from := a.lerp(b, float(k) / parts)
			var to := a.lerp(b, float(k + 1) / parts)
			if _is_open(deck, (from + to) / 2, from.distance_to(to) / 2):
				continue
			lamp += 1
			_fence(wood, _flat(from, deck.at.y), _flat(to, deck.at.y), lamp % 5 == 0)


func _fence(wood: PlankMesh, from: Vector3, to: Vector3, has_lamp: bool) -> void:
	var tall := RAIL + _rng.randf_range(0.0, 0.18)
	for foot: Vector3 in [from, to]:
		wood.beam(&"timber", foot + Vector3.DOWN * 0.3, foot + Vector3.UP * tall, 0.16, 0.16)
	wood.rope(from + Vector3.UP * RAIL, to + Vector3.UP * RAIL, 0.1, 0.07, 2)
	wood.rope(from + Vector3.UP * 0.5, to + Vector3.UP * 0.5, 0.08, 0.06, 2)
	if has_lamp:
		wood.beam(&"timber", from + Vector3.UP * tall, from + Vector3.UP * 2.1, 0.1, 0.1)
		wood.box(&"flame", from + Vector3.UP * 2.25, Basis.from_scale(Vector3(0.26, 0.34, 0.26)))
	var way := to - from
	var box := BoxShape3D.new()
	box.size = Vector3(0.16, RAIL, way.length())
	var turn := Basis.looking_at(way.normalized())
	_add_shape(box, Transform3D(turn, (from + to) / 2 + Vector3.UP * RAIL / 2))


## Czy w tym miejscu ma być przejście. Pomosty są otwarte z trzech stron, żeby smok się zmieścił.
func _is_open(deck: SkyLayout.Deck, spot: Vector2, half: float) -> bool:
	if deck.outline.size() == 4:
		return true
	for other: SkyLayout.Deck in _layout.decks.values():
		if other != deck and other.contains(spot, -half * 0.6) and other.at.y == deck.at.y:
			return true
	for opening in _layout.openings:
		if spot.distance_to(opening) < half + 0.7:
			return true
	for link in _layout.links:
		if link.is_seam or (link.one != deck and link.two != deck):
			continue
		var place := link.measure(spot)
		if place.x > -0.3 and place.x < 1.3 and place.y < link.width / 2 + half * 0.75:
			return true
	return false


func _build_link(link: SkyLayout.Link) -> void:
	var wood := PlankMesh.new("%s %s" % [link.one.id, link.two.id])
	var boards := _boards(link.two)
	var way := link.end - link.start
	var flat := (way * Vector3(1, 0, 1)).normalized()
	var side := flat.cross(Vector3.UP) * link.width / 2
	var run := Vector2(way.x, way.z).length()
	var count := roundi(run / (0.42 if link.is_stairs else 0.5))
	for i in count:
		var spot := link.start + way * ((i + 0.5) / count)
		var deep := run / count * (1.12 if link.is_stairs else 0.86)
		var tilt := flat.rotated(Vector3.UP, _rng.randf_range(-0.04, 0.04))
		var edges := Basis(side * 2.0, Vector3.UP * 0.12, tilt * deep)
		wood.box(boards, spot + Vector3.DOWN * 0.07, edges)
	for hand: float in [-1.0, 1.0]:
		var low := link.start + side * hand
		var high := link.end + side * hand
		var drop := Vector3.DOWN * 0.35
		if link.is_stairs:
			wood.beam(&"timber", low + drop, high + drop, 0.22, 0.45)
		else:
			wood.rope(low + drop * 0.5, high + drop * 0.5, 0.25, 0.14, 6)
		var posts := roundi(run / 2.4)
		for i in posts:
			var from := low.lerp(high, float(i) / posts)
			var to := low.lerp(high, float(i + 1) / posts)
			for foot: Vector3 in [from, to]:
				wood.beam(
					&"timber", foot + Vector3.DOWN * 0.2, foot + Vector3.UP * 1.05, 0.12, 0.12
				)
			wood.rope(from + Vector3.UP * RAIL, to + Vector3.UP * RAIL, 0.1, 0.07, 2)
			wood.rope(from + Vector3.UP * 0.5, to + Vector3.UP * 0.5, 0.08, 0.05, 2)
		_add_ramp(low, high, 0.16, RAIL, RAIL)
	_add_view(wood)
	_add_ramp(link.start - flat * 0.3, link.end + flat * 0.3, link.width, 0.5, 0.0)


## Pochyła płyta, której wierzch leży top metrów nad linią od from do to.
func _add_ramp(from: Vector3, to: Vector3, width: float, thick: float, top: float) -> void:
	var way := to - from
	var turn := Basis.looking_at(way.normalized())
	var box := BoxShape3D.new()
	box.size = Vector3(width, thick, way.length())
	_add_shape(box, Transform3D(turn, (from + to) / 2 + turn.y * (top - thick / 2)))


func _add_view(wood: PlankMesh, sight: float = 0.0) -> MeshInstance3D:
	var view := wood.build()
	view.visibility_range_end = sight
	var root := Node3D.new()
	root.add_child(view)
	_body.add_child(root)
	Prop.paint_model(root, Color.WHITE)
	return view


## Maluje znak na deskach. Jest w materiale, więc nie migocze i nie dodaje trójkątów.
func _paint_mark(deck: SkyLayout.Deck, boards: StringName, view: MeshInstance3D) -> void:
	if not MARKS.has(boards):
		return
	var is_pier := deck.outline.size() == 4
	var room := PIER_MARK if is_pier else Vector2.ONE * (deck.radius * 2.0 + 2.0)
	for i in view.mesh.get_surface_count():
		if view.mesh.surface_get_material(i).resource_name != boards:
			continue
		var plain: StandardMaterial3D = view.get_surface_override_material(i)
		var paint := ShaderMaterial.new()
		paint.shader = MARK
		paint.set_shader_parameter(&"boards", plain.albedo_texture)
		paint.set_shader_parameter(&"mark", MARKS[boards])
		paint.set_shader_parameter(&"corner", Vector2(deck.at.x, deck.at.z) - room / 2)
		paint.set_shader_parameter(&"size", room)
		view.set_surface_override_material(i, paint)


func _add_shape(shape: Shape3D, place: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	_body.add_child(node)


func _flat(spot: Vector2, height: float) -> Vector3:
	return Vector3(spot.x, height, spot.y)
