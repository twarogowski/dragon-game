class_name BagPanel
extends ChoiceList
## Plecak gracza oraz sklep, w którym się kupuje i sprzedaje.

## Gracz chce odmienić smoka; zapłaci dopiero, gdy zatwierdzi zmiany.
signal makeover_chosen(price: int)

enum Mode { CLOSED, BAG, BUY, SELL }

const ATTRIBUTE_NAMES: Dictionary[StringName, String] = {
	&"strength": "siła",
	&"dexterity": "zręczność",
	&"endurance": "wytrzymałość",
	&"wisdom": "mądrość",
	&"speed": "szybkość",
	&"agility": "zwinność",
	&"power": "moc",
}

var mode := Mode.CLOSED
var bag: Backpack
var merchant: Merchant
## Klawisze tego gracza: up_down, right, left, sheet.
var keys: Dictionary[StringName, String] = {}
## Wynik ostatniej czynności, np. „Brakuje ci monet”.
var message: String = ""


func open_bag() -> void:
	merchant = null
	_open(Mode.BAG)


func open_shop(seller: Merchant) -> void:
	merchant = seller
	_open(Mode.BUY)


func close() -> void:
	mode = Mode.CLOSED
	hide()


## Prawo albo moc: kupuje, sprzedaje, zakłada lub wypija zaznaczoną rzecz.
func confirm() -> void:
	var chosen := item()
	if chosen == null:
		return
	message = ""
	match mode:
		Mode.BAG:
			if not bag.use(chosen):
				message = "Rybą nakarmisz smoka albo sprzedasz ją w sklepie."
		Mode.BUY:
			message = bag.why_not_buy(chosen)
			if chosen.kind == Item.Kind.SERVICE and message == "":
				makeover_chosen.emit(chosen.price)
				return
			if merchant.sell_to(bag, chosen):
				message = "Kupione: %s." % chosen.title
				Sounds.announce(self, &"coins", -8.0)
		Mode.SELL:
			if bag.sell(chosen):
				message = "Sprzedane za %d." % chosen.sell_price()
				Sounds.announce(self, &"coins", -8.0)
	refresh()


func swap_mode() -> void:
	message = ""
	selected = 0
	if mode == Mode.BUY:
		mode = Mode.SELL
	elif mode == Mode.SELL:
		mode = Mode.BUY
	refresh()


func refresh() -> void:
	var choices: Array[Dictionary] = []
	var things: Array[Item] = []
	if mode == Mode.BUY:
		things = merchant.stock
	else:
		things.assign(bag.items.keys())
		things.sort_custom(func(a: Item, b: Item) -> bool: return a.kind < b.kind)
	for thing in things:
		choices.append(_entry(thing))
	var act: String = ["", "używa lub zakłada", "kupuje", "sprzedaje"][mode]
	var swap: String = ["", "karta postaci", "sprzedawanie", "kupowanie"][mode]
	var help := (
		"%s wybiera, %s %s, %s: %s, %s zamyka."
		% [keys.up_down, keys.right, act, keys.left, swap, keys.sheet]
	)
	var name_of: String = "Plecak"
	if mode != Mode.BAG:
		name_of = "%s: %s" % [merchant.title, "kupujesz" if mode == Mode.BUY else "sprzedajesz"]
	fill(
		"%s     monety: %d" % [name_of, bag.coins],
		choices,
		"Pusto. Kupisz coś u sprzedawców na wyspach.",
		(message + "\n" if message else "") + help
	)


func _open(new_mode: Mode) -> void:
	mode = new_mode
	selected = 0
	message = ""
	refresh()
	show()


func _entry(thing: Item) -> Dictionary:
	var amount := bag.count(thing)
	var note := ""
	var text := thing.title
	if mode == Mode.BUY:
		var reason := bag.why_not_buy(thing)
		note = "%d" % thing.price
		if reason != "" and bag.coins >= thing.price:
			note = "masz"
	else:
		if amount > 1:
			text += "  × %d" % amount
		if mode == Mode.SELL:
			note = "+%d" % thing.sell_price()
		if bag.is_worn(thing):
			note += "  założone"
	return {
		text = text,
		note = note,
		hint = thing.hint + _bonus_text(thing),
		item = thing,
		dim = mode == Mode.BUY and bag.why_not_buy(thing) != "",
	}


func _bonus_text(thing: Item) -> String:
	var parts: Array[String] = []
	for id in thing.bonuses:
		parts.append("%s +%d" % [ATTRIBUTE_NAMES[id], thing.bonuses[id]])
	if parts.is_empty():
		return ""
	return " %s: %s." % ["Smok" if thing.is_for_dragon() else "Jeździec", ", ".join(parts)]
