class_name DockSites
extends RefCounted
## Szuka na każdej wyspie brzegu na pomost: łagodnej plaży z głęboką wodą tuż obok.
## Niczego nie losuje, więc w tym samym świecie pomosty są zawsze tam samo.

const COLORS: Dictionary[StringName, Color] = {
	&"Island": Color("c8443a"),
	&"VolcanoIsland": Color("e8792b"),
	&"IceIsland": Color("3d7ea6"),
	&"AutumnIsland": Color("c79a2e"),
	&"JungleIsland": Color("3f9a5a"),
	&"SwampIsland": Color("7d5aa8"),
}
const DIRECTIONS := 180
const ROOM := 9.0


## Wywołaj po ustawieniu portali, a zanim zbudują się wyspy.
static func place(world: Node3D) -> Array[Dock]:
	var docks: Array[Dock] = []
	for isle: Island in world.get_children().filter(func(n: Node) -> bool: return n is Island):
		if not COLORS.has(isle.name) or isle.shape == null:
			continue
		isle.measure()
		var taken := PortalSites.taken(world, isle)
		var site := Vector3.INF
		for slack: float in [1.0, 2.0, 4.0]:
			site = find(isle, taken, slack)
			if site != Vector3.INF:
				break
		if site == Vector3.INF:
			push_warning("Brak miejsca na pomost: %s" % isle.name)
			continue
		var dock := Dock.new()
		dock.name = "Dock" + String(isle.name)
		dock.cloth = COLORS[isle.name]
		dock.position = isle.position + Vector3(site.x, 0, site.y)
		dock.rotation.y = site.z
		world.add_child(dock)
		dock.launch(world)
		docks.append(dock)
	return docks


## Początek pomostu na mapie wyspy (x, y) i jego obrót (z) albo Vector3.INF.
static func find(isle: Island, taken: Array[Vector3], slack := 1.0) -> Vector3:
	var meadow := Vector2(isle.shape.meadow.x, isle.shape.meadow.y)
	var best := Vector3.INF
	var best_cost := INF
	for i in DIRECTIONS:
		var out := Vector2.from_angle(i * TAU / DIRECTIONS)
		var far := Island.SIZE * 0.48
		while far > 20.0 and isle.local_height(out.x * far, out.y * far) < 0.35:
			far -= 1.0
		var shore := out * far
		var cost := _cost(isle, shore, out, taken, slack) + shore.distance_to(meadow) * 0.03
		if cost < best_cost:
			best_cost = cost
			best = Vector3(shore.x, shore.y, atan2(-out.x, -out.y))
	return best


static func _cost(
	isle: Island, shore: Vector2, out: Vector2, taken: Array[Vector3], slack: float
) -> float:
	var side := out.orthogonal()
	var beach := shore - out * 8.0
	var top := isle.local_height(beach.x, beach.y)
	if top > 2.6 * slack or top < 0.35:
		return INF
	if isle.distance_to_flow(shore) < 16.0 or isle.distance_to_flow(shore + out * 14.0) < 12.0:
		return INF
	for other in taken:
		if shore.distance_to(Vector2(other.x, other.y)) < ROOM + other.z:
			return INF
	# Przy burtach i dalej w morzu musi być głęboko, a wody nie może zasłaniać cypel.
	for step: Vector3 in [
		Vector3(8, -5, 0.9),
		Vector3(8, 5, 0.9),
		Vector3(15, -5, 1.4),
		Vector3(15, 5, 1.4),
		Vector3(30, -12, 2.0),
		Vector3(30, 0, 2.0),
		Vector3(30, 12, 2.0),
		Vector3(55, 0, 2.5)
	]:
		var at := shore + out * step.x + side * step.y
		if isle.local_height(at.x, at.y) > -step.z / slack:
			return INF
	return top


## Na plaży przy pomoście nic nie rośnie. Trzecia liczba to promień.
static func clearing(dock: Dock) -> Vector3:
	return Vector3(dock.position.x, dock.position.z, 8.0)
