class_name Puzzle
extends Node3D
## Podstawa zagadek. Rozwiązana otwiera kraty na wszystkich dalszych przejściach ze swojej komnaty.

signal solved

## Podpowiedź, którą gracze widzą po wejściu do komnaty.
@export var hint: String

var is_solved: bool = false
var dungeon: Dungeon

var _hinted: bool = false


func _physics_process(_delta: float) -> void:
	if _hinted or dungeon == null:
		return
	var room := get_parent() as DungeonRoom
	for rider in dungeon.party:
		if room.contains(rider.global_position, -1.0):
			_hinted = true
			dungeon.announced.emit(hint, 5.0)
			return


func solve() -> void:
	if is_solved:
		return
	is_solved = true
	Sounds.play_on(self, &"level_up", 60.0, -6.0)
	solved.emit()


func plates() -> Array[FloorPlate]:
	var found: Array[FloorPlate] = []
	found.assign(find_children("*", "FloorPlate", true, false))
	return found


func levers() -> Array[Lever]:
	var found: Array[Lever] = []
	found.assign(find_children("*", "Lever", true, false))
	return found
