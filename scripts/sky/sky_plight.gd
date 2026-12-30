class_name SkyPlight
extends Node
## Kłopot miasta: palniki gasną i miasto opada, dopóki gracze ich nie rozpalą.
## Miasto zatrzymuje się nad górami, więc nie da się przegrać.

signal told(rider: Rider, text: String, seconds: float)
## Postęp, który warto zapisać.
signal changed
signal relit
signal saved

enum Mood { CALM, SINKING, SAVED }

const LOWEST := 10.0  # tyle metrów miasto może opaść
const SINK := 0.05
const RISE := 0.5
const HEARING := 160.0
const REWARD: Item = preload("res://resources/items/hat_captain.tres")

var mood := Mood.CALM
## O ile metrów miasto wisi niżej niż zwykle.
var depth: float = 0.0
var bellows: Array[SkyBellows] = []

@onready var _city: SkyCity = get_parent()


func _physics_process(delta: float) -> void:
	if mood == Mood.SINKING:
		depth = move_toward(depth, LOWEST, SINK * delta)
	else:
		depth = move_toward(depth, 0.0, RISE * delta)


## Burmistrz opowiedział o kłopocie i palniki gasną jeden po drugim.
func begin() -> void:
	if mood != Mood.CALM:
		return
	mood = Mood.SINKING
	for i in bellows.size():
		bellows[i].go_out(0.6 + i * 0.5)
	tell("Palniki gasną i miasto opada!", 6.0)
	changed.emit()


func left() -> int:
	return bellows.filter(func(one: SkyBellows) -> bool: return not one.is_lit).size()


func on_relit() -> void:
	relit.emit()
	if left() == 0:
		mood = Mood.SAVED
		for one in bellows:
			one.celebrate()
		for rider: Rider in get_tree().get_nodes_in_group("rider"):
			if rider.profile.bag.count(REWARD) == 0:
				rider.profile.bag.put(REWARD, 1)
		tell("Miasto znów się wznosi!\nCzapka kapitana czeka w plecaku.", 6.0)
		saved.emit()
	else:
		tell("Palnik płonie! Zostało: %d" % left(), 3.0)
	changed.emit()


func tell(text: String, seconds: float) -> void:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var gap := rider.global_position.distance_to(_city.global_position)
		if rider.playing and gap < HEARING:
			told.emit(rider, text, seconds)


func to_save() -> Dictionary:
	var lit: Array[String] = []
	for one in bellows:
		if one.is_lit:
			lit.append(String(one.deck_id))
	return {"mood": int(mood), "depth": depth, "lit": lit}


func restore(data: Dictionary) -> void:
	mood = clampi(int(data.get("mood", 0)), 0, Mood.size() - 1) as Mood
	depth = clampf(float(data.get("depth", 0.0)), 0.0, LOWEST)
	var lit: Array = data.get("lit", [])
	for one in bellows:
		one.set_lit(mood != Mood.SINKING or String(one.deck_id) in lit)
	if mood == Mood.SINKING and left() == 0:
		mood = Mood.SAVED
