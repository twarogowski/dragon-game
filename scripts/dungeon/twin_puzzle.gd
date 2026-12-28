class_name TwinPuzzle
extends Puzzle
## Zadanie dla dwóch: na obu płytach trzeba stać w tej samej chwili.

const HOLD := 1.0

var _held: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if is_solved:
		return
	var all := plates()
	for plate in all:
		plate.is_lit = plate.is_pressed
	var ready := all.all(func(plate: FloorPlate) -> bool: return plate.is_pressed)
	_held = _held + delta if ready else 0.0
	if _held >= HOLD:
		solve()
