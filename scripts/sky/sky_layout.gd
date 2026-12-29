class_name SkyLayout
extends RefCounted
## Plan powietrznego miasta: platformy, schody i mosty. Wszystko względem środka rynku.
## Platformy nie wiszą jedna nad drugą, więc każde miejsce na mapie ma jedną wysokość.

const EDGE := 0.7  # tyle od brzegu trzymają się mieszkańcy
const DOORSTEP := 1.4  # stąd wchodzi się na schody
const VOID := -1000.0


## Drewniana platforma o wypukłym obrysie.
class Deck:
	var id: StringName
	var at: Vector3
	var radius: float
	var outline: PackedVector2Array  # x i z względem rynku
	## Kierunek desek, w radianach.
	var grain: float

	func contains(point: Vector2, inset: float = 0.0) -> bool:
		for i in outline.size():
			var a := outline[i]
			var side := (outline[(i + 1) % outline.size()] - a).normalized()
			if side.cross(point - a) < inset:
				return false
		return true


## Schody albo most od platformy do platformy.
class Link:
	var one: Deck
	var two: Deck
	var start: Vector3
	var end: Vector3
	var width: float
	var is_stairs: bool
	## Pomost leży równo przy platformie, więc nie potrzebuje własnych desek.
	var is_seam: bool = false

	## x: gdzie na długości, od 0 do 1; y: ile metrów od osi.
	func measure(point: Vector2) -> Vector2:
		var from := Vector2(start.x, start.z)
		var way := Vector2(end.x, end.z) - from
		var t := (point - from).dot(way) / way.length_squared()
		return Vector2(t, absf(way.normalized().cross(point - from)))

	## slack: tyle metrów za każdym końcem też się liczy.
	func has(point: Vector2, inset: float = 0.0, slack: float = 0.0) -> bool:
		var place := measure(point)
		var more := slack / Vector2(end.x - start.x, end.z - start.z).length()
		return place.x >= -more and place.x <= 1.0 + more and place.y <= width / 2 - inset

	func height(point: Vector2) -> float:
		return lerpf(start.y, end.y, clampf(measure(point).x, 0.0, 1.0))


var decks: Dictionary[StringName, Deck] = {}
var links: Array[Link] = []


func _init() -> void:
	_round(&"market", Vector3(0, 0, 0), 19.0, 0.2)
	_round(&"homes", Vector3(-38, 1.5, -10), 13.5, 1.1)
	_round(&"mayor", Vector3(7, 10.5, -47), 14.0, -0.3)
	_round(&"tower", Vector3(39, 15, -36), 8.0, 0.7)
	_round(&"harbour", Vector3(6, -10, 49), 14.5, 0.1)
	_pier(&"pier_west", Vector3(-19, -10, 55), Vector2(28, 13))
	_pier(&"pier_east", Vector3(31, -10, 55), Vector2(28, 13))
	_pier(&"gate", Vector3(6, -10, 70.5), Vector2(20, 15))
	_link(&"market", &"homes", 2.6, false)
	_link(&"market", &"mayor", 3.4, true)
	_link(&"mayor", &"tower", 2.6, true)
	_link(&"market", &"harbour", 3.4, true)
	_seam(&"harbour", &"pier_west", Vector3(-6, -10, 53), Vector3(-10, -10, 55))
	_seam(&"harbour", &"gate", Vector3(6, -10, 61), Vector3(6, -10, 65))
	_seam(&"harbour", &"pier_east", Vector3(18, -10, 53), Vector3(22, -10, 55))


## Wysokość desek pod punktem albo VOID, gdy pod nim jest tylko powietrze.
func height_at(point: Vector3, inset: float = 0.0) -> float:
	var flat := Vector2(point.x, point.z)
	var best := VOID
	for deck: Deck in decks.values():
		if deck.contains(flat, inset):
			best = maxf(best, deck.at.y)
	for link in links:
		if link.has(flat, inset, inset * 2.0):
			best = maxf(best, link.height(flat))
	return best


func deck_at(point: Vector3) -> Deck:
	for deck: Deck in decks.values():
		if deck.contains(Vector2(point.x, point.z)):
			return deck
	return null


## Dokąd teraz iść, żeby dojść do celu: prosto albo najpierw do schodów.
func way_to(from: Vector3, goal: Vector3) -> Vector3:
	var target := deck_at(goal)
	if target == null:
		return goal
	var flat := Vector2(from.x, from.z)
	var here := deck_at(from)
	if here == target:
		return goal
	for link in links:
		var t := link.measure(flat).x
		if link.has(flat) and (here == null or (t > 0.02 and t < 0.98)):
			return link.end if _steps(link.two, target) < _steps(link.one, target) else link.start
	if here == null:
		return goal
	for link in links:
		if here != link.one and here != link.two:
			continue
		var there := link.two if here == link.one else link.one
		if _steps(there, target) < _steps(here, target):
			var near := link.start if here == link.one else link.end
			var far := link.end if here == link.one else link.start
			# Najpierw staje na wprost wejścia, bo z ukosa zahaczyłby o krawędź.
			near += ((near - far) * Vector3(1, 0, 1)).normalized() * DOORSTEP
			var gap := Vector2(near.x, near.z).distance_to(flat)
			return far if gap < 0.5 or link.has(flat, EDGE, DOORSTEP) else near
	return goal


## Przez ile mostów i schodów trzeba przejść.
func _steps(from: Deck, to: Deck) -> int:
	var wave: Array[Deck] = [from]
	var seen: Array[Deck] = [from]
	for count in decks.size():
		if to in wave:
			return count
		var next: Array[Deck] = []
		for link in links:
			for pair: Array in [[link.one, link.two], [link.two, link.one]]:
				if pair[0] in wave and pair[1] not in seen:
					next.append(pair[1])
					seen.append(pair[1])
		wave = next
	return 99


## Kąty wierzchołków są nierówne, więc obrys wygląda na zbity z desek, ale zostaje wypukły.
func _round(id: StringName, at: Vector3, radius: float, grain: float) -> void:
	var deck := Deck.new()
	deck.id = id
	deck.at = at
	deck.radius = radius
	deck.grain = grain
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for i in 14:
		var turn := (i + rng.randf_range(-0.22, 0.22)) * TAU / 14
		deck.outline.append(Vector2(at.x, at.z) + Vector2.from_angle(turn) * radius)
	decks[id] = deck


func _pier(id: StringName, at: Vector3, size: Vector2) -> void:
	var deck := Deck.new()
	deck.id = id
	deck.at = at
	deck.radius = size.x / 2
	deck.grain = PI / 2
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		deck.outline.append(Vector2(at.x, at.z) + corner * size / 2)
	decks[id] = deck


## Łączy brzegi dwóch platform najkrótszą drogą.
func _link(one: StringName, two: StringName, width: float, is_stairs: bool) -> void:
	var link := Link.new()
	link.one = decks[one]
	link.two = decks[two]
	link.width = width
	link.is_stairs = is_stairs
	link.start = _edge(link.one, link.two.at)
	link.end = _edge(link.two, link.one.at)
	links.append(link)


func _seam(one: StringName, two: StringName, start: Vector3, end: Vector3) -> void:
	var link := Link.new()
	link.one = decks[one]
	link.two = decks[two]
	link.start = start
	link.end = end
	link.width = 8.0
	link.is_seam = true
	links.append(link)


## Miejsce tuż przed brzegiem platformy, w stronę celu.
func _edge(deck: Deck, goal: Vector3) -> Vector3:
	var way := (goal - deck.at) * Vector3(1, 0, 1)
	way = way.normalized()
	var far := deck.radius
	while not deck.contains(Vector2(deck.at.x + way.x * far, deck.at.z + way.z * far), 0.4):
		far -= 0.1
	return deck.at + way * far
