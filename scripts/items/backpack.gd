class_name Backpack
extends RefCounted
## Plecak jednego gracza: monety, przedmioty, to, co ma na sobie, i poznane czary.

signal changed
## Wypity eliksir; działanie włącza jeździec.
signal drunk(potion: Item)

var coins: int = 0:
	set(value):
		coins = maxi(value, 0)
		changed.emit()
var items: Dictionary[Item, int] = {}
var worn: Dictionary[Item.Slot, Item] = {}
var spells: Array[Spell] = []


func count(item: Item) -> int:
	return items.get(item, 0)


func put(item: Item, amount: int) -> void:
	if amount > 0:
		items[item] = amount
	else:
		items.erase(item)
		if worn.get(item.slot) == item:
			worn.erase(item.slot)
	changed.emit()


func knows(spell: Spell) -> bool:
	return spell in spells


func learn(spell: Spell) -> void:
	if not knows(spell):
		spells.append(spell)
		changed.emit()


func is_worn(item: Item) -> bool:
	return worn.get(item.slot) == item


## Dlaczego nie można kupić; pusty tekst oznacza, że można.
func why_not_buy(item: Item) -> String:
	if item.kind == Item.Kind.SCROLL and knows(item.spell):
		return "Znasz już ten czar."
	if item.kind == Item.Kind.GEAR and count(item) > 0:
		return "Już to masz."
	if coins < item.price:
		return "Brakuje ci monet: %d." % (item.price - coins)
	return ""


func buy(item: Item) -> bool:
	if why_not_buy(item) != "" or item.kind == Item.Kind.SERVICE:
		return false
	coins -= item.price
	if item.kind == Item.Kind.SCROLL:
		learn(item.spell)
		return true
	put(item, count(item) + 1)
	if item.kind == Item.Kind.GEAR and not worn.has(item.slot):
		wear(item)
	return true


func sell(item: Item) -> bool:
	if count(item) <= 0:
		return false
	put(item, count(item) - 1)
	coins += item.sell_price()
	return true


## Zakłada przedmiot, a noszony zdejmuje.
func wear(item: Item) -> void:
	if item.slot == Item.Slot.NONE or count(item) <= 0:
		return
	if is_worn(item):
		worn.erase(item.slot)
	else:
		worn[item.slot] = item
	changed.emit()


## Używa przedmiotu z plecaka: wypija eliksir albo zakłada strój.
func use(item: Item) -> bool:
	if count(item) <= 0:
		return false
	if item.kind == Item.Kind.GEAR:
		wear(item)
		return true
	if item.kind == Item.Kind.POTION:
		put(item, count(item) - 1)
		drunk.emit(item)
		return true
	return false


## Suma premii z noszonych rzeczy, osobno dla jeźdźca i dla smoka.
func bonuses(for_dragon: bool) -> Dictionary[StringName, int]:
	var total: Dictionary[StringName, int] = {}
	for item: Item in worn.values():
		if item.is_for_dragon() == for_dragon:
			for id in item.bonuses:
				total[id] = total.get(id, 0) + item.bonuses[id]
	return total


func to_save() -> Dictionary:
	var amounts: Dictionary[String, int] = {}
	for item in items:
		amounts[String(item.id)] = items[item]
	return {
		"coins": coins,
		"items": amounts,
		"worn": worn.values().map(func(item: Item) -> String: return String(item.id)),
		"spells": spells.map(func(spell: Spell) -> String: return String(spell.id)),
	}
