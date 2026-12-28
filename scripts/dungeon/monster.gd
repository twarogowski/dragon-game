class_name Monster
extends CharacterBody3D
## Potwór z lochu: śpi, budzi się na widok jeźdźca, goni go, unosi broń i uderza.
## Pokonany rozpada się na dym i iskry.

signal died

enum State { SLEEP, CHASE, WINDUP, STRIKE, REST, SLAM, AIM, DIG }

const GRAVITY := 22.0
const STRIKE_TIME := 0.28
const TALK_CHANCE := 0.4  # tak często odzywa się przed ciosem
const SLAM_EVERY := 6.5
const SLAM_WINDUP := 1.1
const SOLO_HEALTH := 0.65  # strażnik ma tyle życia, gdy gra jeden gracz
const LOSE_SIGHT := 18.0
const SIDESTEP_TIME := 0.7
const AIM_TIME := 0.7
const SHOT_FROM := 3.5  # bliżej niż tyle metrów woli uderzyć
const SHOT_REACH := 14.0
const DIG_TIME := 2.4
const DIG_SPEED := 6.5
const DIG_WARNING := 0.6  # tyle sekund przed wyskokiem stoi w miejscu, żeby dało się odskoczyć

var kind: MonsterKind
var health: float
var max_health: float
var state := State.SLEEP
var model: RiderModel

var _left: float = 0.0
var _frozen: float = 0.0
var _slam: float = SLAM_EVERY * 0.6
var _shot: float = 0.0
var _trail: float = 0.0
var _push := Vector3.ZERO
var _home: Vector3
var _stuck: float = 0.0
var _side: float = 0.0
var _called_minions: bool = false
var _overlay := StandardMaterial3D.new()
var _flash: float = 0.0


static func create(new_kind: MonsterKind, players: int) -> Monster:
	var monster := Monster.new()
	monster.kind = new_kind
	monster.max_health = new_kind.health
	if new_kind.is_boss and players == 1:
		monster.max_health *= SOLO_HEALTH
	monster.health = monster.max_health
	return monster


func _ready() -> void:
	add_to_group("monster")
	collision_mask = 1
	floor_snap_length = 0.3
	var view: Node3D = kind.model.instantiate()
	view.set_script(kind.motion)
	model = view as RiderModel
	add_child(model)
	model.scale = Vector3.ONE * kind.size
	model.position.y = kind.hover
	Prop.paint_model(model, kind.paint)
	_shot = randf_range(0.4, 1.0) * kind.shot_every
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38 * kind.size
	capsule.height = 1.75 * kind.size
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height / 2
	add_child(shape)
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_home = global_position


func _exit_tree() -> void:
	_cover(false)


## Promień ciała, od którego liczy się zasięg miecza.
func girth() -> float:
	return 0.38 * kind.size


func is_awake() -> bool:
	return state != State.SLEEP


func _physics_process(delta: float) -> void:
	_frozen = maxf(_frozen - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_paint()
	var wish := Vector3.ZERO
	if _frozen == 0.0:
		wish = _think(delta)
	_push = _push.move_toward(Vector3.ZERO, 16.0 * delta)
	velocity.x = wish.x + _push.x
	velocity.z = wish.z + _push.z
	velocity.y -= GRAVITY * delta
	move_and_slide()
	model.speed = Vector2(wish.x, wish.z).length()
	model.process_mode = PROCESS_MODE_DISABLED if _frozen > 0.0 else PROCESS_MODE_INHERIT


## Odzywa się swoim głosem; strażnika słychać dalej i głośniej.
func say() -> void:
	_sound(kind.voice, 60.0 if kind.is_boss else 26.0, 1.0 if kind.is_boss else -6.0)


func _sound(title: StringName, reach: float, volume: float, source: Node3D = self) -> void:
	var player := Sounds.play_on(source, title, reach, volume)
	if player:
		player.pitch_scale *= kind.pitch


## Zwraca prędkość, z jaką potwór chce iść.
func _think(delta: float) -> Vector3:
	var target := _target()
	_left -= delta
	match state:
		State.SLEEP:
			if target and _gap(target) < kind.sight:
				wake()
		State.CHASE:
			return _chase(target, delta)
		State.WINDUP:
			model.strike = 0.2
			if target:
				_face(target.global_position, 5.0 * delta)
			if _left <= 0.0:
				_enter(State.STRIKE, STRIKE_TIME)
				_hit_ahead()
		State.STRIKE:
			model.strike = remap(maxf(_left, 0.0), STRIKE_TIME, 0.0, 0.35, 1.0)
			if _left <= 0.0:
				model.strike = -1.0
				_enter(State.REST, kind.rest)
		State.SLAM:
			model.gesture = &"cheer"
			if _left <= 0.0:
				model.gesture = &""
				ShockWave.burst(self, kind.damage, kind.slam_color)
				_enter(State.REST, kind.rest * 1.4)
		State.AIM:
			model.strike = 0.2
			if target:
				_face(target.global_position, 6.0 * delta)
			if _left <= 0.0:
				model.strike = -1.0
				if target:
					MonsterShot.fire(self, target)
				_enter(State.REST, kind.rest)
		State.DIG:
			return _dig(target, delta)
		State.REST:
			if _left <= 0.0:
				_enter(State.CHASE, 0.0)
	return Vector3.ZERO


func wake() -> void:
	if state == State.SLEEP:
		_enter(State.CHASE, 0.0)
		say()


func _chase(target: Rider, delta: float) -> Vector3:
	if target == null or _gap(target) > LOSE_SIGHT:
		if global_position.distance_to(_home) < 0.6:
			state = State.SLEEP
			return Vector3.ZERO
		return _walk_to(_home, delta) * 0.7
	if kind.is_boss:
		_slam -= delta
		if _slam <= 0.0:
			_slam = SLAM_EVERY
			_enter(
				State.DIG if kind.burrows else State.SLAM, DIG_TIME if kind.burrows else SLAM_WINDUP
			)
			return Vector3.ZERO
	if kind.shot_every > 0.0:
		_shot -= delta
		if _shot <= 0.0 and _gap(target) > SHOT_FROM and _gap(target) < SHOT_REACH:
			_shot = kind.shot_every
			_enter(State.AIM, AIM_TIME)
			return Vector3.ZERO
	if _gap(target) - girth() < kind.reach:
		_enter(State.WINDUP, kind.windup)
		if randf() < TALK_CHANCE:
			say()
		return Vector3.ZERO
	return _walk_to(target.global_position, delta)


## Pod ziemią widać tylko kurz, który biegnie do gracza. Potem potwór wyskakuje.
func _dig(target: Rider, delta: float) -> Vector3:
	_trail -= delta
	if model.visible:
		model.visible = false
		Sounds.play_on(self, &"dragon_step", 50.0, 2.0)
	if _trail <= 0.0:
		_trail = 0.16
		DustBurst.at(self, global_position + Vector3.UP * 0.2, 0.9, Color("8a6a48"))
	if _left <= 0.0:
		model.visible = true
		ShockWave.burst(self, kind.damage, kind.slam_color)
		say()
		_enter(State.REST, kind.rest * 1.4)
	if target == null or _left < DIG_WARNING or _gap(target) < 0.6:
		return Vector3.ZERO
	var way := target.global_position - global_position
	return Vector3(way.x, 0, way.z).normalized() * DIG_SPEED


## Idzie prosto do celu, a gdy utknie na filarze, robi kilka kroków w bok.
func _walk_to(goal: Vector3, delta: float) -> Vector3:
	var way := goal - global_position
	way.y = 0.0
	way = way.normalized()
	_side = maxf(absf(_side) - delta, 0.0) * signf(_side)
	var real := get_real_velocity()
	_stuck = _stuck + delta if Vector2(real.x, real.z).length() < kind.speed * 0.35 else 0.0
	if _stuck > 0.35 and _side == 0.0:
		_side = SIDESTEP_TIME * (1.0 if randf() < 0.5 else -1.0)
		_stuck = 0.0
	if _side != 0.0:
		way = (way * 0.25 + way.cross(Vector3.UP) * signf(_side)).normalized()
	_face(global_position + way, 8.0 * delta)
	return way * kind.speed


func _face(point: Vector3, weight: float) -> void:
	var way := point - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), minf(weight, 1.0))


func _hit_ahead() -> void:
	Sounds.play_on(self, &"whoosh", 30.0, -8.0)
	for rider in _standing():
		var way := rider.global_position - global_position
		way.y = 0.0
		if way.length() - girth() < kind.reach + 0.5 and way.normalized().dot(-basis.z) > 0.4:
			rider.fighter.take_hit(global_position, kind.damage, kind.effect)


## Zwraca prawdę, gdy potwór padł od tego ciosu.
func take_hit(damage: float, push := Vector3.ZERO) -> bool:
	if health <= 0.0 or (state == State.DIG and not model.visible and not is_all_over()):
		return false
	wake()
	health -= damage
	_flash = 0.14
	_sound(kind.hurt_sound, 40.0, -4.0)
	_push += push / kind.size
	if health <= 0.0:
		_fall_apart()
		return true
	# Lekki potwór traci zamach, a strażnikowi cios w tym nie przeszkadza.
	if not kind.is_boss and state in [State.WINDUP, State.CHASE]:
		model.strike = -1.0
		_enter(State.REST, 0.35)
	if kind.is_boss and not _called_minions and health <= max_health / 2:
		_called_minions = true
		_call_minions()
	return false


func freeze(seconds: float) -> void:
	_frozen = seconds * (0.35 if kind.is_boss else 1.0)


func _call_minions() -> void:
	if kind.minion == null:
		return
	say()
	for i in kind.minion_count:
		var side := 1.0 if i % 2 == 0 else -1.0
		var away := basis.x * side * (2.6 + i / 2)
		_spawn(kind.minion, away)
		DustBurst.at(self, global_position + away + Vector3.UP, 1.0, kind.slam_color)


## Po zwycięstwie rozpada się wszystko, nawet to, co siedzi pod ziemią.
func is_all_over() -> bool:
	var dungeon := _dungeon()
	return dungeon != null and dungeon.is_won


func _split() -> void:
	if kind.splits_into == null or is_all_over():
		return
	for i in kind.split_count:
		_spawn(
			kind.splits_into, Vector3.RIGHT.rotated(Vector3.UP, TAU * i / kind.split_count) * 0.7
		)


## Nowy potwór obok tego, od razu obudzony.
func _spawn(new_kind: MonsterKind, away: Vector3) -> void:
	var small := Monster.create(new_kind, 1)
	get_parent().add_child(small)
	small.global_position = global_position + away + Vector3.UP * 0.2
	small.reset_physics_interpolation()
	small._home = small.global_position
	small.wake()


func _fall_apart() -> void:
	remove_from_group("monster")
	DustBurst.at(self, global_position + Vector3.UP * kind.size, kind.size, Color("ffd98a"))
	_sound(kind.death_sound, 45.0, 2.0 if kind.is_boss else -3.0, _echo())
	died.emit()
	_split()
	var dungeon := _dungeon()
	if dungeon:
		dungeon.reward(self)
	queue_free()


## Miejsce, z którego słychać rozpad, gdy potwora już nie ma.
func _echo() -> Node3D:
	var spot := Node3D.new()
	get_parent().add_child(spot)
	spot.global_position = global_position
	spot.child_exiting_tree.connect(func(_player: Node) -> void: spot.queue_free())
	return spot


func _dungeon() -> Dungeon:
	var above := get_parent()
	while above and not above is Dungeon:
		above = above.get_parent()
	return above


func _enter(new_state: State, seconds: float) -> void:
	state = new_state
	_left = seconds


func _target() -> Rider:
	var best: Rider = null
	for rider in _standing():
		if best == null or _gap(rider) < _gap(best):
			best = rider
	return best


func _standing() -> Array[Rider]:
	var found: Array[Rider] = []
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.fighter.active and not rider.fighter.is_down:
			found.append(rider)
	return found


func _gap(rider: Rider) -> float:
	return rider.global_position.distance_to(global_position)


func _paint() -> void:
	if _flash > 0.0:
		_overlay.albedo_color = Color(1, 1, 1, 0.7)
	elif _frozen > 0.0:
		_overlay.albedo_color = Color(0.7, 0.92, 1.0, 0.7)
	_cover(_flash > 0.0 or _frozen > 0.0)


func _cover(on: bool) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = _overlay if on else null
