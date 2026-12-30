class_name RuinTablet
extends Usable
## Tablica z obcym pismem. Przeczytana opowiada kawałek historii tym, którzy stoją obok.

const MODEL: PackedScene = preload("res://assets/models/ruin_tablet.glb")
const SIZE := Vector3(1.5, 1.9, 0.4)

var ruins: SkyRuins
## Numer kawałka opowieści, od zera.
var index: int
var is_read: bool = false


func _init(new_ruins: SkyRuins, new_index: int) -> void:
	ruins = new_ruins
	index = new_index
	reach = 3.0


func _ready() -> void:
	var stone := Prop.create(MODEL, SIZE, Color.WHITE)
	add_child(stone)
	for i in range(1, 7):
		(stone.find_child("Pic%d" % i, true, false) as Node3D).visible = i == index % 6 + 1


func prompt_for(rider: Rider) -> String:
	if rider.fighter.active:
		return ""
	return "przeczytaj jeszcze raz" if is_read else "przeczytaj tablicę"


func use(_rider: Rider) -> void:
	ruins.read(self)
