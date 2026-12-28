class_name Wildlife
extends Node3D
## Stado jednego gatunku na wyspie. Śpi, gdy żadnego gracza nie ma w pobliżu.

enum Habitat { SHORE, LAND, AIR }

const LIMBS := 4
const COAT_LIGHT := 1.3  # wyrównuje przyciemnienie z tekstury
## Ile razy zagęścić wzór na ciele zwierzęcia.
const COAT_SCALE: Dictionary[String, Vector3] = {
	"fur": Vector3(1, 1.4, 1),
	"feathers": Vector3(1, 2.5, 1),
	"hide": Vector3(1, 1.5, 1),
	"shell": Vector3(0.5, 1.5, 1),
}

@export var island: Island
@export var model: PackedScene
@export var habitat: Habitat = Habitat.LAND
@export_range(1, 60) var count: int = 6
@export_range(0, 20) var pace: float = 0.6
@export_range(0.2, 4) var size: float = 1.0
@export var main_colors: PackedColorArray = [Color.WHITE]
@export var second_color: Color = Color.GRAY
@export_enum("fur", "feathers", "hide", "shell") var coat: String = "fur"
@export_enum("fur", "feathers", "hide", "shell") var second_coat: String = "fur"
## Z tej odległości zwierzę ucieka przed ludźmi; 0 oznacza, że się nie boi.
@export_range(0, 30) var shy: float = 0.0
## Z tej odległości ucieka przed smokiem; 0 oznacza, że się nie boi.
@export_range(0, 60) var dragon_fear: float = 0.0
## Ile sztuk mieszka razem w jednym miejscu.
@export_range(1, 20) var group_size: int = 1
## Z ilu metrów widać zwierzę.
@export_range(50, 900) var sight: float = 170.0
## Ptak szybuje na rozłożonych skrzydłach i rzadko nimi macha.
@export var glides: bool = false
@export var flight_height: Vector2 = Vector2(14, 34)
@export var flight_radius: Vector2 = Vector2(12, 45)
## Głos gatunku, czyli nazwa pliku z assets/sounds/; puste oznacza ciszę.
@export var voice: StringName
## Najkrótsza i najdłuższa przerwa między odgłosami całego stada.
@export var voice_pause: Vector2 = Vector2(5, 14)
## Z ilu metrów słychać głos.
@export_range(10, 400) var voice_reach: float = 80.0

var animals: Array[Dictionary] = []

var _time: float = 0.0
var _next_voice: float = 3.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash(name)
	var den := Vector3.INF
	for i in count:
		if i % group_size == 0:
			den = _find_place()
		var spot := _spot_near(den) if i % group_size > 0 else den
		if spot == Vector3.INF:
			continue
		var view: Node3D = model.instantiate()
		add_child(view)
		view.global_position = spot
		view.scale = Vector3.ONE * size * _rng.randf_range(0.8, 1.2)
		var rig := ModelRig.new(view)
		_vary(view, rig)
		_paint(view, main_colors[i % main_colors.size()] * _rng.randf_range(1.0, 1.3))
		var limbs: Array[StringName] = []
		for n in LIMBS:
			if rig.has("Limb%d" % (n + 1)):
				limbs.append("Limb%d" % (n + 1))
		(
			animals
			. append(
				{
					index = i,
					view = view,
					rig = rig,
					limbs = limbs,
					stride = 0.0,
					tilt = 0.0,
					home = spot,
					goal = spot,
					wait = _rng.randf_range(0.0, 6.0),
					phase = _rng.randf() * TAU,
					radius = _rng.randf_range(flight_radius.x, flight_radius.y),
					height = _rng.randf_range(flight_height.x, flight_height.y),
				}
			)
		)
		if habitat == Habitat.AIR:
			_lift_over_hills(animals[-1])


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
		var gap := sight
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
	_next_voice -= delta
	if voice != &"" and _next_voice <= 0.0:
		_next_voice = randf_range(voice_pause.x, voice_pause.y)
		_call_out(riders)


## Odzywa się jedno ze zwierząt, które ktoś może usłyszeć.
func _call_out(riders: Array[Node]) -> void:
	var is_heard := func(animal: Dictionary) -> bool:
		var spot: Vector3 = animal.view.global_position
		return riders.any(
			func(rider: Node3D) -> bool:
				return rider.global_position.distance_to(spot) < voice_reach
		)
	var singers := animals.filter(is_heard)
	if not singers.is_empty():
		Sounds.play_on(singers.pick_random().view, voice, voice_reach)


func _fly(animal: Dictionary) -> void:
	var view: Node3D = animal.view
	var turn: float = _time * pace / animal.radius + animal.phase
	var bob := sin(_time * 0.7 + animal.phase) * 2.0
	view.global_position = (
		animal.home
		+ Vector3(cos(turn) * animal.radius, animal.height + bob, sin(turn) * animal.radius)
	)
	view.rotation = Vector3(0.0, -turn - PI, -0.35)  # przechyla się do środka zakrętu
	if glides:
		var effort := maxf(sin(_time * 0.45 + animal.phase) - 0.75, 0.0) * 4.0
		var bend := sin(_time * 5.0 - 0.9) * 0.45 * effort - 0.06
		_flap(animal, 0.1 + sin(_time * 5.0) * 0.5 * effort, bend)
		return
	var strength := 0.4 + 0.6 * absf(sin(_time * 0.5 + animal.phase))
	var beat: float = _time * 11.0 + animal.phase
	_flap(animal, sin(beat) * 0.6 * strength, sin(beat - 1.0) * 0.55 * strength)


## angle: podniesienie całego skrzydła, bend: zgięcie w połowie.
func _flap(animal: Dictionary, angle: float, bend: float) -> void:
	var rig: ModelRig = animal.rig
	rig.turn(&"Limb1", Quaternion(Vector3.BACK, angle))
	rig.turn(&"Limb2", Quaternion(Vector3.BACK, -angle))
	rig.turn(&"Tip1", Quaternion(Vector3.BACK, bend))
	rig.turn(&"Tip2", Quaternion(Vector3.BACK, -bend))


## Podnosi tor lotu tak, żeby ptak nie wleciał w górę.
func _lift_over_hills(animal: Dictionary) -> void:
	var top := _highest_on_circle(animal.home, animal.radius)
	animal.height = maxf(animal.height, top + 8.0 - animal.home.y)


func _highest_on_circle(middle: Vector3, radius: float) -> float:
	var top := 0.0
	for i in 48:
		var turn := TAU * i / 48.0
		top = maxf(top, island.height_at(middle + Vector3(cos(turn), 0, sin(turn)) * radius))
	return top


func _walk(animal: Dictionary, rider: Node3D, gap: float, delta: float) -> void:
	var view: Node3D = animal.view
	var speed := _choose(animal, rider, gap, delta)
	animal.wait -= delta
	var way: Vector3 = (animal.goal - view.global_position) * Vector3(1, 0, 1)
	var moving: bool = animal.wait <= 0.0 and way.length() > 0.4
	if moving:
		var next := view.global_position + way.normalized() * speed * delta
		next.y = island.height_at(next)
		if _fits(next):
			view.global_position = next
			_turn_to(animal, animal.goal)
		else:
			animal.goal = animal.home
			if view.global_position.distance_to(animal.home) < 1.0:
				moving = false
				animal.wait = 2.0
	elif animal.wait <= 0.0:
		animal.wait = _rng.randf_range(3.0, 9.0)
		animal.goal = _find_goal(view.global_position, animal.home)
	_move_body(animal, speed, moving)
	if habitat == Habitat.LAND:
		_lean_on_slope(view)


func _move_body(animal: Dictionary, speed: float, moving: bool) -> void:
	var rig: ModelRig = animal.rig
	animal.stride = lerpf(animal.stride, 0.5 if moving else 0.0, 0.1)
	var step: float = _time * (3.0 + speed * 2.5) + animal.phase
	for n in animal.limbs.size():
		var side := 1.0 if n in [0, 3] else -1.0
		rig.turn(animal.limbs[n], Quaternion(Vector3.RIGHT, sin(step) * side * animal.stride))
		var tip := "Tip%d" % (n + 1)
		if rig.has(tip):  # łapa zgina się, gdy idzie do przodu
			var bend: float = maxf(cos(step) * side, 0.0) * 1.3 * animal.stride
			rig.turn(tip, Quaternion(Vector3.RIGHT, -bend))
	animal.tilt = lerpf(animal.tilt, _head_tilt(animal), 0.1)
	var look := sin(_time * 0.6 + animal.phase) * 0.4
	rig.turn(&"Head", Quaternion.from_euler(Vector3(animal.tilt, look, 0.0)))
	if rig.has(&"Tail"):
		var wag: float = sin(_time * 1.8 + animal.phase) * (0.22 + 0.2 * animal.stride)
		rig.turn(&"Tail", Quaternion(Vector3.UP, wag))


## Decyduje, co zrobić: ustawia cel i zwraca prędkość. Płochliwe zwierzęta uciekają.
func _choose(animal: Dictionary, rider: Node3D, gap: float, _delta: float) -> float:
	var danger: Node3D = rider if gap < shy else _scary_dragon(animal)
	if danger == null:
		return pace
	animal.goal = _escape(animal.view.global_position, danger.global_position)
	animal.wait = 0.0
	return pace * 3.0


## Ucieka od zagrożenia, a gdy drogę zagradza woda lub góra, skręca.
func _escape(from: Vector3, danger: Vector3) -> Vector3:
	var away := ((from - danger) * Vector3(1, 0, 1)).normalized()
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var way := away.rotated(Vector3.UP, turn)
		if _fits(from + way * 2.0):
			return from + way * 6.0
	return from


func _scary_dragon(animal: Dictionary) -> Node3D:
	if dragon_fear > 0.0:
		for dragon: Node3D in get_tree().get_nodes_in_group("dragon"):
			if dragon.global_position.distance_to(animal.view.global_position) < dragon_fear:
				return dragon
	return null


func _turn_to(animal: Dictionary, point: Vector3) -> void:
	var view: Node3D = animal.view
	var way := point - view.global_position
	view.rotation.y = lerp_angle(view.rotation.y, atan2(-way.x, -way.z), 0.08)


func _head_tilt(animal: Dictionary) -> float:
	return sin(_time * 0.9 + animal.phase * 2.0) * 0.12


## Na zboczu zwierzę pochyla się razem z terenem.
func _lean_on_slope(view: Node3D) -> void:
	var ahead := Vector3(-sin(view.rotation.y), 0, -cos(view.rotation.y)) * 0.6 * size
	var rise := (
		island.height_at(view.global_position + ahead)
		- island.height_at(view.global_position - ahead)
	)
	view.rotation.x = lerpf(view.rotation.x, clampf(atan2(rise, 1.2 * size), -0.5, 0.5), 0.15)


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


func _spot_near(den: Vector3) -> Vector3:
	if den == Vector3.INF:
		return den
	for attempt in 20:
		var spot := den + Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6))
		spot.y = island.height_at(spot)
		if _fits(spot):
			return spot
	return den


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


## Każde zwierzę jest trochę inne: chudsze lub grubsze, z większą albo mniejszą głową.
func _vary(view: Node3D, rig: ModelRig) -> void:
	view.scale *= Vector3(_rng.randf_range(0.9, 1.12), 1.0, _rng.randf_range(0.94, 1.08))
	rig.resize(&"Head", _rng.randf_range(0.92, 1.1))


func _paint(view: Node3D, main: Color) -> void:
	var colors := {
		"main": main, "second": second_color, "dark": Color("16161c"), "beak": Color("e8a233")
	}
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = sight
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var material := StandardMaterial3D.new()
			var slot := part.mesh.surface_get_material(i).resource_name
			material.albedo_color = colors[slot]
			if slot in ["main", "second"]:
				var kind := coat if slot == "main" else second_coat
				material.albedo_texture = load("res://assets/textures/%s_albedo.webp" % kind)
				material.uv1_scale = COAT_SCALE[kind]
				material.albedo_color *= Color(COAT_LIGHT, COAT_LIGHT, COAT_LIGHT)
			material.vertex_color_use_as_albedo = true
			material.roughness = 0.85
			part.set_surface_override_material(i, material)
