class_name Chest
extends Usable
## Skrzynia ze skarbem. Otwiera ją jeden gracz, a skarb dostaje każdy, żeby nikt się nie kłócił.

enum Loot { COINS, KEY, SWORD }

const BASE: PackedScene = preload("res://assets/models/chest.glb")
const LID: PackedScene = preload("res://assets/models/chestlid.glb")
const OPEN := 1.9

var loot := Loot.COINS
var dungeon: Dungeon
var is_open: bool = false

var _lid: Node3D


func _ready() -> void:
	reach = 2.4
	add_child(Prop.create(BASE, Vector3(1.4, 0.9, 1.0), Color.WHITE))
	_lid = LID.instantiate()
	Prop.paint_model(_lid, Color.WHITE)
	add_child(_lid)
	_lid.position = Vector3(0, 0.56, 0.43)


func _physics_process(delta: float) -> void:
	_lid.rotation.x = move_toward(_lid.rotation.x, OPEN if is_open else 0.0, 3.5 * delta)


func prompt_for(rider: Rider) -> String:
	return "otwórz skrzynię" if rider.fighter.active and not is_open else ""


func use(_rider: Rider) -> void:
	if is_open:
		return
	is_open = true
	Sounds.play_on(self, &"chest", 40.0, -2.0)
	Sounds.play_on(self, &"coins", 40.0, -4.0)
	DustBurst.at(self, global_position + Vector3.UP * 0.9, 0.7, Color("ffd76a"))
	_give()


func _give() -> void:
	dungeon.open_loot(loot)
