class_name SkyShot
extends Node3D
## Kula z działka latającej łódki. Leci łukiem i liczy się tylko piratom albo drugiemu graczowi.

signal landed(point: Vector3)

const GRAVITY := 14.0
const LIFE := 7.0
const RADIUS := 3.0  # z tak bliska trafia łódkę albo smoka
const MASK := 1 | Island.TREE_LAYER

var velocity: Vector3

var _shooter: Rider
var _boat: SkyBoat
var _time: float = 0.0


static func fire(boat: SkyBoat, shooter: Rider, from: Vector3, speed: Vector3) -> SkyShot:
	var shot := SkyShot.new()
	shot._boat = boat
	shot._shooter = shooter
	shot.velocity = speed
	shot.position = from
	boat.get_parent().add_child(shot)
	return shot


func _ready() -> void:
	var ball := MeshInstance3D.new()
	var iron := SphereMesh.new()
	iron.radius = 0.24
	iron.height = 0.48
	iron.radial_segments = 10
	iron.rings = 5
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("1c1d22")
	iron.material = paint
	ball.mesh = iron
	add_child(ball)


func _physics_process(delta: float) -> void:
	_time += delta
	var before := global_position
	var after := before + velocity * delta + Vector3.DOWN * GRAVITY * delta * delta / 2.0
	velocity.y -= GRAVITY * delta
	var hit := hit_between(self, before, after, _boat)
	var craft := _craft_near(after)
	if craft:
		_strike(craft)
		_finish(after, Color("ffb35c"))
	elif not hit.is_empty():
		var ship := hit.get("collider") as Ship
		if ship and ship.raid:
			ship.raid.burn(_shooter)
		_finish(hit.position, Color("e6f6ff") if hit.is_water else Color("ffb35c"), hit.is_water)
	elif _time > LIFE:
		queue_free()
	else:
		global_position = after


## Pierwsza przeszkoda na odcinku: ziemia, statek, drzewo albo woda. Pusty słownik, gdy droga wolna.
static func hit_between(near: Node3D, from: Vector3, to: Vector3, boat: SkyBoat) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, MASK, [boat.get_rid()])
	var hit := near.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		return {"position": hit.position, "collider": hit.collider, "is_water": false}
	var sea := Sea.of(near.get_tree())
	if sea and to.y < sea.height(to):
		return {"position": Vector3(to.x, sea.height(to), to.z), "is_water": true}
	return {}


## Łódka albo lecący smok drugiego gracza tuż obok kuli, albo null.
func _craft_near(point: Vector3) -> CharacterBody3D:
	if not PowerEffects.allowed:
		return null
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		var craft := craft_of(rider)
		if craft == null or craft == _boat or rider == _shooter:
			continue
		if (craft.global_position + Vector3.UP).distance_to(point) < RADIUS:
			return craft
	return null


## Czym gracz leci albo płynie; null, gdy idzie pieszo albo jego smok stoi.
static func craft_of(rider: Rider) -> CharacterBody3D:
	if not rider.playing or rider.fighter.is_underground():
		return null
	if rider.sailor.boat:
		return rider.sailor.boat
	return rider.mount if rider.mount and rider.mount.is_flying() else null


## Trafiony tylko zwalnia i się kołysze. Nic nie traci.
func _strike(craft: CharacterBody3D) -> void:
	if craft is Boat:
		(craft as Boat).jolt()
		return
	var dragon := craft as Dragon
	dragon.speed *= 0.4
	dragon.model.rotation.z += 0.7
	dragon.model.nod()


func _finish(point: Vector3, color: Color, is_water := false) -> void:
	landed.emit(point)
	DustBurst.at(self, point, 1.8, color)
	var echo := Node3D.new()  # kula zaraz zniknie, a dźwięk ma wybrzmieć
	get_parent().add_child(echo)
	echo.global_position = point
	var sound := &"splash" if is_water else &"land"
	Sounds.play_on(echo, sound, 110.0).finished.connect(echo.queue_free)
	queue_free()
