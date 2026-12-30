class_name Dragon
extends CharacterBody3D
## Smok: chodzi, startuje, lata, ląduje i zieje ogniem.

signal took_off
signal landed
signal power_changed(power: DragonPower)
## Smok zmienił wygląd, budowę albo moce.
signal look_changed

enum State { GROUNDED, FLYING }

const ATTRIBUTE_BONUS := 0.06  # za każdy dołożony punkt cechy
const POWER_BONUS := 0.12
const TAKE_OFF_SPEED := 7.0
const FALL_TIME := 0.2  # po tylu sekundach bez podłoża smok rozkłada skrzydła

@export_range(1, 2) var player_id: int = 1
@export var flight: FlightSettings
@export var look: DragonLook
## Cechy smoka zmieniają lot i ogień. Bez profilu smok lata z ustawieniami z pliku.
@export var profile: PlayerProfile
## Promień świata: za tą granicą wiatr spycha smoka z powrotem.
@export var world_radius: float = 1650.0

var controls: PlayerInput
var state := State.GROUNDED
var speed: float = 0.0
var is_firing: bool = false
## Moce, które istnieją, dwie moce tego smoka i ta, której teraz używa.
var all_powers: Dictionary[StringName, DragonPower] = {}
var powers: Array[DragonPower] = []
var breath: DragonPower
## Jeździec, który kieruje smokiem, albo null.
var pilot: Rider
## Czy gracz ułożył już smoka w kreatorze.
var is_look_chosen: bool = false

var _base_flight: FlightSettings
var _move: Vector2 = Vector2.ZERO
var _climb: float = 0.0
var _wants_fire: bool = false
var _turn: float = 0.0
var _air_time: float = 0.0
var _show_off: float = 0.0
var _parked_at := Vector3.INF  # miejsce po ostatnim szukaniu zderzeń

@onready var model: DragonModel = $Model
@onready var taming: Taming = $Taming
@onready var seat: Marker3D = $Model/Dragon/Seat
@onready var effects: PowerEffects = $Effects
@onready var autopilot: DragonAutopilot = $Autopilot
@onready var _mouth: Node3D = $Model/Dragon/Skeleton3D/Head/Mouth
@onready var _shape: CollisionShape3D = $Shape
@onready var _capsule: CapsuleShape3D = _shape.shape
@onready var _belly_height: float = _shape.position.y


func _ready() -> void:
	controls = PlayerInput.new(player_id)
	for power: DragonPower in _mouth.get_children():
		all_powers[power.id] = power
	taming.changed.connect(func() -> void: model.nod())
	_base_flight = flight
	if profile:
		profile.dragon.changed.connect(_apply_attributes)
	wear(look)


func _physics_process(delta: float) -> void:
	_decide(delta)
	var move := _move
	var climb := _climb
	_turn = move_toward(_turn, move.x, 4.0 * delta)
	rotate_y(-_turn * deg_to_rad(flight.turn_speed) * delta)

	if state == State.FLYING:
		_fly(move, climb, delta)
	else:
		_walk(move, climb, delta)

	_show_off = maxf(_show_off - delta, 0.0)
	is_firing = _wants_fire or _show_off > 0.0
	breath.active = is_firing
	if _wants_fire:
		_hit_targets()
	_update_model(delta)


## Ustala, co smok chce zrobić. Lot nie wie, kto o tym decyduje: gracz czy sam smok.
func _decide(delta: float) -> void:
	_move = Vector2(0.0, 1.0 if is_flying() else 0.0)
	_climb = 0.0
	_wants_fire = false
	if pilot:
		autopilot.cancel()
	if pilot == null and autopilot.is_active:
		autopilot.steer(delta)
		_move = autopilot.move
		_climb = autopilot.climb
	elif pilot == null:
		_climb = -0.5 if is_flying() else 0.0  # bez jeźdźca spokojnie ląduje
		if taming.is_scared() and not is_flying():
			_move = Vector2(0.0, 0.45)  # spłoszony cofa się
	elif not pilot.resting:
		_move = controls.move()
		_climb = controls.climb()
		_wants_fire = controls.is_held(&"fire")
		if controls.just_pressed(&"power"):
			next_power()
	if effects.is_shocked():  # porażony traci panowanie nad lotem
		_move = Vector2(sin(Time.get_ticks_msec() * 0.03) * 0.8, 0.4)
		_climb = 0.0
		_wants_fire = false
	if effects.is_hypnotised():
		_move.x = -_move.x
	if effects.is_gassed():  # kto kaszle, ten nie zieje
		_wants_fire = false


## Zakłada wygląd z kreatora: kolory, kształty, budowę ciała i dwie moce.
func wear(new_look: DragonLook) -> void:
	look = new_look
	look.apply_to(model)
	var body := look.body()
	model.scale = body.size
	model.resize_head(body.head)
	var height: float = body.size.y
	_shape.shape = _capsule.duplicate()
	(_shape.shape as CapsuleShape3D).radius = _capsule.radius * height
	(_shape.shape as CapsuleShape3D).height = _capsule.height * height
	_shape.position.y = _belly_height * height
	var new_powers: Array[DragonPower] = [all_powers[look.power], all_powers[look.second_power]]
	var is_changed := new_powers != powers
	powers = new_powers
	_apply_attributes()
	if is_changed:
		use_power(0)
	look_changed.emit()


## Przez chwilę zieje na pokaz, nikogo nie trafiając.
func show_power(power: DragonPower, seconds: float = 1.2) -> void:
	use_power(powers.find(power))
	_show_off = seconds


## Przenosi smoka w powietrze, przodem do celu.
func start_flying_at(point: Vector3, target: Vector3) -> void:
	global_position = point
	var way := target - point
	rotation.y = atan2(-way.x, -way.z)
	speed = flight.max_speed
	velocity = forward() * speed
	if not is_flying():
		_take_off(0.0)
	reset_physics_interpolation()


func next_power() -> void:
	use_power(powers.find(breath) + 1)


func use_power(index: int) -> void:
	if breath:
		breath.active = false
	breath = powers[posmod(index, powers.size())]
	power_changed.emit(breath)


func power_point() -> Vector3:
	return global_position + Vector3.UP


func power_radius() -> float:
	return 1.5


func receive_power(id: StringName, _from: Dragon = null) -> void:
	effects.apply(id)


func _hit_targets() -> void:
	for target: Node3D in get_tree().get_nodes_in_group("power_target"):
		if target == self or target == pilot:
			continue
		if breath.reaches(target.power_point(), target.power_radius()):
			target.receive_power(breath.id, self)


func is_flying() -> bool:
	return state == State.FLYING


func forward() -> Vector3:
	return -global_basis.z


## Przelicza lot od wartości z pliku, więc punkty nigdy się nie nakładają.
func _apply_attributes() -> void:
	var body := look.body()
	var speed_bonus: float = body.speed * _bonus(&"speed", ATTRIBUTE_BONUS)
	var agility_bonus: float = body.agility * _bonus(&"agility", ATTRIBUTE_BONUS)
	var strength_bonus: float = body.strength * _bonus(&"strength", ATTRIBUTE_BONUS)
	flight = _base_flight.duplicate()
	flight.cruise_speed *= speed_bonus
	flight.max_speed *= speed_bonus
	flight.turn_speed *= agility_bonus
	flight.acceleration *= agility_bonus
	flight.climb_speed *= strength_bonus
	flight.dive_bonus *= strength_bonus
	for power in powers:
		power.strength = body.power * _bonus(&"power", POWER_BONUS)


func _bonus(id: StringName, per_point: float) -> float:
	return profile.dragon.bonus(id, per_point) if profile else 1.0


func _fly(move: Vector2, climb: float, delta: float) -> void:
	var target := flight.cruise_speed
	if move.y < 0.0:
		target = lerpf(target, flight.max_speed, -move.y)
	else:
		target = lerpf(target, 0.0, move.y)
	target += flight.dive_bonus * maxf(-climb, 0.0) * (1.0 - maxf(move.y, 0.0))
	target *= effects.speed_factor()
	speed = move_toward(speed, target, flight.acceleration * delta)

	var lift := climb * (flight.climb_speed if climb > 0.0 else flight.dive_speed)
	var vertical := lerpf(velocity.y, lift, 1.0 - exp(-4.0 * delta))
	if global_position.y >= flight.max_height:
		vertical = minf(vertical, 0.0)
	velocity = forward() * speed + Vector3.UP * vertical + _wind()
	move_and_slide()

	if is_on_floor() and climb <= 0.0:
		state = State.GROUNDED
		_air_time = 0.0
		landed.emit()
	elif is_on_wall():
		speed = minf(speed, get_real_velocity().length())


func _walk(move: Vector2, climb: float, delta: float) -> void:
	# Po lądowaniu smok wyhamowuje, zamiast stanąć w miejscu.
	speed = move_toward(speed, -move.y * flight.walk_speed, 22.0 * delta)
	velocity = forward() * speed + Vector3.UP * (velocity.y - flight.gravity * delta) + _wind()
	if climb > 0.0:
		_take_off(TAKE_OFF_SPEED)
	elif _is_parked():
		velocity = Vector3.ZERO
		return
	move_and_slide()
	_parked_at = global_position
	_air_time = 0.0 if is_on_floor() else _air_time + delta
	if state == State.GROUNDED and _air_time > FALL_TIME:
		_take_off(velocity.y)


## Stoi na nieruchomej ziemi i nikt nim nie kieruje, więc nie trzeba szukać zderzeń.
func _is_parked() -> bool:
	if speed != 0.0 or not is_on_floor() or global_position != _parked_at:
		return false
	if autopilot.is_settled():
		return true
	return pilot == null and not autopilot.is_active and _is_on_land()


## Czy pod łapami jest ląd wyspy. Miasto i statki płyną, więc na nich smok nie odpoczywa.
func _is_on_land() -> bool:
	var touch := get_last_slide_collision()
	var thing := touch.get_collider() as Node if touch else null
	while thing:
		if thing is Island:
			return true
		thing = thing.get_parent()
	return false


func _take_off(vertical: float) -> void:
	state = State.FLYING
	velocity.y = vertical
	took_off.emit()


func _wind() -> Vector3:
	var flat := Vector3(global_position.x, 0.0, global_position.z)
	return -flat.normalized() * maxf(flat.length() - world_radius, 0.0) * 1.5


func _update_model(delta: float) -> void:
	var flying := is_flying()
	var bank := -_turn * deg_to_rad(flight.bank_angle) if flying else 0.0
	var pitch := 0.0
	if flying:
		pitch = clampf(velocity.y / flight.climb_speed, -1.0, 1.0) * deg_to_rad(flight.pitch_angle)
	var ease_out := 1.0 - exp(-6.0 * delta)
	model.rotation.z = lerp_angle(model.rotation.z, bank, ease_out)
	model.rotation.x = lerp_angle(model.rotation.x, pitch, ease_out)
	model.flying = flying
	model.effort = clampf(velocity.y / flight.climb_speed, -1.0, 1.0)
	model.walk_speed = 0.0 if flying else speed
	model.turn = _turn
	model.roaring = is_firing or taming.is_scared()
