class_name Barrier
extends Usable
## Krata albo wrota w przejściu. Kratę otwiera zagadka lub dźwignia, a wrota klucz.

const BARS: PackedScene = preload("res://assets/models/portcullis.glb")
const GATE: PackedScene = preload("res://assets/models/vaultdoor.glb")
const SPEED := 2.6
const SIZE := Vector3(DungeonShell.DOOR_WIDTH, 3.8, 0.4)

@export var is_open: bool = false
## O tyle przesuwa się otwarta krata; ujemna liczba chowa ją w podłodze.
@export var lift: float = 3.75

var lock := DungeonPlan.Lock.NONE
var dungeon: Dungeon

var _body: Prop


func _ready() -> void:
	reach = 3.4
	var is_gate := lock == DungeonPlan.Lock.KEY
	_body = Prop.create(GATE if is_gate else BARS, SIZE, Color.WHITE)
	if is_gate:
		_body.collision_layer |= DungeonShell.LAYER
	_body.position.y = lift if is_open else 0.0
	add_child(_body)


## Krata nie zamknie się, dopóki ktoś stoi na jej linii.
func set_open(open: bool) -> void:
	if open != is_open and (open or not _is_blocked()):
		is_open = open
		Sounds.play_on(self, &"stone_door", 40.0, -2.0)


func _physics_process(delta: float) -> void:
	_body.position.y = move_toward(_body.position.y, lift if is_open else 0.0, SPEED * delta)
	# Otwarta krata przepuszcza od razu, zanim zniknie z oczu.
	(_body.get_child(1) as CollisionShape3D).disabled = is_open


func prompt_for(rider: Rider) -> String:
	if lock != DungeonPlan.Lock.KEY or is_open or not rider.fighter.active:
		return ""
	return "otwórz wrota kluczem" if can_use(rider) else "Wrota strażnika: poszukaj klucza"


func can_use(_rider: Rider) -> bool:
	return dungeon.has_key


func use(_rider: Rider) -> void:
	Sounds.play_on(self, &"lever", 40.0, -2.0)
	set_open(true)


func _is_blocked() -> bool:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var way := to_local(rider.global_position)
		if rider.fighter.active and absf(way.x) < SIZE.x / 2 + 0.5 and absf(way.z) < 0.8:
			return true
	return false
