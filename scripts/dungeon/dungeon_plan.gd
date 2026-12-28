class_name DungeonPlan
extends RefCounted
## Losowy układ komnat na kratce: prosta droga od wejścia do strażnika i boczne odnogi.

enum Kind { START, ROOM, BOSS }

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Pola kratki i to, co na nich stoi.
var cells: Dictionary[Vector2i, Kind] = {}
## Sąsiednie pola, do których prowadzi przejście.
var links: Dictionary[Vector2i, Array] = {}
var boss: Vector2i


## To samo ziarno daje zawsze ten sam układ.
static func create(plan_seed: int, room_count: int) -> DungeonPlan:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan_seed
	while true:
		var plan := DungeonPlan.new()
		if plan._try(rng, maxi(room_count, 3)):
			return plan
	return null


func _try(rng: RandomNumberGenerator, count: int) -> bool:
	var side_rooms := rng.randi_range(1, maxi(count / 3, 1)) if count > 4 else 0
	var here := Vector2i.ZERO
	cells[here] = Kind.START
	for i in count - side_rooms - 1:
		var free := _free_around(here)
		if free.is_empty():
			return false
		var next := free[rng.randi() % free.size()]
		cells[next] = Kind.ROOM
		_link(here, next)
		here = next
	boss = here
	cells[boss] = Kind.BOSS
	# Do strażnika prowadzi tylko jedna droga, a odnogi wyrastają ze zwykłych komnat.
	for i in side_rooms:
		var starts: Array[Vector2i] = []
		for cell in cells:
			if cells[cell] == Kind.ROOM and not _free_around(cell).is_empty():
				starts.append(cell)
		if starts.is_empty():
			return false
		var from := starts[rng.randi() % starts.size()]
		var free := _free_around(from)
		var next := free[rng.randi() % free.size()]
		cells[next] = Kind.ROOM
		_link(from, next)
	return true


func _free_around(cell: Vector2i) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for side in SIDES:
		if not cells.has(cell + side):
			free.append(cell + side)
	return free


func _link(a: Vector2i, b: Vector2i) -> void:
	links.get_or_add(a, []).append(b)
	links.get_or_add(b, []).append(a)
