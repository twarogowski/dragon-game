class_name Fighter
extends Node
## Walka pieszo: miecz, serca, upadek i podnoszenie kolegi.
## Działa w lochach i w podniebnych ruinach.

signal hearts_changed
signal fell
signal stood_up

const SWORD: PackedScene = preload("res://assets/models/sword.glb")
const HEARTS := 5
const HEARTS_AFTER_RESCUE := 2
const RESCUE_TIME := 2.0  # tyle sekund trzeba przytrzymać klawisz
const RESCUE_DISTANCE := 2.6
const SWING_TIME := 0.42
const HIT_AT := 0.16  # po tylu sekundach zamachu ostrze trafia
const REACH := 2.5
const AIM := 3.4  # z tylu metrów postać sama odwraca się do potwora
const SAFE_TIME := 1.1
const EFFECT_TIME: Dictionary[StringName, float] = {&"frost": 0.8, &"fire": 2.5}
const STRENGTH_BONUS := 0.12
const KNOCK := 5.5

@export var rider: Rider

## Czy jeździec teraz walczy: jest w lochu albo budzi strażników w ruinach.
var active: bool = false
## Walczy pod gołym niebem, a nie w lochu.
var is_outside: bool = false
var hearts: int = HEARTS
var is_down: bool = false
## Jak bardzo kolega już pomógł, od 0 do 1.
var rescue: float = 0.0
## Ostatnie bezpieczne miejsce, na które można wyciągnąć jeźdźca z dołu.
var safe_spot := Vector3.ZERO
## Po czym się tu chodzi; loch podaje to przy wejściu.
var step_sound: StringName = &"step_stone"

var _swing: float = -1.0
var _safe: float = 0.0
var _held: Array[Node3D] = []
var _sword: Item


func _ready() -> void:
	rider.model_changed.connect(_hold_gear)
	if rider.profile:
		rider.profile.bag.changed.connect(_change_sword)


func _physics_process(delta: float) -> void:
	if not active:
		return
	_safe = maxf(_safe - delta, 0.0)
	if (
		rider.is_on_floor()
		and not Trapdoor.is_over_any(rider.get_tree(), rider.global_position, 0.6)
	):
		safe_spot = rider.global_position
	if _swing >= 0.0:
		var before := _swing
		_swing += delta
		if before < HIT_AT and _swing >= HIT_AT:
			_strike()
		if _swing >= SWING_TIME:
			_swing = -1.0
	rider.model.strike = _swing / SWING_TIME if _swing >= 0.0 else -1.0
	var friend := fallen_friend()
	if friend and rider.controls.is_held(&"interact"):
		friend.help(delta)


func is_underground() -> bool:
	return active and not is_outside


func enter(outside: bool = false) -> void:
	active = true
	is_outside = outside
	is_down = false
	hearts = HEARTS
	rescue = 0.0
	_safe = SAFE_TIME
	safe_spot = rider.global_position
	_hold_gear()
	hearts_changed.emit()


func leave() -> void:
	active = false
	is_outside = false
	is_down = false
	_swing = -1.0
	rider.model.strike = -1.0
	_hold_gear()
	hearts_changed.emit()


func attack() -> void:
	if not active or is_down or _swing >= 0.0:
		return
	_swing = 0.0
	var target := _nearest(AIM, 0.1)
	if target:
		var way := target.global_position - rider.global_position
		rider.rotation.y = atan2(-way.x, -way.z)
	Sounds.play_on(rider, &"whoosh", 30.0, -10.0)


func can_be_hurt() -> bool:
	return active and not is_down and _safe == 0.0 and not rider.magic.is_shielded()


## Cios potwora. Tarcza i chwila po poprzednim ciosie chronią przed kolejnym.
func take_hit(from: Vector3, damage: int = 1, effect := &"") -> bool:
	if not can_be_hurt():
		return false
	hearts = maxi(hearts - damage, 0)
	_safe = SAFE_TIME
	if effect != &"":
		rider.effects.apply(effect, EFFECT_TIME[effect], true)
	var toughness := rider.race.toughness if rider.race else 1.0
	var away := rider.global_position - from
	away.y = 0.0
	rider.velocity = (away.normalized() * 6.0 + Vector3.UP * 2.5) / sqrt(toughness)
	Sounds.play_on(rider, &"punch", 40.0, -3.0)
	Sounds.play_on(rider, &"ow", 40.0, -6.0)
	if hearts == 0:
		is_down = true
		rescue = 0.0
		_swing = -1.0
		rider.model.strike = -1.0
		fell.emit()
	hearts_changed.emit()
	return true


## Wyciąga jeźdźca z dołu. Upadek kosztuje jedno serce, chyba że chroni go tarcza.
func climb_out() -> void:
	take_hit(rider.global_position)
	rider.velocity = Vector3.ZERO
	rider.global_position = safe_spot + Vector3.UP * 0.1
	rider.reset_physics_interpolation()


func heal(amount: int) -> void:
	if is_down:
		return
	hearts = mini(hearts + amount, HEARTS)
	hearts_changed.emit()


## Leżący kolega w zasięgu ręki albo null.
func fallen_friend() -> Fighter:
	if not active or is_down:
		return null
	for other: Rider in rider.get_tree().get_nodes_in_group("rider"):
		if other != rider and other.fighter.active and other.fighter.is_down:
			if other.global_position.distance_to(rider.global_position) < RESCUE_DISTANCE:
				return other.fighter
	return null


## Kolega pomaga wstać; po RESCUE_TIME sekundach jeździec znów stoi.
func help(delta: float) -> void:
	rescue += delta / RESCUE_TIME
	if rescue < 1.0:
		return
	is_down = false
	rescue = 0.0
	hearts = HEARTS_AFTER_RESCUE
	_safe = SAFE_TIME * 2.0
	Sounds.play_on(rider, &"cheer", 30.0, -8.0)
	stood_up.emit()
	hearts_changed.emit()


func damage() -> float:
	return rider.bonus(&"strength", STRENGTH_BONUS) * (_sword.sword_power if _sword else 1.0)


func _strike() -> void:
	for monster: Monster in _monsters_near(REACH, 0.25):
		var way := monster.global_position - rider.global_position
		monster.take_hit(damage(), way.normalized() * KNOCK)
		if _sword and _sword.sword_chill > 0.0:
			monster.freeze(_sword.sword_chill)
		Sounds.play_on(rider, &"sword_hit", 40.0, -12.0)
	for wall: SecretWall in rider.get_tree().get_nodes_in_group("breakable"):
		var way := wall.global_position - rider.global_position
		var near := way.length() < REACH + DungeonShell.DOOR_WIDTH / 2
		if near and absf(wall.to_local(rider.global_position).z) < REACH:
			if way.normalized().dot(-rider.global_basis.z) > 0.25:
				wall.hit()


func _nearest(reach: float, facing: float) -> Monster:
	var best: Monster = null
	var best_gap := INF
	for monster in _monsters_near(reach, facing):
		var gap := monster.global_position.distance_to(rider.global_position)
		if gap < best_gap:
			best_gap = gap
			best = monster
	return best


## Potwory przed jeźdźcem; facing: 1 to dokładnie na wprost, 0 z boku.
func _monsters_near(reach: float, facing: float) -> Array[Monster]:
	var found: Array[Monster] = []
	var ahead := -rider.global_basis.z
	for monster: Monster in rider.get_tree().get_nodes_in_group("monster"):
		var way := monster.global_position - rider.global_position
		var gap := Vector2(way.x, way.z).length() - monster.girth()
		var flat := Vector3(way.x, 0, way.z).normalized()
		if gap < reach and absf(way.y) < 3.0 and (flat.dot(ahead) > facing or gap < 0.4):
			found.append(monster)
	return found


func _change_sword() -> void:
	if rider.profile.bag.worn.get(Item.Slot.SWORD) != _sword:
		_hold_gear()


## W lochu jeździec trzyma miecz i pochodnię. Nowy model po zmianie rasy bierze je od nowa.
func _hold_gear() -> void:
	for thing in _held:
		if is_instance_valid(thing):
			thing.queue_free()
	_held.clear()
	rider.model.holds_light = is_underground()
	_sword = rider.profile.bag.worn.get(Item.Slot.SWORD) if rider.profile else null
	if not active:
		return
	var sword: Node3D = (_sword.model if _sword else SWORD).instantiate()
	Prop.paint_model(sword, _sword.color if _sword else Color.WHITE)
	rider.model.place(&"ForearmR").add_child(sword)
	_held = [sword]
	if is_underground():
		var torch := HandTorch.new()
		rider.model.place(&"ForearmL").add_child(torch)
		_held.append(torch)
