class_name ChaseCamera
extends Camera3D
## Kamera podążająca za graczem: blisko jeźdźca, a dalej, gdy leci na smoku.

const WALL_GAP := 0.35
## Tyle metrów nad ziemią ma biec wzrok kamery: tuż przy postaci i przy samej kamerze.
const SIGHT_NEAR := 0.15
const SIGHT_FAR := 1.7
const KNEES := 0.5
const SIGHT_STEPS := 10

@export var rider: Rider
@export_group("W locie")
@export_range(3, 40) var dragon_distance: float = 11.5
@export_range(0, 20) var dragon_height: float = 4.2
@export_group("W latającej łódce")
## Nisko i daleko, żeby balon nie zasłaniał drogi.
@export_range(3, 40) var airship_distance: float = 13.0
@export_range(-5, 20) var airship_height: float = 2.4
@export_group("Pieszo")
@export_range(1, 20) var rider_distance: float = 5.0
@export_range(0, 10) var rider_height: float = 2.5
@export_group("Ruch")
## Większa wartość oznacza, że kamera szybciej nadąża.
@export_range(0.5, 20) var follow_speed: float = 5.0
@export_range(40, 100) var base_fov: float = 65.0
@export_range(0, 40) var speed_fov: float = 16.0

## Smok, wokół którego kamera krąży w kreatorze, albo null.
var showcase: Dragon

var _is_aboard: bool = false
var _city: SkyCity  # miasto, na którym stoi gracz, albo null
var _sky: SkyIsle  # podniebna wyspa, na której stoi gracz, albo null
var _orbit: float = 0.0
var _zoom: float = 0.0  # 0 widok jeźdźca, 1 widok smoka


func _ready() -> void:
	if rider:
		snap()


func _physics_process(delta: float) -> void:
	if rider == null:
		return
	if showcase:
		_circle(delta)
		return
	v_offset = 0.0
	_find_floor()
	_is_aboard = Ship.under(get_tree(), subject().global_position) != null
	_zoom = move_toward(_zoom, _wanted_zoom(), delta * 1.8)
	var follow := 1.0 - exp(-lerpf(follow_speed * 1.6, follow_speed, _zoom) * delta)
	global_position = global_position.lerp(_wanted_position(), follow)
	if rider.fighter.is_underground():
		_stay_inside()
	else:
		var floor_here := _ground(global_position) + WALL_GAP
		global_position.y = maxf(global_position.y, maxf(floor_here, 0.8))
	look_at(_look_point())
	var rush := 0.0
	if rider.mount:
		rush = clampf(rider.mount.velocity.length() / rider.mount.flight.max_speed, 0.0, 1.4)
	fov = lerpf(fov, base_fov + speed_fov * rush, 1.0 - exp(-3.0 * delta))


## Kołysze się przed smokiem. Smok jest na dole ekranu, bo na górze stoi okno.
func _circle(delta: float) -> void:
	_orbit += delta
	var height: float = showcase.look.body().size.y
	var side := sin(_orbit * 0.45) * 1.1 + 0.5
	var way := -showcase.global_basis.z.rotated(Vector3.UP, side)
	var middle := showcase.global_position + Vector3.UP * 1.7 * height
	var wanted := middle + way * 11.5 + Vector3.UP * 2.2
	global_position = global_position.lerp(wanted, 1.0 - exp(-5.0 * delta))
	look_at(middle)
	v_offset = 2.6
	fov = lerpf(fov, base_fov, 1.0 - exp(-3.0 * delta))


## Od razu staje za graczem, zamiast do niego dolatywać.
func snap() -> void:
	_find_floor()
	_zoom = _wanted_zoom()
	global_position = _wanted_position()
	if rider.fighter.is_underground():
		_stay_inside()
	look_at(_look_point())
	reset_physics_interpolation()


## W lochu kamera zatrzymuje się przed murem, zamiast wejść za niego.
func _stay_inside() -> void:
	var head := rider.global_position + Vector3.UP * 1.6
	var ray := PhysicsRayQueryParameters3D.create(head, global_position, DungeonShell.LAYER)
	var wall := get_world_3d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		var way := global_position - head
		var gap := head.distance_to(wall.position)
		global_position = head + way.normalized() * maxf(gap - WALL_GAP, 0.3)


## Smok widoczny jest z daleka, łódka z połowy drogi, a pieszy z bliska.
func _wanted_zoom() -> float:
	if rider.sailor.is_flying():  # na lądzie bliżej, bo za plecami rosną drzewa
		return 0.55 if (rider.sailor.boat as SkyBoat).is_landed else 1.0
	if rider.sailor.boat:
		return 0.75 if rider.sailor.boat.has_sail else 0.35
	return 1.0 if rider.mount else 0.0


func subject() -> CharacterBody3D:
	if rider.sailor.boat:
		return rider.sailor.boat
	return rider.mount if rider.mount else rider


func _wanted_position() -> Vector3:
	var distance := lerpf(rider_distance, dragon_distance, _zoom)
	var height := lerpf(rider_height, dragon_height, _zoom)
	if rider.sailor.is_flying():
		distance = lerpf(rider_distance, airship_distance, _zoom)
		height = lerpf(rider_height, airship_height, _zoom)
	var body := subject()
	var spot := body.global_position + body.global_basis.z * distance + Vector3.UP * height
	if rider.fighter.is_underground() or (rider.mount and rider.mount.is_flying()):
		return spot
	spot.y = maxf(spot.y, _clear_height(body.global_position + Vector3.UP * KNEES, spot))
	return spot


## Jak wysoko musi być kamera, żeby stok ani schody za plecami nie zasłoniły postaci.
func _clear_height(knees: Vector3, spot: Vector3) -> float:
	var height := -INF
	# W biegu kamera zostaje w tyle, więc sprawdza też kawałek dalej.
	for i in range(1, SIGHT_STEPS + 3):
		var part := float(i) / SIGHT_STEPS
		var ground := _ground(knees.lerp(spot, part)) + lerpf(SIGHT_NEAR, SIGHT_FAR, part)
		height = maxf(height, knees.y + (ground - knees.y) / part)
	return height


## Wysokość podłogi pod punktem: deski miasta, gdy gracz na nim stoi, albo ziemia wyspy.
func _ground(point: Vector3) -> float:
	if _city:
		return _city.ground_at(point)
	if _sky:
		return _sky.ground_at(point)
	if _is_aboard:
		var ray := PhysicsRayQueryParameters3D.create(
			Vector3(point.x, subject().global_position.y + 3.2, point.z), point + Vector3.DOWN * 4.0
		)
		ray.exclude = [subject().get_rid(), rider.get_rid()]
		var deck := get_world_3d().direct_space_state.intersect_ray(ray)
		return deck.position.y if deck else -INF
	for isle: Island in get_tree().get_nodes_in_group("island"):
		if isle.contains(point):
			return isle.height_at(point)
	return -INF


## Raz na krok sprawdza, czy gracz stoi na mieście albo na podniebnej wyspie.
func _find_floor() -> void:
	var here := subject().global_position
	_city = SkyCity.of(get_tree())
	if _city and not _city.carries(here):
		_city = null
	_sky = null if _city else SkyIsle.under(get_tree(), here)


func _look_point() -> Vector3:
	var ahead := lerpf(2.0, 5.0, _zoom)
	var up := lerpf(1.3, 1.8, _zoom)
	return subject().global_position - subject().global_basis.z * ahead + Vector3.UP * up
