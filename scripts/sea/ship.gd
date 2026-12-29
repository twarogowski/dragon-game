class_name Ship
extends AnimatableBody3D
## Duży statek z załogą: pływa po swojej trasie i omija wyspy oraz inne statki.

const NEAR := 22.0  # tak blisko punktu trasy statek płynie już do następnego
const PUSH := 0.6  # jak szybko rusza i hamuje
const AWARE := 60.0  # z takiej odległości ustępuje innym
const COURTESY := 1.6  # tak wolno płynie przyjazny statek, gdy obok jest łódka
const WELCOME := 32.0
const REACH := 4.5  # tyle od burty może być ten, kto wspina się na pokład
const HIGH := 7.0  # wyżej niż tyle nad wodą na pokład już się nie wejdzie
const ROCK := 0.4  # duży statek kołysze się słabiej niż łódka
const LIVELY := 320.0  # bliżej gracza niż tyle kołysze się na falach

var kind: ShipKind
var speed: float = 0.0
## Ile sekund jeszcze stoi.
var rest: float = 0.0
## Jak mocno skręca: od -1 do 1.
var steer: float = 0.0
var is_lively: bool = false
var model: ShipModel
var crew: ShipCrew
## Gracze, którzy są na pokładzie, pieszo albo na smoku.
var guests: Array[Rider] = []
## Punkty trasy, odwiedzane w kółko.
var stops: PackedVector3Array
## Kapitan piratów albo null na przyjaznym statku.
var raid: Raid
## Mnożnik szybkości, na przykład podczas ucieczki.
var haste: float = 1.0

var _chart: SeaChart
var _next: int = 1
var _heading: float = 0.0
var _tilt: Vector2 = Vector2.ZERO  # przechył do przodu i na bok
var _way: PackedVector3Array
var _sea: Sea
var _voice: ShipVoice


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
	crew = ShipCrew.new(self)
	add_child(crew)
	_voice = ShipVoice.new()
	add_child(_voice)
	if kind.is_hostile:
		raid = Raid.new(self, _chart)
		add_child(raid)
		add_to_group("power_target")
	var shape := CollisionShape3D.new()
	shape.shape = model.solid
	add_child(shape)
	_heading = rotation.y


func _physics_process(delta: float) -> void:
	is_lively = _rider_gap() < LIVELY
	crew.wake(is_lively)
	_voice.wake(is_lively)
	_count_guests()
	if raid:
		raid.think(delta)
	var before := _heading
	_sail(delta)
	_ride_waves(delta)
	_turn_guests(_heading - before)


## Płynie do następnego punktu trasy, a na postoju stoi.
func _sail(delta: float) -> void:
	var chased := raid.course() if raid else Vector3.INF
	if chased != Vector3.INF:
		_head_for(chased, kind.speed, delta)
		return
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
	var goal := kind.speed * haste
	if _is_boat_near():
		goal = COURTESY
	if is_last and kind.pause > 0.0:
		goal = minf(goal, sqrt(2.0 * PUSH * gap) + 0.4)
	_head_for(_way[0], goal, delta)


## Płynie od razu do podanego punktu trasy. -1 to najbliższy.
func change_course(stop: int) -> void:
	if stop < 0:
		stop = 0
		for i in stops.size():
			if _flat_gap(stops[i]) < _flat_gap(stops[stop]):
				stop = i
	_next = stop
	_way.clear()
	rest = 0.0


func power_point() -> Vector3:
	return global_position + Vector3.UP * 3.0


func power_radius() -> float:
	return kind.length * 0.3


func receive_power(_id: StringName, from: Dragon = null) -> void:
	if raid and from:
		raid.burn(from.pilot)


func to_save() -> Array[float]:
	var spot := global_position
	return [spot.x, spot.z, _heading, float(_next), maxf(rest, 0.0)]


## Mapa mogła się zmienić, więc na mieliznę statek nie wróci.
func restore(data: Array) -> void:
	if data.size() != 5 or not _chart.is_open(Vector3(data[0], 0, data[1])):
		return
	global_position = Vector3(data[0], 0, data[1])
	_heading = data[2]
	rotation = Vector3(0, _heading, 0)
	_next = posmod(int(data[3]), stops.size())
	rest = minf(data[4], kind.pause)
	_way.clear()
	reset_physics_interpolation()


func _arrive() -> void:
	_next = (_next + 1) % stops.size()
	rest = kind.pause


## Skręca w stronę punktu i płynie; w ostrym zakręcie zwalnia.
func _head_for(point: Vector3, top: float, delta: float) -> void:
	var to := point - global_position
	var angle := angle_difference(_heading, atan2(-to.x, -to.z))
	angle += _give_way()
	steer = clampf(angle * 2.0, -1.0, 1.0)
	_heading += steer * deg_to_rad(kind.turn) * delta
	var pace := lerpf(1.0, 0.25, clampf(absf(angle) / 1.2, 0.0, 1.0))
	speed = move_toward(speed, top * pace, PUSH * delta * (1.0 if speed < top * pace else 2.5))
	_glide(delta)


func _glide(delta: float) -> void:
	global_position += Vector3.FORWARD.rotated(Vector3.UP, _heading) * speed * delta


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


## Statek, na którego pokładzie jest punkt, albo null.
static func under(tree: SceneTree, point: Vector3) -> Ship:
	for ship: Ship in tree.get_nodes_in_group("ship"):
		if ship.carries(point):
			return ship
	return null


## Statek, na który gracz może się wspiąć z łódki albo z wody.
static func beside(rider: Rider) -> Ship:
	for ship: Ship in rider.get_tree().get_nodes_in_group("ship"):
		var local := ship.to_local(rider.global_position)
		var side := absf(local.x) - ship.kind.half_width
		if side < REACH and absf(local.y) < HIGH and absf(local.z) < ship.kind.length * 0.5 + 1.0:
			return ship
	return null


func carries(point: Vector3) -> bool:
	var local := to_local(point)
	return (
		absf(local.x) < kind.half_width + 0.2
		and absf(local.z) < kind.length * 0.5
		and local.y > 0.2
		and local.y < 9.0
	)


## Miejsce na pokładzie przy burcie, najbliżej punktu.
func ladder_place(point: Vector3) -> Vector3:
	var local := to_local(point)
	var side := signf(local.x) if local.x != 0.0 else 1.0
	var space := get_world_3d().direct_space_state
	var middle := clampf(local.z, -kind.length * 0.2, kind.length * 0.2)
	for step: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
		for wide: float in [0.62, 0.45]:
			var spot := Vector3(side * kind.half_width * wide, 5.0, middle + step)
			var ray := PhysicsRayQueryParameters3D.create(
				to_global(spot), to_global(spot + Vector3.DOWN * 5.0), collision_layer
			)
			var hit := space.intersect_ray(ray)
			if hit and hit.collider == self and hit.normal.y > 0.95:
				var deck := to_local(hit.position).y
				if deck < _lowest_deck() + 0.3:  # nie na skrzyni ani na armacie
					return hit.position + Vector3.UP * 0.1
	return Vector3.INF


func _lowest_deck() -> float:
	var low := INF
	for post in kind.crew:
		if post.job != &"row":
			low = minf(low, post.spot.y)
	return low


func _count_guests() -> void:
	guests.clear()
	if not is_lively:
		return
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing and rider.sailor.boat == null and carries(rider.global_position):
			if rider.mount == null or not rider.mount.is_flying():
				guests.append(rider)


## Kto stoi na pokładzie, ten obraca się razem ze statkiem.
func _turn_guests(angle: float) -> void:
	for rider in guests:
		var body: CharacterBody3D = rider.mount if rider.mount else rider
		if body.is_on_floor():
			body.rotate_y(angle)


func _is_boat_near() -> bool:
	if kind.is_hostile or not is_lively:
		return false
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing and (rider.sailor.boat or rider.sailor.is_swimming):
			if rider.global_position.distance_to(global_position) < WELCOME:
				return true
	return false


## Cały statek, razem z pokładem, unosi się i przechyla na falach.
func _ride_waves(delta: float) -> void:
	var lift := 0.0
	var tilt := Vector2.ZERO
	if is_lively:
		var here := Transform3D(Basis(Vector3.UP, _heading), global_position)
		var far := kind.length * 0.38
		var bow := _sea.height(here * Vector3(0, 0, -far))
		var stern := _sea.height(here * Vector3(0, 0, far))
		var port := _sea.height(here * Vector3(-kind.half_width, 0, 0))
		var starboard := _sea.height(here * Vector3(kind.half_width, 0, 0))
		lift = (bow + stern + port + starboard) / 4.0
		tilt.x = atan2(bow - stern, far * 2.0) * ROCK
		tilt.y = atan2(starboard - port, kind.half_width * 2.0) * ROCK + steer * 0.02
	global_position.y = lerpf(global_position.y, lift, 1.0 - exp(-2.0 * delta))
	_tilt = _tilt.lerp(tilt, 1.0 - exp(-2.0 * delta))
	global_basis = Basis.from_euler(Vector3(_tilt.x, _heading, _tilt.y))


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _rider_gap() -> float:
	var best := INF
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.playing:
			best = minf(best, rider.global_position.distance_to(global_position))
	return best
