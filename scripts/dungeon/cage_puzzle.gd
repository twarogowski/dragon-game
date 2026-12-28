class_name CagePuzzle
extends Puzzle
## Zadanie dla dwóch: jeden stoi na płycie i trzyma klatkę otwartą, drugi ciągnie w niej dźwignię.

const HALF := 2.2

var _bars: Array[Barrier] = []


func _ready() -> void:
	for side in DungeonPlan.SIDES:
		var bars := Barrier.new()
		bars.lift = -3.9
		add_child(bars)
		bars.position = Vector3(side.x, 0, side.y) * HALF
		bars.rotation.y = atan2(side.x, side.y)
		_bars.append(bars)
	for lever in levers():
		lever.pulled.connect(solve)


func _physics_process(delta: float) -> void:
	super(delta)
	var held := plates().any(func(plate: FloorPlate) -> bool: return plate.is_pressed)
	for plate in plates():
		plate.is_lit = plate.is_pressed or is_solved
	for bars in _bars:
		bars.set_open(held or is_solved)
