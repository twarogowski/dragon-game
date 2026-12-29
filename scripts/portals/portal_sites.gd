class_name PortalSites
extends RefCounted
## Szuka na wyspie miejsca na krąg: równego, suchego i z wolnym dolotem z obu stron.
## Niczego nie losuje, tylko sprawdza miejsca po kolei od równiny wyspy na zewnątrz.
## Dlatego ten sam świat ma portale zawsze tam samo, a cała reszta zostaje na swoim miejscu.

const STYLES := {
	&"Island": "meadow",
	&"VolcanoIsland": "volcano",
	&"IceIsland": "ice",
	&"AutumnIsland": "autumn",
	&"JungleIsland": "jungle",
	&"SwampIsland": "swamp",
}
const TRIES := 1500
const SPACING := 4.0
const WIDTH := 9.0  # tyle w bok od środka zajmuje krąg z ozdobami
const RUNWAY := 45.0  # wolny dolot z każdej strony
const LANE := 7.0  # pół szerokości dolotu
const HIGHEST_BUMP := 3.0  # o tyle ziemia na dolocie może być wyżej niż próg
const ROOM := 17.0
const FENCE := 11.0  # palisada i pola stoją dalej niż domy wioski
const CITY_PLACE := Vector3(6, -9.97, 69.5)


## Wywołaj po ułożeniu świata, a zanim zbudują się wyspy. Zwraca nowe portale.
static func place(world: Node3D) -> Array[Portal]:
	var portals: Array[Portal] = []
	for isle: Island in world.get_children().filter(func(n: Node) -> bool: return n is Island):
		if not STYLES.has(isle.name) or isle.shape == null:
			continue
		isle.measure()
		var occupied := taken(world, isle)
		var site := Vector3.INF
		for slack: float in [1.0, 1.7, 3.0]:  # na górzystej wyspie godzi się na gorsze miejsce
			site = find(isle, occupied, slack)
			if site != Vector3.INF:
				break
		if site == Vector3.INF:
			push_warning("Brak miejsca na portal: %s" % isle.name)
			continue
		var portal := Portal.new()
		portal.style = load("res://resources/portals/%s.tres" % STYLES[isle.name])
		portal.name = "Portal" + String(isle.name)
		portal.rotation.y = site.z
		portal.set_meta("room", ROOM)
		var spot := Vector2(site.x, site.y)
		portal.position = Vector3(spot.x, _top(isle, spot, site.z) + 0.03, spot.y) + isle.position
		var stones := StaticBody3D.new()
		stones.collision_mask = 0
		portal.build_walls(stones, Transform3D.IDENTITY)
		portal.add_child(stones)
		world.add_child(portal)
		portals.append(portal)
	var city := world.get_node_or_null("SkyCity") as SkyCity
	if city:
		portals.append(_in_city(city))
	return portals


## Krąg miasta stoi na własnym placyku i płynie razem z nim. Wylatuje się z niego na zewnątrz.
static func _in_city(city: SkyCity) -> Portal:
	var portal := Portal.new()
	portal.style = load("res://resources/portals/sky.tres")
	portal.name = "PortalSkyCity"
	portal.position = CITY_PLACE
	portal.rotation.y = PI
	# Zdjęcie z zewnątrz, bo przed kręgiem jest samo niebo, a miasto stoi za nim.
	portal.photo_eye = Transform3D(Basis.IDENTITY, Vector3(-34, 30, -62)).looking_at(
		Vector3(0, 9, 62)
	)
	portal.build_walls(city, portal.transform)  # miasto jest ruchome, więc to jego bryła
	city.add_child(portal)
	return portal


## Miejsce na mapie wyspy (x, y) i obrót portalu (z) albo Vector3.INF.
static func find(isle: Island, taken: Array[Vector3], slack := 1.0) -> Vector3:
	var meadow := Vector2(isle.shape.meadow.x, isle.shape.meadow.y)
	var best := Vector3.INF
	var best_cost := INF
	for i in TRIES:
		# Spirala, która równo pokrywa mapę.
		var spot := meadow + Vector2.from_angle(i * 2.39996) * SPACING * sqrt(i)
		var far := spot.distance_to(meadow)
		if far * 0.02 > best_cost:
			break  # dalej może być już tylko gorzej
		var height := isle.local_height(spot.x, spot.y)
		if not isle.contains_local(Vector3(spot.x, 0, spot.y)) or height < 1.6 or height > 24.0:
			continue
		if far < isle.shape.meadow.w * 0.8 or isle.shape.is_summit(spot.x, spot.y):
			continue
		if not _is_free(spot, ROOM, taken) or isle.distance_to_flow(spot) < ROOM:
			continue
		for turn in 16:
			var angle := turn * TAU / 16
			var cost := _cost(isle, spot, angle, taken, slack)
			var front := Vector2(-sin(angle), -cos(angle))
			cost += far * 0.02 - front.dot((meadow - spot).normalized()) * 0.4 + 0.4
			if cost < best_cost:
				best_cost = cost
				best = Vector3(spot.x, spot.y, angle)
	return best


## Im mniej, tym równiej. INF oznacza, że krąg się tu nie zmieści.
static func _cost(
	isle: Island, spot: Vector2, angle: float, taken: Array[Vector3], slack: float
) -> float:
	var side := Vector2(cos(angle), -sin(angle))
	var ahead := Vector2(-sin(angle), -cos(angle))
	var low := INF
	var high := -INF
	for step: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for deep: float in [-3.0, 3.0]:
			var at := spot + side * step * WIDTH + ahead * deep
			var ground := isle.local_height(at.x, at.y)
			low = minf(low, ground)
			high = maxf(high, ground)
	if high - low > 1.5 * slack or low < 1.0:
		return INF
	for k in range(1, 4):
		for way: float in [-1.0, 1.0]:
			var middle := spot + ahead * way * RUNWAY / sqrt(slack) * k / 3.0
			if not _is_free(middle, LANE, taken):
				return INF
			for edge: float in [-LANE, 0.0, LANE]:
				var at := middle + side * edge
				if isle.local_height(at.x, at.y) > high + HIGHEST_BUMP * slack:
					return INF
	return high - low


static func _top(isle: Island, spot: Vector2, angle: float) -> float:
	var side := Vector2(cos(angle), -sin(angle))
	var top := -INF
	for step: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		var at := spot + side * step * WIDTH
		top = maxf(top, isle.local_height(at.x, at.y))
	return top


static func _is_free(spot: Vector2, room: float, taken: Array[Vector3]) -> bool:
	return taken.all(
		func(other: Vector3) -> bool:
			return spot.distance_to(Vector2(other.x, other.y)) > room + other.z
	)


## Wszystko, co już stoi na wyspie: x i y to miejsce, z to promień.
static func taken(world: Node3D, isle: Island) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for node in world.get_children():
		var village := node as Village
		if village:
			if village.island == isle:
				var middle := village.center
				if middle == Vector2.ZERO:
					middle = Vector2(isle.shape.meadow.x, isle.shape.meadow.y)
				found.append(Vector3(middle.x, middle.y, village.radius + FENCE))
			continue
		var thing := node as Node3D
		if thing == null or thing is Island or thing is SkyCity or thing is Dungeon:
			continue
		var local := thing.position - isle.position
		if isle.contains_local(local):
			found.append(Vector3(local.x, local.z, thing.get_meta("room", 7.0)))
	return found


## Kręgi bez lasu: sam portal i pas dolotu z obu stron. Trzecia liczba to promień.
static func clearings(portal: Portal) -> Array[Vector3]:
	var gaps: Array[Vector3] = [Vector3(portal.position.x, portal.position.z, 14.0)]
	for far: float in [-40.0, -27.0, -14.0, 14.0, 27.0, 40.0]:
		var spot := portal.position + portal.basis.z * far
		gaps.append(Vector3(spot.x, spot.z, 10.0))
	return gaps
