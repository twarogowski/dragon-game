class_name DungeonPlan
extends RefCounted
## Losowy układ komnat na kratce: prosta droga od wejścia do strażnika i boczne odnogi.
## Komnaty tworzą drzewo, więc zamek na przejściu zamyka całą gałąź za nim. To, co go otwiera,
## zawsze leży poza tą gałęzią i dlatego nikt nie utknie.

enum Kind { START, ROOM, BOSS, PUZZLE, DUO, SECRET }
## Co zamyka przejście do komnaty: zagadka w komnacie przed nim, dźwignia, klucz, ukryta ściana.
enum Lock { NONE, PUZZLE, LEVER, KEY, HIDDEN }

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Pola kratki i to, co na nich stoi.
var cells: Dictionary[Vector2i, Kind] = {}
## Sąsiednie pola, do których prowadzi przejście.
var links: Dictionary[Vector2i, Array] = {}
## Komnata, z której wchodzi się do danej.
var parents: Dictionary[Vector2i, Vector2i] = {}
## Zamek na wejściu do komnaty.
var locks: Dictionary[Vector2i, Lock] = {}
var boss: Vector2i
var secret: Vector2i
var key_cell: Vector2i
## Komnata z dźwignią; ważna tylko, gdy has_lever().
var lever_cell: Vector2i
## Komnaty ze zwykłą skrzynią. Skrzynia z kluczem i ukryta są osobno.
var chests: Array[Vector2i] = []

var _path: Array[Vector2i] = [Vector2i.ZERO]


## To samo ziarno daje zawsze ten sam układ. Ukryta komnata nie liczy się do room_count.
static func create(plan_seed: int, room_count: int, players: int = 2) -> DungeonPlan:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan_seed
	while true:
		var plan := DungeonPlan.new()
		if plan._try(rng, maxi(room_count, 3), players):
			return plan
	return null


func lock_of(cell: Vector2i) -> Lock:
	return locks.get(cell, Lock.NONE)


func has_lever() -> bool:
	return Lock.LEVER in locks.values()


## Czy cell leży w gałęzi, która zaczyna się od top.
func is_behind(cell: Vector2i, top: Vector2i) -> bool:
	while cell != top:
		if not parents.has(cell):
			return false
		cell = parents[cell]
	return true


func _try(rng: RandomNumberGenerator, count: int, players: int) -> bool:
	var side_rooms := rng.randi_range(1, maxi(count / 3, 1)) if count > 4 else 0
	cells[Vector2i.ZERO] = Kind.START
	for i in count - side_rooms - 1:
		var free := _free_around(_path[-1])
		if free.is_empty():
			return false
		var next: Vector2i = _pick(free, rng)
		_add(_path[-1], next, Kind.ROOM)
		_path.append(next)
	boss = _path[-1]
	cells[boss] = Kind.BOSS
	# Do strażnika prowadzi tylko jedna droga, a odnogi wyrastają ze zwykłych komnat.
	for i in side_rooms:
		if _grow(Kind.ROOM, rng) == Vector2i.ZERO:
			return false
	secret = _grow(Kind.SECRET, rng)
	if secret == Vector2i.ZERO:
		return false
	locks[secret] = Lock.HIDDEN
	_set_puzzles(rng, players)
	_set_key(rng)
	_set_lever(rng)
	_set_chests(rng)
	return true


## Dobudowuje komnatę przy losowej zwykłej; zero oznacza, że nie ma miejsca.
func _grow(kind: Kind, rng: RandomNumberGenerator) -> Vector2i:
	var starts := _rooms().filter(
		func(cell: Vector2i) -> bool: return not _free_around(cell).is_empty()
	)
	if starts.is_empty():
		return Vector2i.ZERO
	var from: Vector2i = _pick(starts, rng)
	var next: Vector2i = _pick(_free_around(from), rng)
	_add(from, next, kind)
	return next


## Zagadka zamyka wszystkie dalsze przejścia ze swojej komnaty.
## Ostatnia komnata przed strażnikiem zostaje zwykła, bo dalej prowadzą drzwi na klucz.
func _set_puzzles(rng: RandomNumberGenerator, players: int) -> void:
	var places := _path.slice(1, -2)
	# Zadanie dla dwóch ma pierwszeństwo, a w pojedynkę nie pojawia się nigdy.
	var kinds: Array[Kind] = [Kind.PUZZLE]
	if players > 1:
		kinds.push_front(Kind.DUO)
	for kind in kinds:
		places = places.filter(func(cell: Vector2i) -> bool: return secret not in links[cell])
		if places.is_empty():
			return
		var cell: Vector2i = _pick(places, rng)
		places.erase(cell)
		cells[cell] = kind
		for next: Vector2i in links[cell]:
			if next != parents[cell]:
				locks[next] = Lock.PUZZLE


func _set_key(rng: RandomNumberGenerator) -> void:
	locks[boss] = Lock.KEY
	var ends := _dead_ends()
	key_cell = _pick(ends if not ends.is_empty() else _rooms(), rng)


func _set_lever(rng: RandomNumberGenerator) -> void:
	var gates: Array[Vector2i] = []
	for cell in cells:
		if cell != Vector2i.ZERO and parents[cell] != Vector2i.ZERO and lock_of(cell) == Lock.NONE:
			gates.append(cell)
	if gates.is_empty():
		return
	var gate: Vector2i = _pick(gates, rng)
	var places := _rooms().filter(func(cell: Vector2i) -> bool: return not is_behind(cell, gate))
	if places.is_empty():
		return
	lever_cell = _pick(places, rng)
	locks[gate] = Lock.LEVER


## Skrzynia czeka na końcu każdej odnogi i w jednej komnacie po drodze.
func _set_chests(rng: RandomNumberGenerator) -> void:
	chests = _dead_ends()
	var others := _rooms().filter(func(cell: Vector2i) -> bool: return cell not in chests)
	if not others.is_empty():
		chests.append(_pick(others, rng))
	chests.erase(key_cell)


func _rooms() -> Array[Vector2i]:
	return cells.keys().filter(func(cell: Vector2i) -> bool: return cells[cell] == Kind.ROOM)


func _dead_ends() -> Array[Vector2i]:
	return _rooms().filter(
		func(cell: Vector2i) -> bool:
			return links[cell].all(
				func(next: Vector2i) -> bool: return next == parents[cell] or next == secret
			)
	)


func _pick(from: Array[Vector2i], rng: RandomNumberGenerator) -> Vector2i:
	return from[rng.randi() % from.size()]


func _free_around(cell: Vector2i) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for side in SIDES:
		if not cells.has(cell + side):
			free.append(cell + side)
	return free


func _add(from: Vector2i, next: Vector2i, kind: Kind) -> void:
	cells[next] = kind
	parents[next] = from
	links.get_or_add(from, []).append(next)
	links.get_or_add(next, []).append(from)
