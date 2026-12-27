class_name Villager
extends CharacterBody3D
## Mieszkaniec wioski. Nikt tu nie ginie: trafiony przewraca się, a po chwili wstaje.

signal knocked_down

enum State { WANDER, PARTY, GREET, CHASE, FLEE, BRAWL, DOWN }

const WALK := 1.5
const RUN := 5.3
const SIGHT := 24.0
const REACH := 1.8
const HIT_TIME := 0.55  # od zamachu do trafienia
const DOWN_TIME := 2.8
const SAFE_TIME := 5.0  # tyle po wstaniu nikt go nie atakuje
const CALM_TIME := 6.0  # tyle wiking odpoczywa po udanym ataku

var village: Village
var culture: Culture
var state := State.WANDER
var effects: PowerEffects
var model: RiderModel
var awake: bool = true

var _goal: Vector3
var _time_left: float = 0.0
var _think: float = 0.0
var _swing: float = 0.0
var _calm: float = 0.0
var _safe: float = 0.0
var _victim: Node3D
var _rival: Villager
var _met: Array[Rider] = []
var _bubble := Label3D.new()
var _bubble_time: float = 0.0


func setup(home: Village, index: int) -> void:
	village = home
	culture = home.culture
	collision_layer = 1
	collision_mask = 0
	add_to_group("person")
	add_to_group("power_target")
	var kind := index % culture.models.size()
	var view: Node3D = culture.models[kind].instantiate()
	view.set_script(preload("res://scripts/rider_model.gd"))
	view.name = "Model"
	model = view as RiderModel
	add_child(model)
	culture.looks[index % culture.looks.size()].apply_to(model)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 150.0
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
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 64
	_bubble.outline_size = 18
	_bubble.pixel_size = 0.006
	_bubble.position.y = 2.35 * model.scale.y
	_bubble.visibility_range_end = 45.0
	add_child(_bubble)


func _ready() -> void:
	_goal = global_position


func _physics_process(delta: float) -> void:
	if not awake:
		return
	_time_left -= delta
	_calm = maxf(_calm - delta, 0.0)
	_safe = maxf(_safe - delta, 0.0)
	_bubble_time -= delta
	_bubble.visible = _bubble_time > 0.0
	_think -= delta
	if _think <= 0.0:
		_think = 0.25
		_decide()
	velocity = Vector3.ZERO
	if not effects.is_shocked():
		_act(delta)
	_step(delta)
	model.speed = Vector2(velocity.x, velocity.z).length()
	model.fallen = state == State.DOWN


func power_point() -> Vector3:
	return global_position + Vector3.UP


func power_radius() -> float:
	return 1.0


func receive_power(id: StringName) -> void:
	if state == State.DOWN:
		return
	if not effects.is_burned() and not effects.is_shocked():
		say("Aaa! Gorące!" if id == &"fire" else "Bzzzt!")
	effects.apply(id)


func can_be_hit() -> bool:
	return state != State.DOWN and _safe <= 0.0


## Przewraca mieszkańca. Zwraca false, gdy akurat nie można go trafić.
func get_hit(_by: Node3D) -> bool:
	if not can_be_hit():
		return false
	_change(State.DOWN, DOWN_TIME)
	say("★ ★ ★", DOWN_TIME)
	knocked_down.emit()
	return true


func start_brawl(rival: Villager) -> void:
	_rival = rival
	_swing = 0.0
	_change(State.BRAWL, 7.0)


func say(text: String, seconds: float = 2.6) -> void:
	_bubble.text = text
	_bubble_time = seconds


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
		return
	if effects.is_burned():
		_flee_from(global_position + global_basis.z)
		return
	if state == State.BRAWL and _time_left > 0.0 and _rival.state == State.BRAWL:
		return
	if culture.hostile:
		_decide_hostile()
	else:
		_decide_friendly()
	if state in [State.WANDER, State.PARTY] and _time_left <= 0.0:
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
	elif state in [State.CHASE, State.FLEE] and _time_left <= 0.0:
		_change(State.WANDER, 0.0)


func _decide_friendly() -> void:
	var enemy := village.near_enemy(self, 11.0)
	if enemy:
		if state != State.FLEE:
			say("Wikingowie! Uciekać!")
		_flee_from(enemy.global_position)
		return
	if state == State.FLEE and _time_left > 0.0:
		return
	var guest := village.near_rider(global_position, 6.0)
	if guest:
		if state != State.GREET:
			_change(State.GREET, 0.0)
			_greet(guest)
		_goal = guest.global_position
	elif state in [State.GREET, State.FLEE]:
		_change(State.WANDER, 0.0)


func _greet(guest: Rider) -> void:
	say(_pick(culture.greetings))
	if guest in _met or guest.profile == null:
		return
	_met.append(guest)
	guest.profile.fish += 1
	say("%s Masz rybę!" % _pick(culture.greetings), 3.5)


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
				model.gesture = &"cheer" if culture.hostile else &"hula"
				if _bubble_time < -5.0 and randf() < delta * 0.25:
					say(_pick(culture.party))
		State.GREET:
			_look_at(_goal)
			model.gesture = &"wave"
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


func _strike(foe: Node3D) -> void:
	if global_position.distance_to(foe.global_position) > REACH * 1.3:
		return
	if foe.get_hit(self):
		_calm = CALM_TIME
		say("Ha, ha, ha!")
		_goal = village.random_place()
		_change(State.WANDER, 5.0)


## Idzie do celu; zwraca true, gdy już tam jest.
func _walk_to(goal: Vector3, pace: float, near: float) -> bool:
	var way := goal - global_position
	way.y = 0.0
	if way.length() <= near:
		return true
	_look_at(goal)
	velocity = way.normalized() * pace * effects.speed_factor()
	return false


func _look_at(point: Vector3) -> void:
	var way := point - global_position
	if Vector2(way.x, way.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 0.18)


## Przesuwa po terenie, omijając domy i nie wchodząc do morza.
func _step(delta: float) -> void:
	var next := village.push_out(global_position + velocity * delta)
	var ground := village.island.height_at(next)
	if ground < 0.35:
		_goal = village.random_place()
		next = global_position
		ground = village.island.height_at(next)
	next.y = ground
	global_position = next


func _pick(lines: PackedStringArray) -> String:
	return lines[randi() % lines.size()] if not lines.is_empty() else ""
