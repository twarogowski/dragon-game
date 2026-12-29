class_name BoatModel
extends Node3D
## Wygląd łódki: kołysanie na falach, wiosła, żagiel, chorągiewka i piana za rufą.

const STROKE := 2.6  # szybkość machania wiosłami
const LID: Shader = preload("res://shaders/boat_lid.gdshader")

var boat: Boat

var _time: float = 0.0
var _oars: Array[Node3D] = []
var _sail: Node3D
var _jib: Node3D
var _flag: Node3D
var _wake: Wake
var _hoist: float = 0.0  # 0 zwinięty żagiel, 1 rozwinięty
var _swing: float = 0.0
var _jolt: float = 0.0  # kołysanie po trafieniu, w sekundach


static func create(owner_boat: Boat) -> BoatModel:
	var model := BoatModel.new()
	model.boat = owner_boat
	var view: Node3D = Boat.MODELS[owner_boat.has_sail].instantiate()
	model.add_child(view)
	Prop.paint_model(view, owner_boat.cloth)
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 600.0
		match String(part.name):
			"OarL", "OarR":
				model._oars.append(part)
			"Sail":
				model._sail = part
			"Jib":
				model._jib = part
			"Flag":
				model._flag = part
			"Lid":
				hide_water(part)
	model._wake = Wake.create(
		1.1 if owner_boat.has_sail else 0.7, 3.3 if owner_boat.has_sail else 2.0
	)
	model.add_child(model._wake)
	return model


## Faza ruchu wioseł, żeby ręce wioślarza ruszały się razem z nimi.
func stroke() -> float:
	return _time * STROKE


func jolt() -> void:
	_jolt = 2.5


func _process(delta: float) -> void:
	var sea := Sea.of(get_tree())
	if sea == null or not boat.is_awake:
		_wake.emitting = false
		return
	_ride_waves(sea, delta)
	var pull := clampf(absf(boat.speed) / 5.0, 0.0, 1.0)
	_time += delta * (0.35 + 0.65 * pull) * signf(boat.speed) if absf(boat.speed) > 0.3 else 0.0
	for i in _oars.size():
		var side := -1.0 if i == 0 else 1.0
		var phase := stroke()
		# Pióro idzie do tyłu w wodzie, a do przodu nad wodą.
		_oars[i].rotation = Vector3(
			0, side * cos(phase) * 0.55 * pull, side * (-0.2 + sin(phase) * 0.2 * pull)
		)
	if _sail:
		_trim(sea, delta)
	_wake.emitting = absf(boat.speed) > 1.5
	_wake.amount_ratio = clampf(absf(boat.speed) / 10.0, 0.2, 1.0)


## Przechyla kadłub tak, jak układa się pod nim woda.
func _ride_waves(sea: Sea, delta: float) -> void:
	var half := Vector2(1.0, 2.9) if boat.has_sail else Vector2(0.7, 1.9)
	var here := boat.global_transform
	var bow := sea.height(here * Vector3(0, 0, -half.y))
	var stern := sea.height(here * Vector3(0, 0, half.y))
	var port := sea.height(here * Vector3(-half.x, 0, 0))
	var starboard := sea.height(here * Vector3(half.x, 0, 0))
	var pitch := atan2(bow - stern, half.y * 2.0) + clampf(boat.speed * 0.006, 0.0, 0.07)
	var roll := atan2(starboard - port, half.x * 2.0) * 0.7
	roll -= boat.steer * clampf(boat.speed / 10.0, 0.0, 1.0) * 0.12
	if _sail:  # boczny wiatr kładzie żaglówkę na burtę
		roll -= sea.wind().dot(here.basis.x) * 0.13 * _hoist
	_jolt = maxf(_jolt - delta, 0.0)
	roll += sin(_jolt * 9.0) * _jolt * 0.16
	pitch += sin(_jolt * 7.0) * _jolt * 0.07
	var ease_out := 1.0 - exp(-5.0 * delta)
	rotation.x = lerp_angle(rotation.x, pitch, ease_out)
	rotation.z = lerp_angle(rotation.z, roll, ease_out)


## Żagiel sam ustawia się do wiatru, a zwija się, gdy nikt nie chce płynąć.
func _trim(sea: Sea, delta: float) -> void:
	_hoist = move_toward(_hoist, 1.0 if boat.effort > 0.1 else 0.28, delta * 0.7)
	var local := boat.global_basis.inverse() * sea.wind()
	var tail := -local.z  # 1 to wiatr w plecy
	var side := signf(local.x) if absf(local.x) > 0.05 else signf(_swing + 0.001)
	var wanted := side * lerpf(0.2, 1.25, clampf((tail + 1.0) / 2.0, 0.0, 1.0))
	_swing = lerp_angle(_swing, wanted, 1.0 - exp(-1.6 * delta))
	_sail.rotation.y = _swing + sin(_time * 0.0 + sea.clock * 1.3) * 0.02
	# Brzuch żagla wydyma się zawsze na zawietrzną.
	_sail.scale = Vector3(signf(_swing) * lerpf(0.4, 1.0, _hoist), lerpf(0.35, 1.0, _hoist), 1.0)
	_jib.rotation.y = _swing * 0.25
	_jib.scale = Vector3(signf(_swing), 1.0, 1.0)
	_jib.visible = _hoist > 0.6
	fly_flag(_flag, sea)


## Chorągiewka powiewa z wiatrem: jej koniec, czyli +Z, wskazuje, dokąd wieje.
static func fly_flag(flag: Node3D, sea: Sea) -> void:
	flag.global_rotation = Vector3(0, sea.wind_angle + PI + sin(sea.clock * 7.0) * 0.16, 0)


## Niewidzialna pokrywa kadłuba: fale nie rysują się w jego wnętrzu.
static func hide_water(part: MeshInstance3D) -> void:
	var lid := ShaderMaterial.new()
	lid.shader = LID
	lid.render_priority = -20
	part.material_override = lid
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
