class_name QuestLog
extends Node
## Wspólny dziennik questów obu graczy. Questy można robić w dowolnej kolejności.

signal changed
signal quest_finished(quest: Quest)
signal all_finished

@export var quests: Array[Quest] = []
@export var profiles: Array[PlayerProfile] = []

var _progress: Dictionary[StringName, int] = {}


## Pierwszy nieukończony quest albo null, gdy wszystkie są gotowe.
func current() -> Quest:
	for quest in quests:
		if not is_finished(quest):
			return quest
	return null


func progress(quest: Quest) -> int:
	return _progress.get(quest.id, 0)


func is_finished(quest: Quest) -> bool:
	return progress(quest) >= quest.goal


## Zalicza jeden krok questa o podanym id.
func advance(id: StringName) -> void:
	var found := quests.filter(func(q: Quest) -> bool: return q.id == id)
	assert(not found.is_empty(), "Nieznany quest: %s" % id)
	if found.is_empty() or is_finished(found[0]):
		return
	var quest: Quest = found[0]
	_progress[id] = progress(quest) + 1
	var xp := quest.step_xp
	var coins := quest.step_coins
	if is_finished(quest):
		xp += quest.reward_xp
		coins += quest.reward_coins
	for profile in profiles:
		profile.gain_xp(xp)
		profile.bag.coins += coins
	changed.emit()
	if is_finished(quest):
		quest_finished.emit(quest)
		if current() == null:
			all_finished.emit()


func to_save() -> Dictionary:
	return _progress.duplicate()


## Wczytuje zapis bez nagród i fanfar.
func restore(data: Dictionary) -> void:
	for quest in quests:
		_progress[quest.id] = clampi(int(data.get(String(quest.id), 0)), 0, quest.goal)
	changed.emit()
