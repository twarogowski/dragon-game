class_name ShipCrew
extends Node3D
## Załoga statku: marynarze i kupiec. Śpi, gdy nikogo nie ma w pobliżu.

const HAIL := 45.0  # z tak daleka wołają do łódek i smoków
const PAUSE := Vector2(7.0, 15.0)

var mates: Array[ShipMate] = []
var trader: Merchant

var _ship: Ship
var _next_words: float = 3.0
var _greeted: Array[Rider] = []


func _init(ship: Ship) -> void:
	_ship = ship


func _ready() -> void:
	for post in _ship.kind.crew:
		var mate := ShipMate.create(_ship, post)
		add_child(mate)
		mates.append(mate)
	if _ship.kind.trader:
		trader = _ship.kind.trader.instantiate()
		trader.position = _ship.kind.trader_spot
		add_child(trader)


func wake(is_awake: bool) -> void:
	visible = is_awake
	var mode := Node.PROCESS_MODE_INHERIT if is_awake else Node.PROCESS_MODE_DISABLED
	if process_mode != mode:
		process_mode = mode


func _process(delta: float) -> void:
	_next_words -= delta
	for rider in _greeted.duplicate():
		if rider not in _ship.guests:
			_greeted.erase(rider)
	for rider in _ship.guests:
		if rider not in _greeted:
			_greeted.append(rider)
			_speak(_ship.kind.greetings, rider.global_position)
	if _next_words > 0.0:
		return
	var passer := _passer()
	if _ship.guests.is_empty() and passer:
		_speak(_ship.kind.hails, passer.global_position)
	else:
		_speak(_ship.kind.chatter, global_position)


## Odzywa się ten, kto stoi najbliżej.
func _speak(lines: PackedStringArray, point: Vector3) -> void:
	_next_words = randf_range(PAUSE.x, PAUSE.y)
	var best: ShipMate = null
	for mate in mates:
		if (
			best == null
			or (
				mate.global_position.distance_squared_to(point)
				< best.global_position.distance_squared_to(point)
			)
		):
			best = mate
	if best and not lines.is_empty():
		best.say(lines[randi() % lines.size()])


func _passer() -> Rider:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing and rider.global_position.distance_to(_ship.global_position) < HAIL:
			return rider
	return null
