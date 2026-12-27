class_name PlayerProfile
extends Node
## Wszystko, co gracz rozwija: jeździec i jego smok.

signal fish_changed(count: int)

const WISDOM_BONUS := 0.05

@export_range(1, 2) var player_id: int = 1
@export var rider_sheet: CharacterSheet
@export var dragon_sheet: CharacterSheet
@export var rules: GrowthRules

var rider: Growth
var dragon: Growth
## Zebrane ryby. Przydadzą się do oswajania smoka.
var fish: int = 0:
	set(value):
		fish = value
		fish_changed.emit(value)


func _ready() -> void:
	rider = Growth.new(rider_sheet, rules)
	dragon = Growth.new(dragon_sheet, rules)


## Doświadczenie dostają obaj. Mądrość jeźdźca je zwiększa.
func gain_xp(amount: int) -> void:
	var total := roundi(amount * rider.bonus(&"wisdom", WISDOM_BONUS))
	rider.add_xp(total)
	dragon.add_xp(total)
