class_name SeaChart
extends RefCounted
## Mapa morska: wie, gdzie duży statek się zmieści, i wyznacza drogę dookoła wysp.
## Liczy ją z kształtu wysp, więc działa w każdym wylosowanym świecie.

const CELL := 20.0
const REACH := 1360.0  # tyle metrów od środka świata sięga mapa
const DRAUGHT := 2.4  # tyle wody potrzebuje statek
const FLOE_ROOM := 20.0  # tyle od kry musi płynąć środek statku
const DOCK_ROOM := 34.0  # przy pomostach pływają łódki

var _grid := AStarGrid2D.new()


func _init(sea: Sea, docks: Array, islands: Array) -> void:
	var half := int(REACH / CELL)
	_grid.region = Rect2i(-half, -half, half * 2 + 1, half * 2 + 1)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(-half, half + 1):
		for z in range(-half, half + 1):
			var spot := Vector3(x, 0, z) * CELL
			if sea.depth(spot) < DRAUGHT:
				# Mielizna zajmuje też sąsiednie pola, żeby statek jej nie zahaczył bokiem.
				_grid.fill_solid_region(Rect2i(x - 1, z - 1, 3, 3).intersection(_grid.region))
	for dock: Dock in docks:
		var tip := dock.to_global(Vector3(0, 0, -Dock.LENGTH))
		var size := int(DOCK_ROOM / CELL)
		var from := _cell(tip) - Vector2i.ONE * size
		var area := Rect2i(from, Vector2i.ONE * (size * 2 + 1))
		_grid.fill_solid_region(area.intersection(_grid.region))
	for isle: Island in islands:
		for floe in isle.icebergs:
			_block(isle.global_position + Vector3(floe.x, 0, floe.z), floe.y + FLOE_ROOM)
	_close_pools()


## Zostawia tylko wody połączone z pełnym morzem, bez zamkniętych zatoczek.
func _close_pools() -> void:
	var region := _grid.region
	var queue: Array[Vector2i] = [region.position]
	var seen: Dictionary[Vector2i, bool] = {region.position: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if region.has_point(next) and not seen.has(next) and not _grid.is_point_solid(next):
				seen[next] = true
				queue.append(next)
	for x in range(region.position.x, region.end.x):
		for z in range(region.position.y, region.end.y):
			if not seen.has(Vector2i(x, z)):
				_grid.set_point_solid(Vector2i(x, z))


func _block(spot: Vector3, radius: float) -> void:
	var size := ceili(radius / CELL)
	for x in range(-size, size + 1):
		for z in range(-size, size + 1):
			var cell := _cell(spot) + Vector2i(x, z)
			if _grid.is_in_boundsv(cell) and _spot(cell).distance_to(spot) < radius:
				_grid.set_point_solid(cell)


func is_open(spot: Vector3) -> bool:
	return _grid.is_in_boundsv(_cell(spot)) and not _grid.is_point_solid(_cell(spot))


## Najbliższe miejsce z głęboką wodą.
func open_spot(spot: Vector3) -> Vector3:
	var middle := _cell(spot)
	var best := Vector3.INF
	var best_gap := INF
	for ring in 40:
		if best != Vector3.INF and ring * CELL > best_gap:
			break
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var here := _spot(middle + Vector2i(x, z))
				var gap := here.distance_to(spot * Vector3(1, 0, 1))
				if gap < best_gap and is_open(here):
					best = here
					best_gap = gap
	return best


## Kolejne punkty drogi, bez punktu startu. Prosta droga ma tylko jeden.
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start := open_spot(from)
	var goal := open_spot(to)
	var result := PackedVector3Array()
	if start == Vector3.INF or goal == Vector3.INF:
		return result
	var cells := _grid.get_id_path(_cell(start), _cell(goal))
	var here := start
	if not is_open(from):
		result.append(start)
	var i := 0
	while i < cells.size() - 1:
		var next := i + 1
		for far in range(cells.size() - 1, i, -1):
			if is_clear(here, _spot(cells[far])):
				next = far
				break
		i = next
		here = _spot(cells[i])
		result.append(here)
	return result


## Czy między punktami jest wszędzie głęboko.
func is_clear(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(ceili(from.distance_to(to) / (CELL * 0.4)), 1)
	for i in steps + 1:
		if not is_open(from.lerp(to, float(i) / steps)):
			return false
	return true


func _cell(spot: Vector3) -> Vector2i:
	return Vector2i(roundi(spot.x / CELL), roundi(spot.z / CELL))


func _spot(cell: Vector2i) -> Vector3:
	return Vector3(cell.x, 0, cell.y) * CELL
