class_name SkyBoat
extends Boat
## Latająca łódka pod balonem: cumuje przy pirsie powietrznego miasta i płynie razem z nim.

const TOP := 14.0
const BACK := 4.0
const LIFT := 6.0  # tyle metrów na sekundę się wznosi
const SINK := 7.0
const WIND := 1.5  # tyle wiatr dodaje albo zabiera
const CEILING := 170.0
const KEEL := 0.3  # tyle pod środkiem łódki jest dno
const CITY_GRIP := Vector2(105.0, 135.0)  # bliżej miasto wiezie łódkę, dalej już nie
const TURN := 58.0  # stopni na sekundę
const BOUNCE := 0.45
const BALLOON := 4.35  # wysokość środka balonu
const MASK := 1 | Island.TREE_LAYER
const PAINTS: Array[Color] = [Color("c8443a"), Color("3d7ea6"), Color("dd9a2e"), Color("7d5aa8")]
## Miejsca przy pirsach względem rynku: wzdłuż boku od strony miasta, gdzie smoki nie lądują.
## Odstęp jest większy niż odległość kamery, żeby nie wchodziła w sąsiednią łódkę.
const BERTHS: Array[Vector3] = [
	Vector3(-29.0, -10.25, 47.0),
	Vector3(-13.0, -10.25, 47.0),
	Vector3(25.0, -10.25, 47.0),
	Vector3(41.0, -10.25, 47.0)
]

## Wznoszenie (1) albo opadanie (-1).
var lift: float = 0.0
var is_landed: bool = false
## Stoi na swoim miejscu przy pirsie.
var is_moored: bool = true
var cannon: SkyCannon

var _city: SkyCity
var _vertical: float = 0.0


## Stawia łódki przy pirsach. Należą do świata, bo odlatują od miasta.
static func launch(world: Node3D, city: SkyCity) -> void:
	for i in BERTHS.size():
		var boat := SkyBoat.new()
		boat._city = city
		boat.name = "SkyBoat%d" % (i + 1)
		boat.cloth = PAINTS[i]
		boat.berth = Transform3D(
			Basis(Vector3.UP, PI / 2 if BERTHS[i].x < 6.0 else -PI / 2), BERTHS[i]
		)
		world.add_child(boat)


func _ready() -> void:
	var place := berth  # Boat zapamiętuje miejsce w świecie, a tu liczy się miejsce przy mieście
	super()
	berth = place
	global_transform = home()
	collision_mask = MASK


func _make_model() -> BoatModel:
	return SkyBoatModel.create_flying(self)


func _equip() -> void:
	add_child(SkyBoatVoice.new(self))
	cannon = SkyCannon.new(self)
	add_child(cannon)
	_add_box(Vector3(1.8, 0.9, 5.0), Vector3(0, 0.15, 0))
	var pill := CapsuleShape3D.new()
	pill.radius = 1.3
	pill.height = 7.8
	var shape := CollisionShape3D.new()
	shape.shape = pill
	shape.rotation.x = PI / 2
	shape.position.y = BALLOON
	add_child(shape)


func _seat_spots() -> Array[Vector3]:
	return [Vector3(0, -0.4, 1.3), Vector3(0, -0.4, -0.55)]


func flyer() -> SkyBoatModel:
	return model as SkyBoatModel


func title() -> String:
	return "latającej łódki"


func is_airborne() -> bool:
	return global_position.y > 4.0


func home() -> Transform3D:
	return Transform3D(berth.basis, _city.global_position + berth.origin)


## Środek pirsu, przy którym cumuje; piąta liczba znaczy „względem miasta”.
func refuge() -> Array[float]:
	return [berth.origin.x, SkyLayout.new().decks[&"harbour"].at.y + 0.1, 53.0, PI, 1.0]


func _physics_process(delta: float) -> void:
	if crew.is_empty():
		_wait(delta)
		return
	is_awake = true
	is_moored = false
	_listen()
	_fly(delta)


func top_speed() -> float:
	return TOP + tail_wind() * WIND


func go_home() -> void:
	super()
	is_moored = true
	_vertical = 0.0


func _listen() -> void:
	super()
	lift = 0.0 if crew.is_empty() or crew[0].resting else crew[0].controls.climb()


## Bez załogi wraca na cumę, a gdy jest daleko od niej, spokojnie osiada.
func _wait(delta: float) -> void:
	is_awake = _rider_gap() < AWAKE_DISTANCE
	effort = 0.0
	steer = 0.0
	lift = 0.0
	if is_moored:
		speed = 0.0
		velocity = Vector3.ZERO
		global_transform = home()
		return
	if global_position.distance_to(home().origin) < 6.0:
		_drift_home(delta)
		return
	if is_awake and not is_landed:
		lift = -0.5
	if is_awake or not is_landed:
		_fly(delta)
	else:
		global_position += _city_drift()
	_go_home_when_lonely(delta)


## Zostawiona tuż przy pirsie, sama dociąga się do cumy.
func _drift_home(delta: float) -> void:
	var goal := home()
	speed = 0.0
	global_position += _city.drift
	global_position = global_position.move_toward(goal.origin, 1.6 * delta)
	rotation.y = rotate_toward(rotation.y, goal.basis.get_euler().y, 0.7 * delta)
	is_moored = (
		global_position.distance_to(goal.origin) < 0.05
		and absf(angle_difference(rotation.y, goal.basis.get_euler().y)) < 0.02
	)


func _fly(delta: float) -> void:
	global_position += _city_drift()
	var target := effort * (top_speed() if effort > 0.0 else BACK)
	if is_landed and lift <= 0.0:
		target = clampf(target, -1.5, 2.5)  # po ziemi i wodzie tylko się sunie
	speed = move_toward(speed, target, (5.0 if absf(target) > absf(speed) else 6.5) * delta)
	rotate_y(-steer * deg_to_rad(TURN) * delta)
	var wanted := lift * (LIFT if lift > 0.0 else SINK)
	_vertical = lerpf(_vertical, wanted, 1.0 - exp(-3.0 * delta))
	if global_position.y > CEILING:
		_vertical = minf(_vertical, 0.0)
	velocity = -global_basis.z * speed + Vector3.UP * _vertical
	move_and_slide()
	_bounce()
	_touch_down()


## Odbija się od skał, drzew i budynków, zamiast się rozbijać.
func _bounce() -> void:
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		var hit := -normal.dot(-global_basis.z * speed)
		if absf(normal.y) > 0.75 or hit < 2.5:
			continue
		speed *= -BOUNCE
		model.jolt()
		Sounds.play_on(self, &"land", 60.0, -4.0)
		return


## Sprawdza, czy pod dnem jest ziemia albo woda, i nie daje zanurzyć się głębiej.
func _touch_down() -> void:
	var water := _sea.height(global_position) if _sea else -INF
	if global_position.y <= water + 0.05:
		global_position.y = water
		_vertical = maxf(_vertical, 0.0)
		is_landed = true
		return
	var ray := PhysicsRayQueryParameters3D.create(
		global_position, global_position + Vector3.DOWN * (KEEL + 0.3), 1, [get_rid()]
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	is_landed = not hit.is_empty() and hit.normal.y > 0.7


## O ile przesunęło się miasto, jeśli łódka jest przy nim. Dzięki temu łatwo przy nim lądować.
func _city_drift() -> Vector3:
	var gap := global_position.distance_to(_city.global_position)
	return _city.drift * (1.0 - smoothstep(CITY_GRIP.x, CITY_GRIP.y, gap))
