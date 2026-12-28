class_name Wildlife
extends Node3D
## Stado jednego gatunku na wyspie. Śpi, gdy żadnego gracza nie ma w pobliżu.

enum Habitat { SHORE, LAND, AIR }

const LIMBS := 4

@export var island: Island
@export var model: PackedScene
@export var habitat: Habitat = Habitat.LAND
@export_range(1, 60) var count: int = 6
@export_range(0, 20) var pace: float = 0.6
@export_range(0.2, 4) var size: float = 1.0
@export var main_colors: PackedColorArray = [Color.WHITE]
@export var second_color: Color = Color.GRAY
## Z tej odległości zwierzę ucieka przed ludźmi; 0 oznacza, że się nie boi.
@export_range(0, 30) var shy: float = 0.0

var animals: Array[Dictionary] = []

var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash(name)
	for i in count:
		var spot := _find_place()
		if spot == Vector3.INF:
			continue
		var view: Node3D = model.instantiate()
		add_child(view)
		view.global_position = spot
		view.scale = Vector3.ONE * size * _rng.randf_range(0.8, 1.2)
		_paint(view, main_colors[i % main_colors.size()])
		var limbs: Array[Node3D] = []
		for n in LIMBS:
			var limb: Node3D = view.find_child("Limb%d" % (n + 1), true, false)
			if limb:
				limbs.append(limb)
		(
			animals
			. append(
				{
					view = view,
					limbs = limbs,
					head = view.find_child("Head", true, false),
					home = spot,
					goal = spot,
					wait = _rng.randf_range(0.0, 6.0),
					phase = _rng.randf() * TAU,
					radius = _rng.randf_range(12.0, 45.0),
					height = _rng.randf_range(14.0, 34.0),
				}
			)
		)


func _physics_process(delta: float) -> void:
	_time += delta
	var riders := get_tree().get_nodes_in_group("rider")
	var is_near := func(rider: Node3D) -> bool:
		return rider.global_position.distance_to(island.global_position) < Island.SIZE * 0.8
	if not riders.any(is_near):
		return
	for animal in animals:
		var view: Node3D = animal.view
		var nearest: Node3D = null
		var gap := 170.0
		for rider: Node3D in riders:
			var away := rider.global_position.distance_to(view.global_position)
			if away < gap:
				gap = away
				nearest = rider
		view.visible = nearest != null
		if nearest == null:
			continue
		if habitat == Habitat.AIR:
			_fly(animal)
		else:
			_walk(animal, nearest, gap, delta)


func _fly(animal: Dictionary) -> void:
	var view: Node3D = animal.view
	var turn: float = _time * pace / animal.radius + animal.phase
	var bob := sin(_time * 0.7 + animal.phase) * 2.0
	view.global_position = (
		animal.home
		+ Vector3(cos(turn) * animal.radius, animal.height + bob, sin(turn) * animal.radius)
	)
	view.rotation = Vector3(0.0, -turn - PI, 0.35)
	var flap := (
		sin(_time * 11.0 + animal.phase) * 0.6 * (0.4 + 0.6 * absf(sin(_time * 0.5 + animal.phase)))
	)
	animal.limbs[0].rotation.z = flap
	animal.limbs[1].rotation.z = -flap


func _walk(animal: Dictionary, rider: Node3D, gap: float, delta: float) -> void:
	var view: Node3D = animal.view
	var speed := pace
	if gap < shy:
		var away := (view.global_position - rider.global_position) * Vector3(1, 0, 1)
		animal.goal = view.global_position + away.normalized() * 6.0
		animal.wait = 0.0
		speed = pace * 3.0
	animal.wait -= delta
	var way: Vector3 = (animal.goal - view.global_position) * Vector3(1, 0, 1)
	var moving: bool = animal.wait <= 0.0 and way.length() > 0.4
	if moving:
		var next := view.global_position + way.normalized() * speed * delta
		next.y = island.height_at(next)
		if _fits(next):
			view.global_position = next
			view.rotation.y = lerp_angle(view.rotation.y, atan2(-way.x, -way.z), 0.06)
		else:
			animal.goal = animal.home
			if view.global_position.distance_to(animal.home) < 1.0:
				moving = false
				animal.wait = 2.0
	elif animal.wait <= 0.0:
		animal.wait = _rng.randf_range(3.0, 9.0)
		animal.goal = _find_goal(view.global_position, animal.home)
	var stride := 0.5 if moving else 0.0
	for n in animal.limbs.size():
		var side := 1.0 if n in [0, 3] else -1.0
		var swing: float = sin(_time * (3.0 + speed * 2.5) + animal.phase) * side * stride
		animal.limbs[n].rotation.x = lerpf(animal.limbs[n].rotation.x, swing, 0.2)
	animal.head.rotation.y = sin(_time * 0.6 + animal.phase) * 0.4
	animal.head.rotation.x = sin(_time * 0.9 + animal.phase * 2.0) * 0.12


## Szuka celu blisko domu, w stronę którego da się zrobić pierwszy krok.
func _find_goal(from: Vector3, home: Vector3) -> Vector3:
	for attempt in 12:
		var turn := _rng.randf() * TAU
		var goal := home + Vector3(cos(turn), 0, sin(turn)) * _rng.randf_range(3.0, 11.0)
		var way := (goal - from) * Vector3(1, 0, 1)
		if _fits(from + way.normalized()) and _fits(from + way * 0.5):
			return goal
	return home


func _fits(point: Vector3) -> bool:
	var ground := island.height_at(point)
	if habitat == Habitat.SHORE:
		return ground > 0.15 and ground < island.climate.beach_height + 0.6
	return ground > 1.5 and ground < 45.0


func _find_place() -> Vector3:
	for attempt in 400:
		var x := _rng.randf_range(-0.42, 0.42) * Island.SIZE
		var z := _rng.randf_range(-0.42, 0.42) * Island.SIZE
		var spot := island.global_position + Vector3(x, 0, z)
		var village := Vector2(x - island.shape.meadow.x, z - island.shape.meadow.y).length()
		if habitat == Habitat.LAND and village < island.shape.meadow.w:
			continue
		spot.y = island.height_at(spot)
		if _fits(spot):
			return spot
	return Vector3.INF


func _paint(view: Node3D, main: Color) -> void:
	var colors := {"main": main, "second": second_color, "dark": Color("16161c")}
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 170.0
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var material := StandardMaterial3D.new()
			material.albedo_color = colors[part.mesh.surface_get_material(i).resource_name]
			material.roughness = 0.7
			part.set_surface_override_material(i, material)
