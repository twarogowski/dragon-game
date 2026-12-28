class_name PlayerProfile
extends Node
## Wszystko, co gracz rozwija: jeździec i jego smok.

signal fish_changed(count: int)
signal race_changed

const WISDOM_BONUS := 0.05
const FISH: Item = preload("res://resources/items/fish.tres")

@export_range(1, 2) var player_id: int = 1
## Rasa jeźdźca; puste pole oznacza postać bez premii.
@export var race: Race:
	set(value):
		if value != race:
			race = value
			race_changed.emit()
@export var rider_sheet: CharacterSheet
@export var dragon_sheet: CharacterSheet
@export var rules: GrowthRules

## Czy gracz chce widzieć mapkę.
var show_map: bool = true
var rider: Growth
var dragon: Growth
## Monety, przedmioty i czary.
var bag := Backpack.new()
## Zebrane ryby. Służą do oswajania smoka i na sprzedaż.
var fish: int:
	get:
		return bag.count(FISH)
	set(value):
		bag.put(FISH, value)

var _last_fish: int = 0


func _ready() -> void:
	rider = Growth.new(rider_sheet, rules)
	dragon = Growth.new(dragon_sheet, rules)
	bag.changed.connect(_on_bag_changed)


## Doświadczenie dostają obaj. Mądrość jeźdźca je zwiększa.
func gain_xp(amount: int) -> void:
	var talent := race.experience if race else 1.0
	var total := roundi(amount * rider.bonus(&"wisdom", WISDOM_BONUS) * talent)
	rider.add_xp(total)
	dragon.add_xp(total)


func _on_bag_changed() -> void:
	rider.gear = bag.bonuses(false)
	dragon.gear = bag.bonuses(true)
	if fish != _last_fish:
		_last_fish = fish
		fish_changed.emit(fish)
