class_name SkyBoatModel
extends BoatModel
## Wygląd latającej łódki: śmigło, ster, płomień palnika, chorągiewka i kołysanie pod balonem.

const MODEL := "res://assets/models/skyboat.glb"

var _propeller: Node3D
var _rudder: Node3D
var _flame: Node3D
var _cannon: Node3D
var _spin: float = 0.0
var _heat: float = 0.0
var _kick: float = 0.0  # cofnięcie działka po strzale


static func create_flying(owner_boat: SkyBoat) -> SkyBoatModel:
	var model := SkyBoatModel.new()
	model.boat = owner_boat
	var view: Node3D = load(MODEL).instantiate()
	model.add_child(view)
	Prop.paint_model(view, owner_boat.cloth)
	for part: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 700.0 if part.name == "Balloon" else 320.0
		match String(part.name):
			"Propeller":
				model._propeller = part
			"Rudder":
				model._rudder = part
			"Flame":
				model._flame = part
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Cannon":
				model._cannon = part
			"Flag":
				model._flag = part
			"Lid":
				hide_water(part)
	return model


## Koniec lufy w świecie.
func muzzle() -> Vector3:
	return _cannon.to_global(Vector3(0, 0, -0.85))


## Obraca lufę tam, dokąd poleci kula.
func point_cannon(way: Vector3) -> void:
	var local := boat.global_basis.inverse() * way
	_cannon.rotation.y = clampf(atan2(-local.x, -local.z), -0.6, 0.6)
	var flat := Vector2(local.x, local.z).length()
	_cannon.rotation.x = clampf(atan2(local.y, flat), -0.5, 0.5)


func recoil() -> void:
	_kick = 1.0


func _process(delta: float) -> void:
	var sea := Sea.of(get_tree())
	if sea == null or not boat.is_awake:
		return
	var ship := boat as SkyBoat
	_time += delta
	var is_manned := not ship.crew.is_empty()
	var pace := 5.0 + absf(ship.speed) * 1.6 if is_manned else 0.0
	_spin = lerpf(_spin, pace * (-1.0 if ship.speed < -0.3 else 1.0), 1.0 - exp(-2.5 * delta))
	_propeller.rotate_z(_spin * delta)
	_rudder.rotation.y = lerp_angle(_rudder.rotation.y, ship.steer * 0.6, 1.0 - exp(-6.0 * delta))
	var wanted := 0.0
	if is_manned:
		wanted = 1.5 if ship.lift > 0.1 else (0.25 if ship.lift < -0.1 else 0.55)
	_heat = lerpf(_heat, wanted, 1.0 - exp(-6.0 * delta))
	_flame.visible = _heat > 0.05
	var flicker := 1.0 + sin(_time * 31.0) * 0.12 + sin(_time * 47.0) * 0.08
	_flame.scale = Vector3(minf(_heat, 1.0), maxf(_heat * flicker, 0.01), minf(_heat, 1.0))
	_kick = move_toward(_kick, 0.0, delta * 2.5)
	_cannon.position.z = -1.65 + _kick * 0.3
	fly_flag(_flag, sea)
	_sway(delta)


## Kadłub buja się jak wahadło: w zakręcie w bok, a przy ruszaniu w tył.
func _sway(delta: float) -> void:
	var ship := boat as SkyBoat
	var rate := clampf(ship.speed / SkyBoat.TOP, -1.0, 1.0)
	var calm := 0.15 if ship.is_moored or ship.is_landed else 1.0
	var pitch := -rate * 0.07 + ship.lift * 0.05 + sin(_time * 0.9) * 0.012 * calm
	var roll := -ship.steer * rate * 0.2 + sin(_time * 0.7 + 1.0) * 0.018 * calm
	_jolt = maxf(_jolt - delta, 0.0)
	roll += sin(_jolt * 9.0) * _jolt * 0.12
	pitch += sin(_jolt * 7.0) * _jolt * 0.05
	var ease_out := 1.0 - exp(-3.0 * delta)
	rotation.x = lerp_angle(rotation.x, pitch, ease_out)
	rotation.z = lerp_angle(rotation.z, roll, ease_out)
