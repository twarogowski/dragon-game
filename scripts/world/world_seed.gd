class_name WorldSeed
extends RefCounted
## Losuje świat z jednej liczby: ta sama liczba zawsze daje te same wyspy.
## Równina (start lub wioska) zostaje na miejscu, a losują się góry, brzeg, rzeki i lawa.

const PEAK_TRIES := 60
const SPOT_TRIES := 500
const SPRING_DISTANCE := 53.0  # metrów od szczytu
## Jak daleko od środka wyspy może stać góra, jako część promienia lądu.
const PEAK_REACH := 0.7


## Czyta --seed=... z linii poleceń: liczba, dowolne słowo albo „losowy”. Bez opcji zwraca fallback.
static func from_command_line(fallback: int) -> int:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			return from_text(argument.trim_prefix("--seed="))
	return fallback


static func from_text(text: String) -> int:
	if text == "losowy":
		return randi_range(1, 999999)
	return absi(text.to_int()) if text.is_valid_int() else text.hash() % 999999 + 1


## Wywołaj, zanim wyspy się zbudują. Zero zostawia świat ułożony ręcznie.
static func apply(world: Node3D, number: int) -> void:
	if number == 0:
		return
	for isle: Island in world.get_children().filter(func(n: Node) -> bool: return n is Island):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d %s" % [number, isle.name])
		var old := isle.shape
		isle.shape = make_shape(old, rng)
		isle.shape.id = "seed %d %s" % [number, isle.name]
		isle.measure()
		if not isle.lava.is_empty():
			var mouth := isle.lava[isle.lava.size() - 1]
			isle.shape.black_beach = Vector3(mouth.x, mouth.y, old.black_beach.z)
		_move_with_peaks(world, isle, old)
		_move_to_free_spots(world, isle, rng)


## Nowy kształt o charakterze starego: tyle samo gór podobnej wielkości, ale gdzie indziej.
static func make_shape(old: IslandShape, rng: RandomNumberGenerator) -> IslandShape:
	var shape: IslandShape = old.duplicate()
	shape.noise_seed = rng.randi_range(1, 1000000)
	shape.radius = old.radius * rng.randf_range(0.94, 1.04)
	shape.meadow.z = old.meadow.z * rng.randf_range(0.85, 1.4)
	shape.peaks = _make_peaks(old, shape.radius, rng)
	var main := Vector2(shape.peaks[0].x, shape.peaks[0].y)
	var outside := main.normalized()
	if old.river_start != Vector2.ZERO:
		shape.river_start = _find_spring(shape, main, rng)
	if old.lava_start != Vector2.ZERO:
		var rim := old.crater_radius * 1.35
		shape.lava_start = main + outside.rotated(rng.randf_range(-0.5, 0.5)) * rim
	return shape


## Źródło na zboczu największej góry, jak najdalej od brzegu, żeby rzeka była długa.
static func _find_spring(shape: IslandShape, main: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var meadow := Vector2(shape.meadow.x, shape.meadow.y)
	var best := main + main.normalized() * SPRING_DISTANCE
	for attempt in 12:
		var spot := main + Vector2.from_angle(rng.randf() * TAU) * SPRING_DISTANCE
		if spot.distance_to(meadow) > shape.meadow.w * 1.15 and spot.length() < best.length():
			best = spot
	return best


static func _make_peaks(
	old: IslandShape, radius: float, rng: RandomNumberGenerator
) -> Array[Vector4]:
	var meadow := Vector2(old.meadow.x, old.meadow.y)
	var room := 1.0  # gdy góry się nie mieszczą, próbuje ciaśniej
	while true:
		var peaks: Array[Vector4] = []
		for peak in old.peaks:
			var wide := peak.w * rng.randf_range(0.9, 1.08)
			for attempt in PEAK_TRIES:
				var far := radius * PEAK_REACH * sqrt(rng.randf_range(0.1, 1.0))
				var spot := Vector2.from_angle(rng.randf() * TAU) * far
				if spot.distance_to(meadow) < old.meadow.w + wide * 0.45:
					continue
				var is_free := func(other: Vector4) -> bool:
					var gap := spot.distance_to(Vector2(other.x, other.y))
					return gap > (wide + other.w) * 0.62 * room
				if peaks.all(is_free):
					var tall := peak.z * rng.randf_range(0.8, 1.25)
					peaks.append(Vector4(spot.x, spot.y, tall, wide))
					break
		if peaks.size() == old.peaks.size():
			return peaks
		room *= 0.95
	return old.peaks


## Co stało na szczycie (znicz, obręcz, wulkan), przenosi się razem z nim.
static func _move_with_peaks(world: Node3D, isle: Island, old: IslandShape) -> void:
	var moves: Dictionary[Node3D, Vector2] = {}
	for node in _on_ground(world):
		var local := node.position - isle.position
		for i in old.peaks.size():
			if Vector2(local.x - old.peaks[i].x, local.z - old.peaks[i].y).length() < 1.0:
				moves[node] = Vector2(isle.shape.peaks[i].x, isle.shape.peaks[i].y)
	for node in moves:
		_put(node, isle, moves[node])


## Budowle i obozy potrzebują płaskiego, suchego miejsca poza rzeką.
static func _move_to_free_spots(world: Node3D, isle: Island, rng: RandomNumberGenerator) -> void:
	var taken: Array[Vector3] = []  # x i y to miejsce, z to promień
	for node in _on_ground(world):
		if node.has_meta("room") and isle.contains_local(node.position - isle.position):
			var room: float = node.get_meta("room")
			var spot := find_spot(isle, room, taken, rng)
			taken.append(Vector3(spot.x, spot.y, room))
			_put(node, isle, spot)
	for node in world.get_children():
		var village := node as Village
		if village and village.island == isle and village.center != Vector2.ZERO:
			village.center = find_spot(isle, village.radius, taken, rng)
			taken.append(Vector3(village.center.x, village.center.y, village.radius))


## Najpłaskszy z wylosowanych kawałków suchego lądu o podanym promieniu.
static func find_spot(
	isle: Island, room: float, taken: Array[Vector3], rng: RandomNumberGenerator
) -> Vector2:
	var best := Vector2(isle.shape.meadow.x, isle.shape.meadow.y)
	var best_slope := INF
	var meadow := best
	for attempt in SPOT_TRIES:
		var far := isle.shape.radius * 0.85 * sqrt(rng.randf())
		var spot := Vector2.from_angle(rng.randf() * TAU) * far
		if spot.distance_to(meadow) < isle.shape.meadow.w * 0.9 + room:
			continue
		if isle.shape.is_summit(spot.x, spot.y) or isle.distance_to_flow(spot) < room + 6.0:
			continue
		var is_free := func(other: Vector3) -> bool:
			return spot.distance_to(Vector2(other.x, other.y)) > room + other.z + 6.0
		if not taken.all(is_free):
			continue
		var low := INF
		var high := -INF
		for i in 9:
			var edge := spot + (Vector2.from_angle(i * TAU / 8) * room if i < 8 else Vector2.ZERO)
			var ground := isle.local_height(edge.x, edge.y)
			low = minf(low, ground)
			high = maxf(high, ground)
		if low > 1.5 and high - low < best_slope:
			best_slope = high - low
			best = spot
	return best


static func _on_ground(world: Node3D) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for node in world.get_children():
		if node is Node3D and node.is_in_group("on_ground"):
			found.append(node)
	return found


static func _put(node: Node3D, isle: Island, spot: Vector2) -> void:
	node.position.x = isle.position.x + spot.x
	node.position.z = isle.position.z + spot.y
