class_name Boat
extends CharacterBody3D
## Łódka: wiosłowa albo z żaglem. Za sterem siedzi pierwszy, kto wsiadł, a drugi jest pasażerem.

signal boarded(rider: Rider)
signal left(rider: Rider)

const REACH := 4.2  # z tak bliska można wsiąść
const SHALLOW := 0.95  # do takiej głębokości można wysiąść prosto do wody
const AWAKE_DISTANCE := 260.0  # dalej pusta łódka stoi w miejscu i nic nie kosztuje
const LONELY_TIME := 180.0  # po tylu sekundach pusta łódka wraca na pomost
const LONELY_DISTANCE := 70.0
const MODELS: Dictionary[bool, PackedScene] = {
	false: preload("res://assets/models/rowboat.glb"),
	true: preload("res://assets/models/sailboat.glb")
}

@export var has_sail: bool = false
@export var cloth: Color = Color("c8443a")

var speed: float = 0.0
var steer: float = 0.0
## Jak mocno załoga chce płynąć: od -1 (do tyłu) do 1.
var effort: float = 0.0
var crew: Array[Rider] = []
## Ktoś jest na tyle blisko, że łódka się kołysze.
var is_awake: bool = true
## Pomost, do którego należy łódka.
var dock: Dock
## Miejsce przy pomoście, na które wraca porzucona łódka.
var berth: Transform3D

var _lonely: float = 0.0
var _sea: Sea
var _seats: Array[Marker3D] = []

@onready var model: BoatModel = _make_model()


func _init() -> void:
	add_to_group("boat")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 1


func _ready() -> void:
	_sea = Sea.of(get_tree())
	berth = global_transform
	add_child(model)
	_equip()
	for spot in _seat_spots():
		var seat := Marker3D.new()
		seat.position = spot
		model.add_child(seat)
		_seats.append(seat)


func _make_model() -> BoatModel:
	return BoatModel.create(self)


## Kolizja i głos.
func _equip() -> void:
	add_child(BoatVoice.new(self))
	var box := Vector3(2.3, 1.0, 6.6) if has_sail else Vector3(1.6, 0.8, 4.4)
	_add_box(box, Vector3(0, 0.1, 0))


func _add_box(size: Vector3, middle: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = middle
	add_child(shape)


## Miejsce sternika, a potem pasażera.
func _seat_spots() -> Array[Vector3]:
	if has_sail:
		return [Vector3(0, -0.28, 2.7), Vector3(0.35, -0.3, 1.2)]
	return [Vector3(0, -0.42, 0.0), Vector3(0, -0.4, 1.55)]


## Jak nazwać ją w podpowiedzi: „wsiądź do …”.
func title() -> String:
	return "żaglówki" if has_sail else "wiosłówki"


## Czy unosi się w powietrzu. Zwykła łódka nigdy.
func is_airborne() -> bool:
	return false


## Bezpieczne miejsce dla gracza, którego łódki już nie ma, zapisane tak jak w SaveGame.
func refuge() -> Array[float]:
	var deck := dock.deck_place()
	return [deck.x, deck.y, deck.z, dock.global_rotation.y]


## Miejsce, na które wraca pusta łódka.
func home() -> Transform3D:
	return berth


func _physics_process(delta: float) -> void:
	is_awake = not crew.is_empty() or _rider_gap() < AWAKE_DISTANCE
	if not is_awake:
		speed = 0.0
		_go_home_when_lonely(delta)
		return
	_listen()
	var top := top_speed()
	var target := effort * (top if effort > 0.0 else 2.5)
	speed = move_toward(speed, target, (3.2 if absf(target) > absf(speed) else 1.8) * delta)
	# Na wiosłach skręca się prawie w miejscu, a ster żaglówki działa dopiero w ruchu.
	var grip := clampf(0.25 + absf(speed) / 7.0, 0.0, 1.0) * 42.0 if has_sail else 62.0
	rotate_y(-steer * deg_to_rad(grip) * delta)
	velocity = -global_basis.z * speed
	move_and_slide()
	if is_on_wall():
		speed = minf(speed, get_real_velocity().length())
	global_position.y = _sea.height(global_position)
	_go_home_when_lonely(delta)


## Najwyższa szybkość w tej chwili: zależy od wiatru albo od liczby wioślarzy.
func top_speed() -> float:
	if not has_sail:
		return 10.0 if crew.size() == 2 and _pulls(crew[1]) else 7.0
	return lerpf(6.0, 15.0, smoothstep(-1.0, 1.0, tail_wind()))


## 1, gdy wiatr wieje prosto w plecy, a -1, gdy prosto w twarz.
func tail_wind() -> float:
	return _sea.wind().dot(-global_basis.z)


func _listen() -> void:
	effort = 0.0
	steer = 0.0
	if crew.is_empty() or crew[0].resting:
		return
	var move := crew[0].controls.move()
	effort = -move.y
	steer = move.x if move.y <= 0.0 else -move.x


func _pulls(rider: Rider) -> bool:
	return not rider.resting and rider.controls.move().y < -0.3


## Najbliższa łódka z wolnym miejscem albo null.
static func nearest(rider: Rider) -> Boat:
	var best: Boat = null
	var best_gap := REACH
	for boat: Boat in rider.get_tree().get_nodes_in_group("boat"):
		var gap := boat.gap_to(rider.global_position)
		if boat.crew.size() < 2 and gap < best_gap:
			best = boat
			best_gap = gap
	return best


## Odległość od środka pokładu, a nie od jednego punktu, bo łódka jest długa.
func gap_to(point: Vector3) -> float:
	var local := to_local(point)
	local.z = maxf(absf(local.z) - (2.6 if has_sail else 1.4), 0.0)
	return local.length()


func seat_of(rider: Rider) -> Marker3D:
	return _seats[maxi(crew.find(rider), 0)]


func board(rider: Rider) -> void:
	crew.append(rider)
	_lonely = 0.0
	boarded.emit(rider)


## Kula armatnia: łódka traci szybkość i mocno się kołysze, ale nie tonie.
func jolt() -> void:
	speed *= 0.3
	model.jolt()


func leave(rider: Rider) -> void:
	crew.erase(rider)
	left.emit(rider)


## Miejsce, na które można wysiąść: pomost, plaża albo płycizna. INF, gdy wokół jest głęboko.
func landing_place(rider: Rider) -> Vector3:
	var best := Vector3.INF
	var best_cost := INF
	var space := get_world_3d().direct_space_state
	for i in 32:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0)
		var spot := global_position + way * (2.6 if i < 16 else 4.6)
		var ray := PhysicsRayQueryParameters3D.create(
			spot + Vector3.UP * 3.0, spot + Vector3.DOWN * SHALLOW, 1
		)
		ray.exclude = [get_rid(), rider.get_rid()]
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < 0.7 or hit.collider is CharacterBody3D:
			continue
		# Najchętniej wysiada na suche deski albo piasek blisko łódki.
		var cost: float = spot.distance_to(global_position) - hit.position.y * 2.0
		if cost < best_cost:
			best_cost = cost
			best = hit.position + Vector3.UP * 0.1
	return best


func _go_home_when_lonely(delta: float) -> void:
	if not crew.is_empty() or global_position.distance_to(home().origin) < 6.0:
		_lonely = 0.0
		return
	_lonely += delta
	if _lonely > LONELY_TIME and _rider_gap() > LONELY_DISTANCE:
		go_home()


func _rider_gap() -> float:
	var best := INF
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			best = minf(best, rider.global_position.distance_to(global_position))
	return best


func go_home() -> void:
	global_transform = home()
	speed = 0.0
	_lonely = 0.0
	reset_physics_interpolation()
