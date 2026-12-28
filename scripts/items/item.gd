class_name Item
extends Resource
## Przedmiot, który można mieć w plecaku. Nowy przedmiot to nowy plik w resources/items/.

## SERVICE to usługa: niczego nie dostaje się do plecaka.
enum Kind { FISH, POTION, SCROLL, GEAR, SERVICE }
enum Slot { NONE, HAT, CAPE, AMULET, SADDLE, ARMOR, SWORD }

const DRAGON_SLOTS: Array[Slot] = [Slot.SADDLE, Slot.ARMOR]

@export var id: StringName
@export var title: String
@export var hint: String
@export var kind: Kind = Kind.GEAR
## Cena w sklepie. Sprzedawca odkupuje przedmiot za połowę.
@export_range(1, 5000) var price: int = 20

@export_group("Eliksir")
## Co robi po wypiciu: speed, jump albo mana.
@export var effect: StringName
@export_range(0, 600) var seconds: float = 0.0

@export_group("Zwój")
@export var spell: Spell

@export_group("Do noszenia")
@export var slot: Slot = Slot.NONE
## Ile punktów dodaje do cech jeźdźca albo smoka.
@export var bonuses: Dictionary[StringName, int] = {}
## Model zakładany na postać; peleryna go nie potrzebuje, bo zmienia kolor.
@export var model: PackedScene
## Druga część, np. hełm do zbroi smoka.
@export var head_model: PackedScene
@export var color: Color = Color.WHITE
## Tyle razy mocniej niż zwykły miecz uderza ten przedmiot.
@export_range(1, 5) var sword_power: float = 1.0
## Na tyle sekund zamraża trafionego potwora.
@export_range(0, 5) var sword_chill: float = 0.0


func sell_price() -> int:
	return maxi(price / 2, 1)


func is_for_dragon() -> bool:
	return slot in DRAGON_SLOTS
