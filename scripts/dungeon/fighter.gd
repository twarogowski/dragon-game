class_name Fighter
extends Node
## Walka pieszo w lochach: miecz, serca, upadek i podnoszenie kolegi. Na powierzchni śpi.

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
const STRENGTH_BONUS := 0.12
const KNOCK := 5.5

@export var rider: Rider

## Czy jeździec jest teraz w lochu.
var active: bool = false
var hearts: int = HEARTS
var is_down: bool = false
## Jak bardzo kolega już pomógł, od 0 do 1.
var rescue: float = 0.0

var _swing: float = -1.0
var _safe: float = 0.0
var _held: Array[Node3D] = []


func _ready() -> void:
	rider.model_changed.connect(_hold_gear)


func _physics_process(delta: float) -> void:
	if not active:
		return
	_safe = maxf(_safe - delta, 0.0)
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


func enter() -> void:
	active = true
	is_down = false
	hearts = HEARTS
	rescue = 0.0
	_safe = SAFE_TIME
	_hold_gear()
	hearts_changed.emit()


func leave() -> void:
	active = false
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
func take_hit(from: Vector3, damage: int = 1) -> bool:
	if not can_be_hurt():
		return false
	hearts = maxi(hearts - damage, 0)
	_safe = SAFE_TIME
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
	return rider.bonus(&"strength", STRENGTH_BONUS)


func _strike() -> void:
	var hit := false
	for monster: Monster in _monsters_near(REACH, 0.25):
		var way := monster.global_position - rider.global_position
		monster.take_hit(damage(), way.normalized() * KNOCK)
		hit = true
	if hit:
		Sounds.play_on(rider, &"punch", 40.0, -4.0)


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


## W lochu jeździec trzyma miecz i pochodnię. Nowy model po zmianie rasy bierze je od nowa.
func _hold_gear() -> void:
	for thing in _held:
		if is_instance_valid(thing):
			thing.queue_free()
	_held.clear()
	rider.model.holds_light = active
	if not active:
		return
	var sword: Node3D = SWORD.instantiate()
	Prop.paint_model(sword, Color.WHITE)
	rider.model.place(&"ForearmR").add_child(sword)
	var torch := HandTorch.new()
	rider.model.place(&"ForearmL").add_child(torch)
	_held = [sword, torch]
