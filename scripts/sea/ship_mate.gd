class_name ShipMate
extends Node3D
## Marynarz na swoim miejscu: steruje, wiosłuje albo tańczy, a gościa wita i odprowadza wzrokiem.
## Nie chodzi i nie ma kolizji, więc kosztuje mniej niż mieszkaniec wioski.

const NEAR := 6.0  # dalej rysuje się uproszczona postać
const DETAIL := 0.3
const GUEST := 7.0
const TURN := 4.0

var speech: String = ""

var _ship: Ship
var _post: CrewPost
var _view: RiderModel
var _speech_time: float = 0.0


static func create(ship: Ship, post: CrewPost) -> ShipMate:
	var mate := ShipMate.new()
	mate._ship = ship
	mate._post = post
	mate.position = post.spot
	mate.rotation.y = deg_to_rad(post.turn)
	return mate


func _ready() -> void:
	add_to_group("speaker")
	var person: Node3D = _post.model.instantiate()
	person.set_script(preload("res://scripts/rider_model.gd"))
	_view = person as RiderModel
	add_child(_view)
	_post.look.apply_to(_view)
	FarBody.add_to(_view, NEAR)
	_save_triangles()
	_view.sitting = _post.job == &"row"
	if _post.hat:
		var hat := Prop.view_of(_post.hat, _post.hat_color)
		_view.place(&"Head").add_child(hat)
		for part: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
			part.visibility_range_end = 70.0


## Postać ma tysiące trójkątów, a w cieniu liczy się je drugi raz. Cień rzuca więc prosta bryła,
## a sama postać szybciej przechodzi na mniej dokładną siatkę.
func _save_triangles() -> void:
	for part: MeshInstance3D in _view.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.lod_bias = DETAIL
	var body := CapsuleMesh.new()
	body.radius = 0.26
	body.height = 1.2 if _view.sitting else 1.72
	body.radial_segments = 8
	body.rings = 1
	var shade := MeshInstance3D.new()
	shade.mesh = body
	shade.position.y = body.height / 2 + (0.25 if _view.sitting else 0.0)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.visibility_range_end = 60.0
	add_child(shade)


func _process(delta: float) -> void:
	_speech_time -= delta
	if _speech_time <= 0.0:
		speech = ""
	if _post.job == &"row":
		_view.stroke = _ship.model.stroke() if _ship.speed > 0.5 else INF
		return
	var guest := _nearest_guest()
	var turn := deg_to_rad(_post.turn)
	if guest and _post.job != &"steer":
		var way := _ship.to_local(guest.global_position) - position
		turn = atan2(-way.x, -way.z)
	rotation.y = lerp_angle(rotation.y, turn, 1.0 - exp(-TURN * delta))
	_view.gesture = _gesture(guest)


func say(text: String) -> void:
	speech = text
	_speech_time = 1.8 + text.length() * 0.065


func speech_point() -> Vector3:
	return global_position + Vector3.UP * (1.7 if _view.sitting else 2.35) * _post.look.height


func _gesture(guest: Rider) -> StringName:
	match _post.job:
		&"steer":
			return &"steer"
		&"dance":
			return &"hula"
	if speech:
		return &"talk"
	return &"wave" if guest and not _ship.kind.is_hostile else &""


func _nearest_guest() -> Rider:
	var best: Rider = null
	var best_gap := GUEST
	for rider in _ship.guests:
		var gap := rider.global_position.distance_to(global_position)
		if gap < best_gap:
			best = rider
			best_gap = gap
	return best
