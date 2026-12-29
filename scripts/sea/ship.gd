class_name Ship
extends AnimatableBody3D
## Duży statek z załogą: pływa po swojej trasie i omija wyspy oraz inne statki.

const NEAR := 22.0  # tak blisko punktu trasy statek płynie już do następnego
const PUSH := 0.6  # jak szybko rusza i hamuje
const AWARE := 60.0  # z takiej odległości ustępuje innym
const LIVELY := 320.0  # bliżej gracza niż tyle kołysze się na falach

var kind: ShipKind
var speed: float = 0.0
## Ile sekund jeszcze stoi.
var rest: float = 0.0
## Jak mocno skręca: od -1 do 1.
var steer: float = 0.0
var is_lively: bool = false
var model: ShipModel
## Punkty trasy, odwiedzane w kółko.
var stops: PackedVector3Array

var _chart: SeaChart
var _next: int = 1
var _way: PackedVector3Array
var _sea: Sea


func setup(new_kind: ShipKind, chart: SeaChart, new_stops: PackedVector3Array) -> void:
	kind = new_kind
	_chart = chart
	stops = new_stops
	position = stops[0]
	rest = kind.pause
	add_to_group("ship")
	sync_to_physics = false
	collision_mask = 0
	var to := stops[1] - stops[0]
	rotation.y = atan2(-to.x, -to.z)


func _ready() -> void:
	_sea = Sea.of(get_tree())
	model = ShipModel.create(self)
	add_child(model)
	var box := BoxShape3D.new()
	box.size = Vector3(kind.half_width * 1.8, 1.8, kind.length * 0.86)
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)


func _physics_process(delta: float) -> void:
	is_lively = _rider_gap() < LIVELY
	_sail(delta)
	var wave := _swell() if is_lively else 0.0
	global_position.y = lerpf(global_position.y, wave, 1.0 - exp(-2.0 * delta))


## Płynie do następnego punktu trasy, a na postoju stoi.
func _sail(delta: float) -> void:
	if rest > 0.0:
		rest -= delta
		speed = move_toward(speed, 0.0, PUSH * delta)
		steer = 0.0
		_glide(delta)
		return
	if _way.is_empty():
		_way = _chart.way(global_position, stops[_next])
		if _way.is_empty():
			_arrive()
			return
	var gap := _flat_gap(_way[0])
	var is_last := _way.size() == 1
	if gap < (6.0 if is_last and kind.pause > 0.0 else NEAR):
		_way.remove_at(0)
		if _way.is_empty():
			_arrive()
		return
	var goal := kind.speed
	if is_last and kind.pause > 0.0:
		goal = minf(goal, sqrt(2.0 * PUSH * gap) + 0.4)
	_head_for(_way[0], goal, delta)


func _arrive() -> void:
	_next = (_next + 1) % stops.size()
	rest = kind.pause


## Skręca w stronę punktu i płynie; w ostrym zakręcie zwalnia.
func _head_for(point: Vector3, top: float, delta: float) -> void:
	var to := point - global_position
	var angle := angle_difference(global_rotation.y, atan2(-to.x, -to.z))
	angle += _give_way()
	steer = clampf(angle * 2.0, -1.0, 1.0)
	rotate_y(steer * deg_to_rad(kind.turn) * delta)
	var pace := lerpf(1.0, 0.25, clampf(absf(angle) / 1.2, 0.0, 1.0))
	speed = move_toward(speed, top * pace, PUSH * delta * (1.0 if speed < top * pace else 2.5))
	_glide(delta)


func _glide(delta: float) -> void:
	global_position += -global_basis.z * speed * delta


## Statki mijają się prawą stroną. Zwraca poprawkę kursu.
func _give_way() -> float:
	for other: Ship in get_tree().get_nodes_in_group("ship"):
		if other == self:
			continue
		var local := to_local(other.global_position)
		if local.z < 0.0 and Vector2(local.x, local.z).length() < AWARE:
			if _chart.is_open(global_position + global_basis * Vector3(30, 0, -30)):
				return -0.9
	return 0.0


## Duży kadłub uśrednia fale, które ma pod sobą.
func _swell() -> float:
	var sum := 0.0
	for z: float in [-0.35, 0.0, 0.35]:
		sum += _sea.height(global_transform * Vector3(0, 0, z * kind.length))
	return sum / 3.0


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _rider_gap() -> float:
	var best := INF
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			best = minf(best, rider.global_position.distance_to(global_position))
	return best
