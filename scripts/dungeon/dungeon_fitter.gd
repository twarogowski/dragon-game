class_name DungeonFitter
extends RefCounted
## Rozstawia w gotowych komnatach to, co wynika z układu: kraty, wrota, dźwignię, skrzynie
## i ukrytą ścianę.

const INSET := 0.7  # tak głęboko w przejściu stoi krata


static func fit(dungeon: Dungeon) -> void:
	var plan := dungeon.plan
	var barriers: Dictionary[Vector2i, Barrier] = {}
	for cell in plan.locks:
		var room := dungeon.room_of(plan.parents[cell])
		var side: Vector2i = cell - room.cell
		if plan.locks[cell] == DungeonPlan.Lock.HIDDEN:
			_hide(dungeon, room, side)
		else:
			barriers[cell] = _close(dungeon, room, side, plan.locks[cell])
	for room in dungeon.rooms:
		for puzzle: Puzzle in room.find_children("*", "Puzzle"):
			puzzle.dungeon = dungeon
			for cell in barriers:
				if (
					plan.parents[cell] == room.cell
					and barriers[cell].lock == DungeonPlan.Lock.PUZZLE
				):
					puzzle.solved.connect(barriers[cell].set_open.bind(true))
	if plan.has_lever():
		var lever := Lever.new()
		_place(lever, dungeon.room_of(plan.lever_cell), 1)
		var gate: Barrier = barriers[plan.locks.find_key(DungeonPlan.Lock.LEVER)]
		lever.pulled.connect(gate.set_open.bind(true))
		lever.pulled.connect(dungeon.announced.emit.bind("Gdzieś daleko podniosła się krata.", 3.0))
	_add_chest(dungeon, plan.key_cell, Chest.Loot.KEY)
	_add_chest(dungeon, plan.secret, Chest.Loot.SWORD)
	for cell in plan.chests:
		_add_chest(dungeon, cell, Chest.Loot.COINS)


static func _close(
	dungeon: Dungeon, room: DungeonRoom, side: Vector2i, lock: DungeonPlan.Lock
) -> Barrier:
	var barrier := Barrier.new()
	barrier.lock = lock
	barrier.dungeon = dungeon
	room.add_child(barrier)
	barrier.position = room.by_wall(side, 0.0, -INSET)
	barrier.rotation.y = atan2(side.x, side.y)
	return barrier


static func _hide(dungeon: Dungeon, room: DungeonRoom, side: Vector2i) -> void:
	var wall := SecretWall.new()
	wall.dungeon = dungeon
	wall.look = dungeon.kind
	wall.position = room.by_wall(side, 0.0, 0.0)
	wall.rotation.y = atan2(side.x, side.y)
	room.add_child(wall)


static func _add_chest(dungeon: Dungeon, cell: Vector2i, loot: Chest.Loot) -> void:
	var chest := Chest.new()
	chest.loot = loot
	chest.dungeon = dungeon
	_place(chest, dungeon.room_of(cell), 0)


## Pierwsze miejsce w komnacie jest na skrzynię, drugie na dźwignię.
static func _place(thing: Node3D, room: DungeonRoom, index: int) -> void:
	var spot: Node3D = room.loot_spots()[index]
	thing.position = spot.position
	thing.rotation.y = atan2(spot.position.x, spot.position.z)
	room.add_child(thing)
