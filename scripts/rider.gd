class_name Rider
extends CharacterBody3D
## Jeździec: chodzi, biega, skacze, zbiera ryby i wsiada na swojego smoka.

signal mounted
signal dismounted
## Wiking trafił jeźdźca; stolen mówi, czy zabrał rybę.
signal was_hit(stolen: bool)
## Jeździec gwizdnął; heard mówi, czy smok posłucha.
signal whistled(heard: bool)
## Jeździec chce handlować.
signal shop_entered(merchant: Merchant)
## Eliksir zaczął działać.
signal boosted(potion: Item)
## Jeździec zmienił rasę i ma nowy model.
signal model_changed

const ATTRIBUTE_BONUS := 0.06  # za każdy dołożony punkt cechy
const STAMINA_BONUS := 0.2
const CALL_DISTANCE := 9.0
const TALK_DISTANCE := 3.6
const DIZZY_TIME := 1.5
const SAFE_TIME := 7.0
const REST_TIME := 3.0  # tyle sekund trwa pełny odpoczynek
const SPEED_BOOST := 1.5
const JUMP_BOOST := 2.6
const TIRED_UNTIL := 0.3  # zmęczony jeździec pobiegnie dopiero od tego poziomu sił
const FASTEST_FLOOR := 16.0  # szybciej porusza się tylko lecący smok, a on nikogo nie porywa

@export_range(1, 2) var player_id: int = 1
@export var settings: RiderSettings
@export var look: RiderLook
@export var profile: PlayerProfile
@export var dragon: Dragon
## Nieprawda, gdy gra tylko jeden gracz, a to jest drugi jeździec.
@export var playing: bool = true

var controls: PlayerInput
## Rasa wybrana przez gracza albo null.
var race: Race:
	get:
		return profile.race if profile else null
## Smok, na którym siedzi jeździec, albo null.
var mount: Dragon
## Lina albo kosz, który niesie teraz jeźdźca, albo null.
var carrier: SkyCarrier
## Jeździec stoi, gdy gracz ogląda kartę postaci.
var resting: bool = false
## Siły do biegu, od 0 do 1.
var stamina: float = 1.0
var is_sprinting: bool = false

## Działające eliksiry i ile sekund im zostało.
var boosts: Dictionary[StringName, float] = {}

var _tired: bool = false
var _dizzy: float = 0.0
var _safe: float = 0.0
var _ride: Vector3 = Vector3.ZERO  # ruch podłogi, z której jeździec skoczył

@onready var model: RiderModel = $Model
@onready var effects: PowerEffects = $Effects
@onready var magic: Magic = $Magic
@onready var fighter: Fighter = $Fighter
@onready var sailor: Sailor = $Sailor
@onready var _shape: CollisionShape3D = $Shape


func _ready() -> void:
	controls = PlayerInput.new(player_id)
	platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING  # ruch podłogi po skoku dolicza _move
	if look:
		look.apply_to(model)
	if profile:
		profile.bag.drunk.connect(_drink)
		profile.race_changed.connect(_become_race)
		_become_race()


func _process(_delta: float) -> void:
	if mount:
		global_transform = mount.seat.global_transform.orthonormalized()  # smok bywa większy
	elif sailor.boat:
		global_transform = sailor.seat()
	# Niski krasnolud siada tak samo wysoko jak człowiek.
	model.position.y = model.seat_lift() if mount or sailor.boat else 0.0


func _physics_process(delta: float) -> void:
	for id: StringName in boosts.keys():
		boosts[id] -= delta
		if boosts[id] <= 0.0:
			boosts.erase(id)
	var is_free := not resting and _dizzy == 0.0 and not fighter.is_down and carrier == null
	if controls.just_pressed(&"interact") and is_free:
		var thing := Usable.nearest(self)
		var portal := PortalNetwork.beside(self)
		if can_dismount():
			dismount()
		elif sailor.ship_nearby():
			sailor.climb(sailor.ship_nearby())
		elif sailor.boat:
			sailor.step_out()
		elif thing:
			if thing.can_use(self):
				thing.use(self)
		elif shop_nearby():
			shop_entered.emit(shop_nearby())
		elif can_mount():
			mount_up()
		elif sailor.boat_nearby():
			sailor.board(sailor.boat_nearby())
		elif portal:
			PortalNetwork.of(get_tree()).turn(portal)
		elif can_feed():
			dragon.taming.feed(profile)
		elif talk_partner():
			talk_partner().talk_to(self)
	if mount == null and controls.just_pressed(&"power") and is_free:
		if fighter.active:
			fighter.attack()
		else:
			call_dragon()
	if mount == null and is_free and not effects.is_frozen():
		if controls.just_pressed(&"down") and not sailor.is_flying():
			magic.cast()
		elif controls.just_pressed(&"spell"):
			magic.next_spell()
	if sailor.boat:
		velocity = Vector3.ZERO
		is_sprinting = false
	elif mount == null and carrier == null:
		_move(delta)
		_scare_wary_dragon()
	_safe = maxf(_safe - delta, 0.0)
	_dizzy = maxf(_dizzy - delta, 0.0)
	model.fallen = _dizzy > 0.5 or fighter.is_down
	model.sitting = mount != null or sailor.boat != null
	model.stroke = sailor.arm_stroke()
	model.swimming = sailor.is_swimming and mount == null
	model.hanging = carrier != null and carrier.is_hanging()
	model.speed = 0.0 if mount else Vector2(velocity.x, velocity.z).length()
	model.airborne = (
		mount == null
		and sailor.boat == null
		and carrier == null
		and not sailor.is_swimming
		and not is_on_floor()
	)


## Sprzedawca, przy którym stoi jeździec, chyba że smok jest bliżej.
func shop_nearby() -> Merchant:
	if mount or sailor.boat:
		return null
	for merchant: Merchant in get_tree().get_nodes_in_group("merchant"):
		var gap := merchant.global_position.distance_to(global_position)
		if gap < TALK_DISTANCE:
			var is_dragon_closer := (
				is_near_dragon() and dragon.global_position.distance_to(global_position) < gap
			)
			return null if is_dragon_closer else merchant
	return null


## Czy smok jest na tyle daleko, że warto go zawołać.
func can_call_dragon() -> bool:
	if mount or dragon == null or dragon.pilot or dragon.autopilot.is_active or fighter.active:
		return false
	return global_position.distance_to(dragon.global_position) > CALL_DISTANCE


## Gwiżdże na smoka. Oswojony przylatuje i ląduje obok, nieufny nie słucha.
func call_dragon() -> void:
	if not can_call_dragon():
		return
	var heard := dragon.taming.is_tame()
	if heard:
		if Ship.under(get_tree(), global_position):
			dragon.autopilot.catch(self, null)  # porywa z pokładu, bo statek płynie dalej
		else:
			dragon.autopilot.call_to(self)
	whistled.emit(heard)


## Najbliższy mieszkaniec, z którym można porozmawiać, albo null.
func talk_partner() -> Villager:
	if mount or sailor.boat:
		return null
	var best: Villager = null
	var best_gap := TALK_DISTANCE
	for person in get_tree().get_nodes_in_group("person"):
		var villager := person as Villager
		if villager and villager.can_talk():
			var gap := villager.global_position.distance_to(global_position)
			if gap < best_gap:
				best_gap = gap
				best = villager
	return best


func can_mount() -> bool:
	return is_near_dragon() and dragon.taming.is_tame()


func can_feed() -> bool:
	if not is_near_dragon() or dragon.taming.is_tame() or dragon.taming.is_scared():
		return false
	return profile != null and profile.fish > 0


func is_near_dragon() -> bool:
	if mount or dragon == null or dragon.pilot or dragon.is_flying():
		return false
	return global_position.distance_to(dragon.global_position) <= settings.mount_distance


func can_dismount() -> bool:
	return mount != null and not mount.is_flying()


func mount_up() -> void:
	mount = dragon
	mount.pilot = self
	velocity = Vector3.ZERO
	is_sprinting = false
	_shape.disabled = true
	mounted.emit()


func dismount() -> void:
	var side := mount.global_basis.x * 2.4 + Vector3.UP * 0.2
	global_transform = Transform3D(
		Basis(Vector3.UP, mount.global_rotation.y), mount.global_position + side
	)
	mount.pilot = null
	mount = null
	velocity = Vector3.ZERO
	_shape.disabled = false
	reset_physics_interpolation()
	dismounted.emit()


func can_be_hit() -> bool:
	if mount or sailor.boat or _safe > 0.0 or magic.is_shielded() or fighter.active:
		return false
	return not Merchant.keeps_peace_at(get_tree(), global_position)


## Cios wikinga: odrzuca, zabiera rybę i na chwilę ogłusza. Potem jest czas na ucieczkę.
func get_hit(by: Node3D) -> bool:
	if not can_be_hit():
		return false
	var toughness := race.toughness if race else 1.0
	_dizzy = DIZZY_TIME / toughness
	_safe = SAFE_TIME
	var away := global_position - by.global_position
	away.y = 0.0
	velocity = (away.normalized() * 7.0 + Vector3.UP * 4.5) / sqrt(toughness)
	var thief := by as Villager
	var stolen := thief != null and thief.culture.hostile and profile != null and profile.fish > 0
	if stolen:
		profile.fish -= 1
	was_hit.emit(stolen)
	return true


func power_point() -> Vector3:
	return global_position + Vector3.UP


func power_radius() -> float:
	return 1.0


func receive_power(id: StringName, _from: Dragon = null) -> void:
	if not magic.is_shielded():
		effects.apply(id)


func walk_speed() -> float:
	return (
		settings.walk_speed * bonus(&"dexterity", ATTRIBUTE_BONUS) * _boost(&"speed", SPEED_BOOST)
	)


func sprint_speed() -> float:
	return (
		settings.sprint_speed * bonus(&"dexterity", ATTRIBUTE_BONUS) * _boost(&"speed", SPEED_BOOST)
	)


func jump_height() -> float:
	var talent := race.jump if race else 1.0
	return settings.jump_height * talent * bonus(&"strength", 0.12) * _boost(&"jump", JUMP_BOOST)


func sprint_time() -> float:
	var talent := race.stamina if race else 1.0
	return settings.stamina * talent * bonus(&"endurance", STAMINA_BONUS)


## Zakłada model i strój wybranej rasy, także w trakcie gry.
func _become_race() -> void:
	if race == null:
		return
	look = race.looks[player_id - 1]
	if model.scene_file_path == race.model.resource_path:
		look.apply_to(model)
	else:
		var old := model
		var view: Node3D = race.model.instantiate()
		view.set_script(preload("res://scripts/rider_model.gd"))
		view.name = "Model"
		model = view as RiderModel
		look.apply_to(model)
		effects.change_model(model)
		remove_child(old)
		add_child(model)
		RiderLook.take_off(old)
		old.queue_free()
	model_changed.emit()


func _move(delta: float) -> void:
	var stunned := resting or effects.is_shocked() or effects.is_frozen() or _dizzy > 0.0
	stunned = stunned or fighter.is_down
	var move := Vector2.ZERO if stunned else controls.move()
	if effects.is_hypnotised():
		move.x = -move.x
	sailor.check_water()
	rotate_y(-move.x * deg_to_rad(settings.turn_speed) * delta)

	var wants_sprint := not stunned and controls.is_held(&"fire") and move.y < 0.0
	wants_sprint = wants_sprint and not sailor.is_swimming
	is_sprinting = wants_sprint and not _tired
	if is_sprinting:
		stamina = maxf(stamina - delta / sprint_time(), 0.0)
		_tired = stamina == 0.0
	else:
		stamina = minf(stamina + delta / REST_TIME, 1.0)
		_tired = _tired and stamina < TIRED_UNTIL

	var target := -move.y * (sprint_speed() if is_sprinting else walk_speed())
	target *= effects.speed_factor()
	if sailor.is_swimming:
		target *= Sailor.SWIM_SPEED
	if move.y > 0.0:
		target *= 0.6  # tyłem idzie się wolniej
	var flat := -global_basis.z * target
	var grip := 40.0 if is_on_floor() else 12.0
	if _dizzy > 0.0:
		grip = 7.0
	velocity.x = move_toward(velocity.x, flat.x, grip * delta)
	velocity.z = move_toward(velocity.z, flat.z, grip * delta)
	velocity.y -= settings.gravity * delta
	if is_on_floor() and not stunned and controls.just_pressed(&"up"):
		velocity.y = sqrt(2.0 * settings.gravity * jump_height())
	if sailor.is_swimming:
		velocity = sailor.swim(velocity)
	# W powietrzu leci dalej z miastem, z którego skoczył, zamiast zostawać w tyle.
	if is_on_floor():
		_ride = get_platform_velocity()
		if _ride.length() > FASTEST_FLOOR:
			_ride = Vector3.ZERO
		move_and_slide()
	else:
		velocity += _ride
		move_and_slide()
		velocity -= _ride


func _scare_wary_dragon() -> void:
	if not is_sprinting or dragon == null:
		return
	if global_position.distance_to(dragon.global_position) < dragon.taming.scare_distance:
		dragon.taming.scare()


func _drink(potion: Item) -> void:
	if potion.effect == &"mana":
		magic.mana = magic.max_mana()
	else:
		boosts[potion.effect] = potion.seconds
	Sounds.play_on(self, &"potion", 30.0)
	boosted.emit(potion)


func _boost(id: StringName, factor: float) -> float:
	return factor if boosts.has(id) else 1.0


func bonus(id: StringName, per_point: float) -> float:
	return profile.rider.bonus(id, per_point) if profile else 1.0
