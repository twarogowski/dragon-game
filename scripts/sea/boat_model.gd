class_name BoatModel
extends Node3D
## Wygląd łódki: kołysanie na falach, wiosła, żagiel, chorągiewka i piana za rufą.

const STROKE := 2.6  # szybkość machania wiosłami
const WAKE: Shader = preload("res://shaders/wake.gdshader")
const LID: Shader = preload("res://shaders/boat_lid.gdshader")

var boat: Boat

var _time: float = 0.0
var _oars: Array[Node3D] = []
var _sail: Node3D
var _jib: Node3D
var _flag: Node3D
var _wake: GPUParticles3D
var _hoist: float = 0.0  # 0 zwinięty żagiel, 1 rozwinięty
var _swing: float = 0.0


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
				var lid := ShaderMaterial.new()
				lid.shader = LID
				lid.render_priority = -20
				part.material_override = lid
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model._wake = model._create_wake()
	model.add_child(model._wake)
	return model


## Faza ruchu wioseł, żeby ręce wioślarza ruszały się razem z nimi.
func stroke() -> float:
	return _time * STROKE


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
	_flag.global_rotation = Vector3(0, sea.wind_angle + PI + sin(sea.clock * 7.0) * 0.16, 0)
	_flag.rotate_y(PI)


func _create_wake() -> GPUParticles3D:
	var foam := GPUParticles3D.new()
	foam.amount = 260
	foam.lifetime = 4.0
	foam.local_coords = false
	foam.emitting = false
	foam.position = Vector3(0, 0.12, 3.3 if boat.has_sail else 2.0)
	foam.visibility_aabb = AABB(Vector3(-30, -3, -30), Vector3(60, 6, 60))
	foam.visibility_range_end = 220.0
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(1.1 if boat.has_sail else 0.7, 0.02, 0.8)
	move.gravity = Vector3.ZERO
	move.spread = 180.0
	move.flatness = 1.0
	move.initial_velocity_min = 0.2
	move.initial_velocity_max = 0.9
	move.angle_min = 0.0
	move.angle_max = 360.0
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 3.0))
	var size := CurveTexture.new()
	size.curve = grow
	move.scale_curve = size
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	move.color_ramp = ramp
	foam.process_material = move
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE * 1.5
	var paint := ShaderMaterial.new()
	paint.shader = WAKE
	paint.set_shader_parameter(&"foam", Island.FOAM)
	paint.render_priority = 3
	patch.material = paint
	foam.draw_pass_1 = patch
	return foam
