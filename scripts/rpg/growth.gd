class_name Growth
extends RefCounted
## Rozwój jednej postaci: poziom, doświadczenie, wolne punkty i wartości cech.

signal changed
signal leveled_up(level: int)

var sheet: CharacterSheet
var rules: GrowthRules
var level: int = 1
var xp: int = 0
var points: int = 0

## Punkty z noszonych przedmiotów. Nie liczą się do limitu cechy.
var gear: Dictionary[StringName, int] = {}:
	set(value):
		if value != gear:
			gear = value
			changed.emit()

var _values: Dictionary[StringName, int] = {}


func _init(new_sheet: CharacterSheet, new_rules: GrowthRules) -> void:
	sheet = new_sheet
	rules = new_rules
	for attribute in sheet.attributes:
		_values[attribute.id] = attribute.start


func value(id: StringName) -> int:
	assert(_values.has(id), "Nieznana cecha: %s" % id)
	return _values.get(id, 0)


## Ile punktów gracz dołożył ponad wartość początkową.
func gained(id: StringName) -> int:
	return value(id) - sheet.find(id).start


## Mnożnik, np. 0.06 za punkt i trzy punkty (dołożone lub z przedmiotów) dają 1.18.
func bonus(id: StringName, per_point: float) -> float:
	return 1.0 + (gained(id) + gear.get(id, 0)) * per_point


func is_max_level() -> bool:
	return level >= rules.max_level


func xp_to_next() -> int:
	return rules.xp_to_next(level)


func add_xp(amount: int) -> void:
	if amount <= 0 or is_max_level():
		return
	xp += amount
	var reached: Array[int] = []
	while not is_max_level() and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		points += rules.points_per_level
		reached.append(level)
	if is_max_level():
		xp = 0
	changed.emit()
	for new_level in reached:
		leveled_up.emit(new_level)


func to_save() -> Dictionary:
	return {"level": level, "xp": xp, "points": points, "values": _values.duplicate()}


## Wczytuje zapis bez ogłaszania poziomów. Nieznane cechy pomija.
func restore(data: Dictionary) -> void:
	level = clampi(int(data.get("level", 1)), 1, rules.max_level)
	xp = maxi(int(data.get("xp", 0)), 0)
	points = maxi(int(data.get("points", 0)), 0)
	var saved: Dictionary = data.get("values", {})
	for id in _values:
		if saved.has(String(id)):
			_values[id] = clampi(int(saved[String(id)]), sheet.find(id).start, rules.max_attribute)
	changed.emit()


func can_raise(id: StringName) -> bool:
	return points > 0 and value(id) < rules.max_attribute


func raise(id: StringName) -> bool:
	if not can_raise(id):
		return false
	points -= 1
	_values[id] += 1
	changed.emit()
	return true
