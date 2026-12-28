class_name Magic
extends Node
## Czary jeźdźca. Kosztują manę, która sama się odnawia. Nikt od nich nie ginie.

signal cast_done(spell: Spell)
signal cast_failed(reason: String)

const MAX_MANA := 100.0
const REGEN := 7.0  # many na sekundę
const WISDOM_BONUS := 0.08
const MONSTER_DAMAGE := 1.0  # podmuch rani potwory z lochów
const GUST_PUSH := 13.0

@export var rider: Rider

var mana: float = MAX_MANA
var selected: Spell

var _shield: float = 0.0
var _rest: float = 0.0
var _bubble: MeshInstance3D


func _physics_process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	mana = minf(mana + REGEN * rider.bonus(&"wisdom", WISDOM_BONUS) * _talent() * delta, max_mana())
	if _shield > 0.0:
		_shield = maxf(_shield - delta, 0.0)
		if _bubble and _shield < 1.0:
			_bubble.visible = fmod(_shield, 0.25) > 0.1  # miga, gdy zaraz zniknie
		if _shield == 0.0:
			_drop_bubble()


func max_mana() -> float:
	return MAX_MANA * _talent()


func _talent() -> float:
	return rider.race.mana if rider.race else 1.0


func is_shielded() -> bool:
	return _shield > 0.0


func spells() -> Array[Spell]:
	return rider.profile.bag.spells if rider.profile else [] as Array[Spell]


## Czar gotowy do użycia; na początku pierwszy poznany.
func current() -> Spell:
	if selected == null and not spells().is_empty():
		selected = spells()[0]
	return selected


func next_spell() -> void:
	var known := spells()
	if not known.is_empty():
		selected = known[(known.find(current()) + 1) % known.size()]


func cast() -> bool:
	var spell := current()
	if spell == null:
		cast_failed.emit("Nie znasz czarów. Odwiedź czarodzieja!")
		return false
	if _rest > 0.0:
		return false
	if mana < spell.mana:
		cast_failed.emit("Za mało many!")
		return false
	mana -= spell.mana
	_rest = spell.cooldown
	match spell.id:
		&"gust":
			_gust(spell)
		&"shield":
			_raise_shield(spell)
		&"freeze":
			_freeze(spell)
	Sounds.play_on(rider, spell.sound, 60.0)
	cast_done.emit(spell)
	return true


## Przewraca napastników, a dzikie zwierzęta przegania.
func _gust(spell: Spell) -> void:
	for person in _people_near(spell.reach):
		person.get_hit(rider)
	for monster in _monsters_near(spell.reach):
		var way := monster.global_position - rider.global_position
		monster.take_hit(MONSTER_DAMAGE, way.normalized() * GUST_PUSH)
	for herd in _herds():
		herd.scare_away(rider.global_position, spell.reach)
	SpellWave.burst(rider, spell)


func _raise_shield(spell: Spell) -> void:
	_shield = spell.seconds
	_drop_bubble()
	_bubble = SpellWave.bubble(spell.color)
	rider.add_child(_bubble)
	_bubble.position.y = 0.95


func _freeze(spell: Spell) -> void:
	for person in _people_near(spell.reach):
		if person is Villager:
			person.freeze(spell.seconds)
		else:
			person.effects.apply(&"frost")
	for monster in _monsters_near(spell.reach):
		monster.freeze(spell.seconds)
	for herd in _herds():
		herd.freeze_near(rider.global_position, spell.reach, spell.seconds)
	SpellWave.burst(rider, spell)


func _drop_bubble() -> void:
	if _bubble:
		_bubble.queue_free()
		_bubble = null


## Tylko ci, którzy walczą: spokojni mieszkańcy nie obrywają przypadkiem.
func _people_near(reach: float) -> Array[Node]:
	return get_tree().get_nodes_in_group("person").filter(
		func(person: Node) -> bool:
			if person == rider or person.global_position.distance_to(rider.global_position) > reach:
				return false
			var villager := person as Villager
			if villager:
				return villager.culture.hostile or villager.village.is_angry_at(rider)
			var other := person as Rider
			return other != null and PowerEffects.allowed and other.can_be_hit()
	)


func _monsters_near(reach: float) -> Array[Monster]:
	var found: Array[Monster] = []
	for monster: Monster in get_tree().get_nodes_in_group("monster"):
		if monster.global_position.distance_to(rider.global_position) < reach:
			found.append(monster)
	return found


func _herds() -> Array[Node]:
	return get_tree().get_nodes_in_group("hunters")
