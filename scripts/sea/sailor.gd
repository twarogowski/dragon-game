class_name Sailor
extends Node
## Jeździec na wodzie: siedzi w łódce albo płynie wpław i nie daje się wciągnąć na pełne morze.

const FLOAT_DEPTH := 1.2  # tak głęboko pod wodą są stopy płynącego
const SWIM_SPEED := 0.6  # część szybkości chodu
const FAR := 15.0  # tyle od brzegu prąd zaczyna zawracać
const NEAR := 7.0  # a tu puszcza
const CURRENT := 5.0
const UNDERGROUND := 2.0  # głębiej pod terenem niż tyle gracz spadałby bez końca
const ELSEWHERE := 60.0  # tak daleko nie da się odpłynąć, więc ktoś gracza przeniósł

@export var rider: Rider

## Łódka, w której siedzi jeździec, albo null.
var boat: Boat
var is_swimming: bool = false
## Prąd właśnie niesie pływaka do brzegu.
var is_carried: bool = false

var _can_land: bool = false
var _next_look: float = 0.0
var _anchor := Vector3.INF  # ostatnie miejsce, w którym jeździec miał grunt


func _physics_process(delta: float) -> void:
	if boat == null:
		return
	_next_look -= delta
	if _next_look <= 0.0:  # szukanie brzegu kosztuje, a napis nie musi reagować natychmiast
		_next_look = 0.25
		_can_land = boat.landing_place(rider) != Vector3.INF


## Czy obok łódki jest miejsce, na którym można stanąć.
func can_land() -> bool:
	return _can_land


## Łódka z wolnym miejscem, do której można teraz wsiąść, albo null.
func boat_nearby() -> Boat:
	return null if boat or rider.mount or is_swimming and is_carried else Boat.nearest(rider)


func board(new_boat: Boat) -> void:
	boat = new_boat
	_next_look = 0.0
	is_swimming = false
	is_carried = false
	rider.velocity = Vector3.ZERO
	_set_solid(false)
	boat.board(rider)


## Wysiada na brzeg, pomost albo na smoka, który czeka obok. Na głębokiej wodzie zostaje w łódce.
func step_out() -> bool:
	var place := boat.landing_place(rider)
	if place == Vector3.INF and not rider.can_mount():
		return false
	_let_go()
	if place == Vector3.INF:
		rider.mount_up()
		return true
	var turn := rider.global_rotation.y
	rider.global_transform = Transform3D(Basis(Vector3.UP, turn), place)
	rider.reset_physics_interpolation()
	return true


## Zabiera jeźdźca z łódki bez szukania brzegu, na przykład gdy kończy grę.
func abandon() -> void:
	if boat:
		_let_go()


func seat() -> Transform3D:
	return boat.seat_of(rider).global_transform.orthonormalized()


## Czy wiosłuje: steruje wiosłówką albo pomaga jako pasażer.
func is_rowing() -> bool:
	if boat == null or boat.has_sail or rider.resting:
		return false
	return boat.crew[0] == rider or rider.controls.move().y < -0.3


## Sprawdza, czy jeździec stracił grunt pod nogami. Wywołuje to ruch jeźdźca w każdym kroku.
func check_water() -> void:
	var sea := Sea.of(get_tree())
	if sea == null or rider.fighter.active:
		is_swimming = false
		return
	var here := rider.global_position
	if here.y < -sea.depth(here) - UNDERGROUND:
		_dig_out(-sea.depth(here))
		return
	var top := sea.height(here)
	var margin := 0.0 if is_swimming else 0.1
	var was_swimming := is_swimming
	is_swimming = (
		here.y < top - FLOAT_DEPTH + 0.35 - margin and sea.depth(here) + top > FLOAT_DEPTH + margin
	)
	if not is_swimming:
		is_carried = false
		if rider.is_on_floor():
			_anchor = here
		return
	var is_new := not was_swimming and _gap(here) > NEAR
	if is_new or _gap(here) > ELSEWHERE:
		_anchor = here  # wskoczył z daleka, na przykład z grzbietu smoka
	is_carried = _gap(here) > (NEAR if is_carried else FAR)


## Prędkość pływaka: unosi się na fali, a prąd nie puszcza go za daleko.
func swim(velocity: Vector3) -> Vector3:
	var here := rider.global_position
	var wanted := Sea.of(get_tree()).height(here) - FLOAT_DEPTH
	velocity.y = clampf((wanted - here.y) * 6.0, -3.0, 4.0)
	if is_carried:
		var way := (_anchor - here) * Vector3(1, 0, 1)
		velocity = way.normalized() * CURRENT + Vector3.UP * velocity.y
	return velocity


func _gap(point: Vector3) -> float:
	return Vector2(point.x - _anchor.x, point.z - _anchor.z).length()


func _dig_out(ground: float) -> void:
	rider.global_position.y = ground + 0.3
	rider.velocity = Vector3.ZERO
	rider.reset_physics_interpolation()


func _let_go() -> void:
	boat.leave(rider)
	boat = null
	_set_solid(true)


## Kto siedzi w łódce, ten sam o nic nie zahacza.
func _set_solid(solid: bool) -> void:
	(rider.get_node("Shape") as CollisionShape3D).disabled = not solid
