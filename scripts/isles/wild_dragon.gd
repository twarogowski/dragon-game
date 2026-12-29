class_name WildDragon
extends Usable
## Dzikość smoka z podniebnej wyspy: kto go karmi, czyj jest i jak zamienia się ze smokiem gracza.
## Węzeł smoka gracza zostaje ten sam, a zamieniają się wygląd, zaufanie i miejsce (ADR-0020).

## Ktoś nakarmił smoka albo się na niego przesiadł.
signal changed

## Numer gracza, któremu smok ufa albo zaczyna ufać. Zero to całkiem dziki smok.
var friend: int = 0

var _snore := Label3D.new()
var _time: float = 0.0

@onready var dragon: Dragon = get_parent()


func _ready() -> void:
	_snore.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_snore.font_size = 72
	_snore.outline_size = 14
	_snore.pixel_size = 0.008
	_snore.visibility_range_end = 60.0
	add_child(_snore)


## Nad śpiącym smokiem unosi się „z z z”.
func _process(delta: float) -> void:
	_time = fmod(_time + delta, 3.0)
	_snore.visible = dragon.model.resting
	_snore.text = "z" + " z".repeat(int(_time))
	_snore.position = Vector3(0.0, 2.4 + _time * 0.3, -3.0)


func prompt_for(rider: Rider) -> String:
	if dragon.is_flying() or rider.fighter.active or _is_own_closer(rider):
		return ""
	var taming := dragon.taming
	if friend not in [0, rider.player_id]:
		return "Ten smok zaprzyjaźnia się z drugim graczem."
	if taming.is_tame():
		return "przesiądź się na tego smoka"
	if taming.is_scared():
		return "Smok się spłoszył. Podejdź spokojnie, bez biegania."
	var hearts := "♥".repeat(taming.trust) + "♡".repeat(taming.fish_needed - taming.trust)
	if rider.profile.fish <= 0:
		return "Dziki smok ci nie ufa. Przynieś mu rybę.  %s" % hearts
	return "daj dzikiemu smokowi rybę  %s" % hearts


func can_use(rider: Rider) -> bool:
	if friend not in [0, rider.player_id]:
		return false
	return dragon.taming.is_tame() or (rider.profile.fish > 0 and not dragon.taming.is_scared())


func use(rider: Rider) -> void:
	if dragon.taming.is_tame():
		swap_with(rider)
	elif dragon.taming.feed(rider.profile):
		friend = rider.player_id
		changed.emit()


## Dziki smok staje się smokiem gracza, a dotychczasowy zostaje na wyspie i czeka.
func swap_with(rider: Rider) -> void:
	var mine := rider.dragon
	var was_tame := mine.taming.is_tame()
	var was_flying := mine.is_flying()
	var old_place := mine.global_transform
	var old_look := mine.look
	var old_trust := mine.taming.trust
	var old_power := mine.powers.find(mine.breath)
	mine.autopilot.cancel()
	_pass_through(mine)
	_settle(mine, dragon.global_transform)
	mine.wear(dragon.look)
	mine.use_power(dragon.powers.find(dragon.breath))
	mine.is_look_chosen = true
	mine.taming.tame_now()
	if not was_tame:  # pierwszy smok, który zaufał temu graczowi
		mine.taming.tamed.emit()

	friend = rider.player_id
	dragon.wear(old_look)
	dragon.use_power(old_power)
	dragon.taming.trust = old_trust
	dragon.taming.fear = 0.0
	_settle(dragon, old_place)
	(dragon.autopilot as WildAutopilot).move_in(was_flying)
	rider.mount_up()
	changed.emit()


func to_save() -> Dictionary:
	return {
		"look": dragon.look.to_save(),
		"power": dragon.powers.find(dragon.breath),
		"trust": dragon.taming.trust,
		"friend": friend,
	}


func restore(data: Dictionary) -> void:
	var look: DragonLook = dragon.look.duplicate()
	look.restore(data.get("look", {}))
	dragon.wear(look)
	dragon.use_power(int(data.get("power", 0)))
	friend = clampi(int(data.get("friend", 0)), 0, 2)
	dragon.taming.trust = clampi(int(data.get("trust", 0)), 0, dragon.taming.fish_needed)


## Silnik jeszcze przez chwilę widzi oba smoki na starych miejscach. Bez tego by się zderzyły
## i jeden wyrzuciłby drugiego w powietrze.
func _pass_through(mine: Dragon) -> void:
	mine.add_collision_exception_with(dragon)
	dragon.add_collision_exception_with(mine)
	for i in 4:
		await get_tree().physics_frame
	mine.remove_collision_exception_with(dragon)
	dragon.remove_collision_exception_with(mine)


func _settle(who: Dragon, place: Transform3D) -> void:
	who.global_transform = place
	who.state = Dragon.State.GROUNDED
	who.speed = 0.0
	who.velocity = Vector3.ZERO
	who.reset_physics_interpolation()


## Gdy obok stoi własny smok gracza, to on ma pierwszeństwo, jeśli jest bliżej.
func _is_own_closer(rider: Rider) -> bool:
	if not rider.is_near_dragon():
		return false
	var here := rider.global_position
	var gap := here.distance_to(dragon.global_position)
	return here.distance_to(rider.dragon.global_position) < gap
