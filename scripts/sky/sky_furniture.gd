class_name SkyFurniture
extends RefCounted
## Balony, domy i sprzęty miasta. Miejsce to platforma, kąt w stopniach (0 to wschód,
## 90 południe) i odległość od środka platformy.

const MODELS := "res://assets/models/%s.glb"
const PAINTS: Array[Color] = [
	Color("b8453a"), Color("3d7ea6"), Color("d39a33"), Color("5f8f4e"), Color("8a5a9e")
]
## Platforma, wysokość środka czaszy, wielkość, kolor.
const BALLOONS: Array[Array] = [
	[&"market", 30.0, 1.0, Color("c8443a")],
	[&"homes", 28.0, 0.85, Color("dd9a2e")],
	[&"mayor", 36.0, 0.9, Color("3a7fae")],
	[&"tower", 29.0, 0.68, Color("5f9a4a")],
	[&"harbour", 30.0, 0.92, Color("8f55a5")]
]
## Rzecz: rozmiar kolizji i promień, którego nie zajmie nikt inny. Zero: bez kolizji.
const SIZES: Dictionary[StringName, Vector3] = {
	&"skyboathouse": Vector3(4.4, 4.6, 4.9),
	&"skytallhouse": Vector3(4.2, 7.5, 4.0),
	&"skymayor": Vector3(7.8, 8.0, 5.8),
	&"skymill": Vector3(3.0, 9.0, 3.0),
	&"skyfountain": Vector3(3.2, 1.0, 3.2),
	&"skygarden": Vector3(2.6, 0.6, 1.2),
	&"skycrates": Vector3(2.8, 1.2, 1.2),
	&"skycrane": Vector3(1.6, 4.0, 1.6),
	&"skytelescope": Vector3(0.9, 1.4, 0.9),
	&"skybench": Vector3(2.2, 0.5, 0.6),
	&"skyflagpole": Vector3(0.3, 5.0, 0.3),
	&"skyhanging": Vector3.ZERO
}
const THINGS: Array[Array] = [
	[&"market", &"skyfountain", 0.0, 0.0],
	[&"market", &"skyboathouse", 0.0, 14.2],
	[&"market", &"skytallhouse", 128.0, 14.4],
	[&"market", &"skyboathouse", 160.0, 14.0],
	[&"market", &"skytallhouse", 236.0, 14.4],
	[&"market", &"skyboathouse", 316.0, 14.2],
	[&"market", &"skygarden", 338.0, 16.6],
	[&"market", &"skygarden", 22.0, 16.6],
	[&"market", &"skybench", 330.0, 6.0],
	[&"market", &"skybench", 150.0, 6.0],
	[&"market", &"skybench", 240.0, 6.0],
	[&"market", &"skyflagpole", 144.0, 17.6],
	[&"market", &"skyflagpole", 64.0, 17.4],
	[&"market", &"skycrates", 256.0, 16.4],
	[&"market", &"skyhanging", 340.0, 9.5],
	[&"market", &"skyhanging", 165.0, 9.5],
	[&"homes", &"skytallhouse", 95.0, 9.2],
	[&"homes", &"skyboathouse", 165.0, 9.0],
	[&"homes", &"skytallhouse", 235.0, 9.2],
	[&"homes", &"skyboathouse", 300.0, 9.0],
	[&"homes", &"skygarden", 60.0, 10.8],
	[&"homes", &"skygarden", 0.0, 0.0],
	[&"homes", &"skybench", 130.0, 3.4],
	[&"homes", &"skyflagpole", 200.0, 12.2],
	[&"homes", &"skyhanging", 90.0, 6.0],
	[&"mayor", &"skymayor", 270.0, 7.0],
	[&"mayor", &"skytelescope", 180.0, 11.5],
	[&"mayor", &"skybench", 160.0, 9.5],
	[&"mayor", &"skygarden", 215.0, 11.2],
	[&"mayor", &"skygarden", 325.0, 11.2],
	[&"mayor", &"skyflagpole", 122.0, 12.6],
	[&"mayor", &"skyflagpole", 76.0, 12.6],
	[&"tower", &"skymill", 25.0, 2.6],
	[&"harbour", &"skycrane", 62.0, 11.5],
	[&"harbour", &"skycrane", 118.0, 11.5],
	[&"harbour", &"skycrates", 145.0, 11.0],
	[&"harbour", &"skycrates", 300.0, 11.0],
	[&"harbour", &"skyflagpole", 45.0, 13.0],
	[&"harbour", &"skyflagpole", 135.0, 13.0],
	[&"harbour", &"skybench", 330.0, 8.0]
]
const SHOP: Array = [&"market", 45.0, 12.5]
const ROPE_THICK := 0.16
## Miech każdego balonu: kąt i odległość od środka platformy.
const BELLOWS: Dictionary[StringName, Vector2] = {
	&"market": Vector2(200, 8.0),
	&"homes": Vector2(45, 5.0),
	&"mayor": Vector2(345, 7.0),
	&"tower": Vector2(290, 5.0),
	&"harbour": Vector2(110, 5.0)
}
const MAYOR: Array = [&"mayor", 60.0, 4.0]

## Zajęte miejsca względem rynku: x i y to miejsce, z to promień.
var blocks: Array[Vector3] = []

var _city: SkyCity


func _init(city: SkyCity) -> void:
	_city = city


func build(day: DayCycle) -> void:
	for data in BALLOONS:
		_hang_balloon(_city.layout.decks[data[0]], data[1], data[2], data[3], day)
	for i in THINGS.size():
		var thing := THINGS[i]
		_put(thing[1], place_of(thing[0], thing[2], thing[3]), PAINTS[i % PAINTS.size()])
	for line in _city.layout.zips:
		_city.add_child(SkyZip.new(line))
		for post: Vector3 in [line.start, line.end]:
			_block_post(post + Vector3.DOWN * line.height_of(post))
	for line in _city.layout.lifts:
		_city.add_child(SkyLift.new(line))
		for stand in line.stands:
			block(stand, 1.3)
	var mayor := SkyMayor.new(_city.plight)
	mayor.transform = place_of(MAYOR[0], MAYOR[1], MAYOR[2]).rotated_local(Vector3.UP, PI)
	_city.mayor = mayor
	_city.add_child(mayor)
	block(mayor.position, 1.5)


## Słup liny, o który można się oprzeć.
func _block_post(foot: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 3.0, 0.3)
	_add_shape(box, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 1.5))
	block(foot, 1.3)


## Miejsce na platformie, przodem do jej środka.
func place_of(deck_id: StringName, degrees: float, far: float) -> Transform3D:
	var deck: SkyLayout.Deck = _city.layout.decks[deck_id]
	var turn := deg_to_rad(degrees)
	var way := Vector3(cos(turn), 0, sin(turn))
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), deck.at + way * far)


func block(spot: Vector3, room: float) -> void:
	blocks.append(Vector3(spot.x, spot.z, room))


func _put(id: StringName, place: Transform3D, paint: Color) -> void:
	var view := Prop.view_of(load(MODELS % id), paint)
	view.transform = place
	_city.add_child(view)
	if id == &"skymill":
		var blades := SkyBlades.new()
		blades.add_child(Prop.view_of(load(MODELS % "skyblades"), paint))
		blades.position = Vector3(0, 8.7, -1.75)
		view.add_child(blades)
	var size: Vector3 = SIZES[id]
	if size == Vector3.ZERO:
		return
	var box := BoxShape3D.new()
	box.size = size
	_add_shape(box, place.translated_local(Vector3.UP * size.y / 2))
	block(place.origin, maxf(size.x, size.z) * 0.5 + 0.6)


func _hang_balloon(
	deck: SkyLayout.Deck, up: float, size: float, paint: Color, day: DayCycle
) -> void:
	var balloon := SkyBalloon.create(paint, size)
	balloon.day = day
	balloon.position = deck.at + Vector3.UP * up
	_city.add_child(balloon)
	var spot: Vector2 = BELLOWS[deck.id]
	var bellows := SkyBellows.new(_city.plight, balloon, deck.id)
	bellows.transform = place_of(deck.id, spot.x, spot.y)
	_city.plight.bellows.append(bellows)
	_city.add_child(bellows)
	block(bellows.position, 1.4)
	var ball := SphereShape3D.new()
	ball.radius = SkyBalloon.RADIUS * size
	_add_shape(ball, Transform3D(Basis.IDENTITY, balloon.position))
	# Liny od słupków do obręczy, na której wisi platforma.
	var ropes := PlankMesh.new("ropes " + deck.id)
	var ring := SkyBalloon.RADIUS * size
	for i in range(0, deck.outline.size(), 2):
		var foot := Vector3(deck.outline[i].x, deck.at.y, deck.outline[i].y)
		var way := (foot - deck.at).normalized()
		var top := balloon.position + way * ring * 0.93 + Vector3.DOWN * ring * 0.4
		ropes.rope(foot, top, 0.5, ROPE_THICK, 4)
	var view := ropes.build()
	var root := Node3D.new()
	root.add_child(view)
	_city.add_child(root)
	Prop.paint_model(root, Color.WHITE)
	view.visibility_range_end = 420.0


func _add_shape(shape: Shape3D, place: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	_city.add_child(node)
