class_name PlayerInput
extends RefCounted
## Sterowanie jednego gracza. Reszta gry pyta o czynności, a nie o konkretne klawisze.
## Klawisze zmienisz w edytorze: Projekt > Ustawienia projektu > Mapa wejść.

const PLAYER_COUNT := 2
const ACTIONS: Array[StringName] = [
	&"left",
	&"right",
	&"forward",
	&"back",
	&"up",
	&"down",
	&"interact",
	&"fire",
	&"sheet",
	&"power",
	&"spell",
	&"map"
]

var player_id: int


func _init(id: int) -> void:
	assert(id >= 1 and id <= PLAYER_COUNT, "Nieznany gracz: %d" % id)
	player_id = id


## Pełna nazwa czynności w mapie wejść, np. "p1_fire".
func action(action_name: StringName) -> StringName:
	return StringName("p%d_%s" % [player_id, action_name])


## Kierunek ruchu: x w prawo, y do tyłu. Długość najwyżej 1, także na skos.
func move() -> Vector2:
	return Input.get_vector(action(&"left"), action(&"right"), action(&"forward"), action(&"back"))


## Wznoszenie (1) i opadanie (-1).
func climb() -> float:
	return Input.get_axis(action(&"down"), action(&"up"))


func is_held(action_name: StringName) -> bool:
	return Input.is_action_pressed(action(action_name))


## Prawda tylko w chwili wciśnięcia.
func just_pressed(action_name: StringName) -> bool:
	return Input.is_action_just_pressed(action(action_name))
