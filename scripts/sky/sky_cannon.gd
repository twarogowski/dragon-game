class_name SkyCannon
extends Node3D
## Działko na dziobie: strzela pasażer, a gdy nikogo nie wiezie, sternik.
## Mierzy przed dziób, a pirata albo drugiego gracza w pobliżu tej linii łapie samo.

signal fired(shot: SkyShot)

const LOAD := 2.0
const SPEED := 42.0
const RISE := 4.0  # kula wylatuje trochę w górę
const REACH := 105.0
const PIRATE_CONE := 0.42  # radianów od kierunku dziobu
const PLAYER_CONE := 0.2
const STEP := 0.12  # co tyle sekund lotu sprawdza, gdzie spadnie kula
const LOOK := 0.1

var boat: SkyBoat
## Miejsce, w które teraz poleciałaby kula.
var aim := Vector3.INF
## Statek, łódka albo smok, w który celuje, albo null.
var target: Node3D

var _load: float = 0.0
var _look: float = 0.0
var _speed: Vector3
var _ring := MeshInstance3D.new()
var _paint: StandardMaterial3D


func _init(of_boat: SkyBoat) -> void:
	boat = of_boat


func _ready() -> void:
	var quad := QuadMesh.new()
	_paint = SpellWave.glow(Color.WHITE, 0.0)
	_paint.albedo_texture = _circle()
	_paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_paint.billboard_keep_scale = true
	_paint.no_depth_test = true
	_ring.mesh = quad
	_ring.material_override = _paint
	_ring.top_level = true
	_ring.visible = false
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func gunner() -> Rider:
	return null if boat.crew.is_empty() else boat.crew[-1]


func _physics_process(delta: float) -> void:
	_load = maxf(_load - delta, 0.0)
	var rider := gunner()
	if rider == null or boat.is_landed:
		_ring.visible = false
		target = null
		return
	_look -= delta
	if _look <= 0.0:
		_look = LOOK
		_take_aim()
	_show_ring(delta)
	if _load == 0.0 and not rider.resting and rider.controls.is_held(&"fire"):
		shoot(rider)


func shoot(rider: Rider) -> void:
	_load = LOAD
	_take_aim()
	var from := boat.flyer().muzzle()
	fired.emit(SkyShot.fire(boat, rider, from, _speed))
	boat.flyer().recoil()
	DustBurst.at(boat, from, 0.7, Color("ffcf6b"))
	Sounds.play_on(self, &"cannon", 200.0, -6.0)


func _take_aim() -> void:
	var from := boat.flyer().muzzle()
	target = _find_target(from)
	if target:
		aim = _lead(target, from)
		var time := from.distance_to(aim) / SPEED
		_speed = (aim - from) / time + Vector3.UP * SkyShot.GRAVITY * time / 2.0
	else:
		_speed = -boat.global_basis.z * SPEED + Vector3.UP * RISE
		aim = _landing(from)
	boat.flyer().point_cannon(_speed)


## Tam, gdzie cel będzie, gdy kula doleci.
func _lead(thing: Node3D, from: Vector3) -> Vector3:
	var spot := _middle(thing)
	var time := from.distance_to(spot) / SPEED
	var ship := thing as Ship
	if ship:
		return spot - ship.global_basis.z * ship.speed * time
	return spot + (thing as CharacterBody3D).velocity * time


func _find_target(from: Vector3) -> Node3D:
	var best: Node3D = null
	var best_angle := PIRATE_CONE
	for ship: Ship in get_tree().get_nodes_in_group("ship"):
		if ship.raid and ship.raid.mood != Raid.Mood.FLEE:
			var angle := _angle(ship, from)
			if angle < best_angle:
				best = ship
				best_angle = angle
	if best or not PowerEffects.allowed:
		return best
	best_angle = PLAYER_CONE
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var craft := SkyShot.craft_of(rider)
		if craft and craft != boat and _angle(craft, from) < best_angle:
			best = craft
			best_angle = _angle(craft, from)
	return best


## Kąt w poziomie między dziobem a celem; INF, gdy cel jest za daleko.
func _angle(thing: Node3D, from: Vector3) -> float:
	var way := _middle(thing) - from
	if way.length() > REACH:
		return INF
	var ahead := -boat.global_basis.z
	return absf(Vector2(ahead.x, ahead.z).angle_to(Vector2(way.x, way.z)))


func _middle(thing: Node3D) -> Vector3:
	return (thing as Ship).power_point() if thing is Ship else thing.global_position + Vector3.UP


func _landing(from: Vector3) -> Vector3:
	var here := from
	var speed := _speed
	for i in roundi(SkyShot.LIFE / STEP):
		var next := here + speed * STEP + Vector3.DOWN * SkyShot.GRAVITY * STEP * STEP / 2.0
		var hit := SkyShot.hit_between(self, here, next, boat)
		if not hit.is_empty():
			return hit.position
		speed.y -= SkyShot.GRAVITY * STEP
		here = next
	return here


## Celownik ma na ekranie zawsze podobną wielkość; na złapanym celu robi się czerwony.
func _show_ring(delta: float) -> void:
	var goal := aim + Vector3.UP * (0.0 if target else 0.5)
	if _ring.visible:
		goal = _ring.global_position.lerp(goal, 1.0 - exp(-12.0 * delta))
	_ring.visible = true
	_ring.global_position = goal
	_ring.scale = Vector3.ONE * clampf(goal.distance_to(global_position) * 0.075, 1.5, 9.0)
	_paint.albedo_color = Color(1.0, 0.36, 0.2, 0.95) if target else Color(1.0, 0.95, 0.7, 0.75)


static func _circle() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.09, 0.13, 0.7, 0.76, 0.9, 0.98])
	var on := Color.WHITE
	var off := Color(1, 1, 1, 0)
	fade.colors = PackedColorArray([on, on, off, off, on, on, off])
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 128
	dot.height = 128
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot
