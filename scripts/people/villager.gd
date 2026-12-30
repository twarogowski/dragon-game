class_name Villager
extends CharacterBody3D
## Mieszkaniec wioski. Nikt tu nie ginie: trafiony przewraca się, a po chwili wstaje.

signal knocked_down

enum State { WANDER, PARTY, GREET, TALK, CHASE, FLEE, BRAWL, DOWN }

const WALK := 1.5
const RUN := 5.3
const SIGHT := 24.0
const REACH := 1.8
const HIT_TIME := 0.55  # od zamachu do trafienia
const DOWN_TIME := 2.8
const SAFE_TIME := 5.0  # tyle po wstaniu nikt go nie atakuje
const CRIES: Dictionary[StringName, String] = {
	&"fire": "Aaa! Gorące!", &"lightning": "Bzzzt!", &"gas": "Ekhe, ekhe! Co za smród!"
}
const CALM_TIME := 6.0  # tyle wiking odpoczywa po udanym ataku

var village: Village
var culture: Culture
var state := State.WANDER
var effects: PowerEffects
var model: RiderModel
var awake: bool = true
## Broni wioski zamiast uciekać.
var is_warrior: bool = false
## Tekst w dymku; pusty, gdy mieszkaniec milczy.
var speech: String = ""

var _goal: Vector3
var _time_left: float = 0.0
var _think: float = 0.0
var _swing: float = 0.0
var _calm: float = 0.0
var _safe: float = 0.0
var _victim: Node3D
var _rival: Villager
var _met: Array[Rider] = []
var _speech_time: float = 0.0
var _story: int = 0
var _ticks: int = 0
var _waiting: float = 0.0  # czas od ostatniego kroku
var _dancer: Node3D  # smok, na którego patrzy zahipnotyzowany


func setup(home: Village, index: int) -> void:
	village = home
	culture = home.culture
	collision_layer = 1
	collision_mask = 0
	add_to_group("person")
	add_to_group("speaker")
	add_to_group("power_target")
	is_warrior = index < culture.warriors
	var scene := culture.warrior if is_warrior else culture.models[index % culture.models.size()]
	var look := culture.warrior_look if is_warrior else culture.looks[index % culture.looks.size()]
	var view: Node3D = scene.instantiate()
	view.set_script(preload("res://scripts/rider_model.gd"))
	view.name = "Model"
	model = view as RiderModel
	add_child(model)
	look.apply_to(model)
	FarBody.add_to(model)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7 * model.scale.y
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height / 2
	add_child(shape)
	effects = PowerEffects.new()
	effects.model = model
	effects.always = true
	add_child(effects)


func _ready() -> void:
	_goal = global_position


func _physics_process(delta: float) -> void:
	_goal += village.drift()
	if not awake:
		return
	_ticks += 1
	_waiting += delta
	if model.rhythm != 1 and _ticks % RiderModel.SLOW != 0:
		return  # z daleka nie widać, że idzie rzadszym krokiem
	_live(_waiting)
	_waiting = 0.0


func _live(delta: float) -> void:
	_time_left -= delta
	_calm = maxf(_calm - delta, 0.0)
	_safe = maxf(_safe - delta, 0.0)
	_speech_time -= delta
	if _speech_time <= 0.0:
		speech = ""
	_think -= delta
	if _think <= 0.0:
		_think = 0.25
		_decide()
	velocity = Vector3.ZERO
	if effects.is_frozen():  # lodowy posąg: czas dla niego stoi
		_time_left += delta
		_think = 0.1
		model.speed = 0.0
		return
	if effects.is_hypnotised():  # tańczy i o niczym nie myśli
		_time_left += delta
		_think = 0.1
		model.speed = 0.0
		model.gesture = &"hula"
		_look_at(_dancer.global_position if is_instance_valid(_dancer) else _goal)
		return
	if model.gesture == &"hula" and _dancer:
		_dancer = null
		model.gesture = &""
		say("Co ja tu robię?")
	if not effects.is_shocked():
		_act(delta)
	_step(delta)
	model.speed = Vector2(velocity.x, velocity.z).length()
	model.fallen = state == State.DOWN


func power_point() -> Vector3:
	return global_position + Vector3.UP


func power_radius() -> float:
	return 1.0


func receive_power(id: StringName, from: Dragon = null) -> void:
	if state == State.DOWN:
		return
	if id == &"hypnosis":  # zaczarowany nawet nie wie, że ma się o co gniewać
		_dancer = from
		if not effects.is_hypnotised():
			say("Ooo… jakie ładne kółka…", 3.0)
		effects.apply(id)
		return
	if from and from.pilot and not culture.hostile:
		village.anger(from.pilot)
	if not effects.is_burned() and not effects.is_shocked() and not effects.is_gassed():
		say(CRIES.get(id, "Ojej!"))
	effects.apply(id)


func can_be_hit() -> bool:
	return state != State.DOWN and _safe <= 0.0


## Przewraca mieszkańca. Zwraca false, gdy akurat nie można go trafić.
func get_hit(by: Node3D) -> bool:
	if not can_be_hit():
		return false
	_change(State.DOWN, DOWN_TIME)
	say("★ ★ ★", DOWN_TIME)
	_cry(&"punch")
	_cry(&"ow")
	knocked_down.emit()
	# Wiking przegoniony przez obrońców na długo traci ochotę na napady.
	var foe := by as Villager
	if culture.hostile and foe and foe.culture != culture:
		_calm = 20.0
	return true


## Zamienia na chwilę w lodowy posąg.
func freeze(seconds: float) -> void:
	if state != State.DOWN:
		say("Brrr!", seconds)
		effects.apply(&"frost", seconds)


func start_brawl(rival: Villager) -> void:
	_rival = rival
	_swing = 0.0
	_change(State.BRAWL, 7.0)


## Pokazuje dymek. Bez podanego czasu dłuższe zdania wiszą dłużej.
func say(text: String, seconds: float = 0.0) -> void:
	if text == "":
		return
	speech = text
	_speech_time = seconds if seconds > 0.0 else 1.6 + text.length() * 0.065


## Okrzyk albo odgłos bójki; pusta nazwa oznacza ciszę.
func _cry(title: StringName) -> void:
	if title != &"":
		Sounds.play_on(self, title, 65.0, -3.0)


## Miejsce nad głową, przy którym wisi dymek.
func speech_point() -> Vector3:
	var height := 0.9 if state == State.DOWN else 2.15 * model.scale.y
	return global_position + Vector3.UP * height


func can_talk() -> bool:
	return not culture.hostile and state in [State.WANDER, State.PARTY, State.GREET, State.TALK]


## Gracz zagaduje: mieszkaniec opowiada następną historię.
func talk_to(rider: Rider) -> void:
	_goal = rider.global_position
	_change(State.TALK, 5.0)
	if village.is_angry_at(rider):
		village.forgive(rider)
		say("No dobrze, wybaczamy. Ale nie rób tak więcej!")
		return
	if culture.stories.is_empty():
		return
	say(culture.stories[_story % culture.stories.size()])
	_story += 1


## Rozmowa z sąsiadem: staje przodem do niego i mówi swoją część.
func chat(partner: Villager, line: String, delay: float) -> void:
	_goal = partner.global_position
	_change(State.TALK, 7.0)
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
		if state != State.TALK:
			return
	say(line)


func _change(next: State, seconds: float) -> void:
	state = next
	_time_left = seconds
	model.gesture = &""


## Co 0,25 s wybiera, co robić dalej.
func _decide() -> void:
	if state == State.DOWN:
		if _time_left <= 0.0:
			_safe = SAFE_TIME
			_change(State.WANDER, 0.0)
			if _calm > SAFE_TIME:
				say("Odwrót! Odwrót!")
				_goal = village.random_place()
				_change(State.WANDER, 8.0)
		return
	if effects.is_burned() or effects.is_gassed():
		_flee_from(global_position + global_basis.z)
		return
	if state == State.TALK and _time_left > 0.0 and village.near_enemy(self, 11.0) == null:
		return
	if state == State.BRAWL and _time_left > 0.0 and _rival.state == State.BRAWL:
		return
	if culture.hostile:
		_decide_hostile()
	else:
		_decide_friendly()
	if state in [State.WANDER, State.PARTY, State.TALK] and _time_left <= 0.0:
		_pick_pastime()


func _decide_hostile() -> void:
	var dragon := village.near_dragon(global_position, 15.0)
	if dragon:
		if state != State.FLEE:
			say("SMOOOK!")
		_flee_from(dragon.global_position)
		return
	if _swing > 0.0:
		return
	_victim = village.find_victim(self) if _calm <= 0.0 else null
	if _victim:
		if state != State.CHASE:
			say(_pick(culture.shouts))
			_change(State.CHASE, 0.0)
			_cry(culture.shout_sound)
	elif state in [State.CHASE, State.FLEE] and _time_left <= 0.0:
		_change(State.WANDER, 0.0)


## Wojownik pilnuje wioski: rusza na wikingów i na gracza, który ją zaatakował.
func _defend() -> bool:
	if _swing > 0.0:
		return true
	_victim = village.find_intruder(self) if _calm <= 0.0 else null
	if _victim:
		if state != State.CHASE:
			say(_pick(culture.shouts))
			_change(State.CHASE, 0.0)
			_cry(culture.shout_sound)
		return true
	if state == State.CHASE:
		_change(State.WANDER, 0.0)
	return false


func _decide_friendly() -> void:
	if is_warrior and _defend():
		return
	var enemy := village.near_enemy(self, 11.0)
	if enemy and not is_warrior:
		if state != State.FLEE:
			say("Wikingowie! Uciekać!")
		_flee_from(enemy.global_position)
		return
	if state == State.FLEE and _time_left > 0.0:
		return
	var guest := village.near_rider(global_position, 6.0)
	if guest and village.is_angry_at(guest):
		if state != State.FLEE:
			say("To ten od smoka! Uciekajcie!")
		_flee_from(guest.global_position)
		return
	if guest:
		if state != State.GREET:
			_change(State.GREET, 0.0)
			_greet(guest)
		_goal = guest.global_position
	elif state in [State.GREET, State.FLEE, State.TALK]:
		_change(State.WANDER, 0.0)


func _greet(guest: Rider) -> void:
	say(_pick(culture.greetings))
	if guest in _met or guest.profile == null:
		return
	_met.append(guest)
	var gift := "Masz rybę!"
	if culture.gift_coins > 0:
		guest.profile.bag.coins += culture.gift_coins
		gift = "Masz trochę złota!"
	else:
		guest.profile.fish += 1
	say("%s %s" % [_pick(culture.greetings), gift], 3.5)


func _flee_from(danger: Vector3) -> void:
	if state != State.FLEE:
		_change(State.FLEE, 0.0)
	_time_left = 1.5
	var away := global_position - danger
	away.y = 0.0
	_goal = global_position + away.normalized() * 8.0


func _pick_pastime() -> void:
	if randf() < 0.45:
		_goal = village.place_by_fire()
		_change(State.PARTY, randf_range(9.0, 16.0))
	else:
		_goal = village.random_place()
		_change(State.WANDER, randf_range(5.0, 11.0))


func _act(delta: float) -> void:
	match state:
		State.WANDER:
			model.gesture = &""
			_walk_to(_goal, WALK, 0.6)
		State.PARTY:
			if _walk_to(_goal, WALK, 0.6):
				_look_at(village.fire_position())
				model.gesture = culture.dance
				if _speech_time < -5.0 and randf() < delta * 0.25:
					say(_pick(culture.party))
		State.GREET:
			_look_at(_goal)
			model.gesture = &"wave"
		State.TALK:
			_look_at(_goal)
			model.gesture = &"talk" if speech else &""
		State.FLEE:
			model.gesture = &"cheer"
			_walk_to(_goal, RUN, 0.3)
		State.CHASE:
			_fight(_victim, delta)
		State.BRAWL:
			_fight(_rival, delta)


## Podbiega do przeciwnika, bierze zamach i uderza.
func _fight(foe: Node3D, delta: float) -> void:
	if not is_instance_valid(foe):
		return
	if _swing > 0.0:
		_swing -= delta
		_look_at(foe.global_position)
		if _swing <= 0.0:
			model.gesture = &""
			_strike(foe)
		return
	if _walk_to(foe.global_position, RUN, REACH * 0.8):
		_swing = HIT_TIME * randf_range(0.9, 1.5)
		model.gesture = &"swing"
		_cry(&"whoosh")


func _strike(foe: Node3D) -> void:
	var in_reach := global_position.distance_to(foe.global_position) <= REACH * 1.3
	if not in_reach or not foe.get_hit(self):
		# Chybił: zanim znów się zamachnie, sprawdzi, czy wciąż jest o co walczyć.
		_victim = null
		_think = 0.0
	else:
		_calm = CALM_TIME if culture.hostile else 1.5
		say(_pick(culture.victory))
		_cry(culture.victory_sound)
		if foe is Rider and not culture.hostile:
			village.forgive(foe)  # wyrównane rachunki
		_goal = village.random_place()
		_change(State.WANDER, 5.0)


## Idzie do celu; zwraca true, gdy już tam jest.
func _walk_to(goal: Vector3, pace: float, near: float) -> bool:
	var way := goal - global_position
	way.y = 0.0
	if way.length() <= near:
		return true
	var step := village.way_to(global_position, goal)
	way = (step - global_position) * Vector3(1, 0, 1)
	_look_at(step)
	velocity = way.normalized() * pace * effects.speed_factor()
	return false


func _look_at(point: Vector3) -> void:
	var way := point - global_position
	if Vector2(way.x, way.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 0.18)


## Przesuwa po terenie, omijając domy i nie wchodząc do morza.
func _step(delta: float) -> void:
	var next := village.push_out(global_position + velocity * delta)
	var ground := village.ground_at(next)
	if ground < 0.35:
		_goal = village.random_place()
		next = global_position
		ground = village.ground_at(next)
		if ground == -INF:  # zepchnięty za krawędź wraca na środek
			next = village.place_by_fire()
			ground = next.y
	next.y = ground
	global_position = next


func _pick(lines: PackedStringArray) -> String:
	return lines[randi() % lines.size()] if not lines.is_empty() else ""
