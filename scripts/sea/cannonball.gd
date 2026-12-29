class_name Cannonball
extends Node3D
## Kula armatnia. Najpierw na wodzie pojawia się cel, dopiero potem pada strzał, więc można uciec.

## Kula doleciała do celu.
signal landed(point: Vector3)

const AIM := 0.9  # tyle sekund widać sam cel
const FLIGHT := 1.7
const WARNING := AIM + FLIGHT
const RADIUS := 3.2
const HIGH := 11.0

var _ship: Ship
var _muzzle: Vector3  # względem statku, bo do strzału jeszcze popłynie
var _from: Vector3
var _to: Vector3
var _time: float = 0.0
var _ball := MeshInstance3D.new()
var _mark := MeshInstance3D.new()
var _paint: StandardMaterial3D


## Strzela w punkt; muzzle to miejsce lufy na statku.
static func fire(ship: Ship, muzzle: Vector3, point: Vector3) -> Cannonball:
	var shot := Cannonball.new()
	shot._ship = ship
	shot._muzzle = muzzle
	shot._to = point
	ship.get_parent().add_child(shot)
	return shot


func _ready() -> void:
	var iron := SphereMesh.new()
	iron.radius = 0.34
	iron.height = 0.68
	iron.radial_segments = 12
	iron.rings = 6
	_ball.mesh = iron
	_ball.material_override = StandardMaterial3D.new()
	_ball.material_override.albedo_color = Color("1c1d22")
	_ball.visible = false
	add_child(_ball)
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * RADIUS * 2.0
	_paint = SpellWave.glow(Color.WHITE, 0.0)
	_paint.albedo_texture = _target()
	_paint.render_priority = 5
	_mark.mesh = disc
	_mark.material_override = _paint
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)


func _physics_process(delta: float) -> void:
	var before := _time
	_time += delta
	var sea := Sea.of(get_tree())
	var spot := Vector3(_to.x, 0, _to.z)
	_mark.global_position = spot + Vector3.UP * (sea.height(spot) + 0.35)
	_mark.scale = Vector3.ONE * lerpf(1.5, 1.0, minf(_time / WARNING, 1.0))
	_paint.albedo_color.a = minf(_time * 4.0, 1.0) * (0.75 + 0.25 * sin(_time * 14.0))
	if _time < AIM:
		return
	if before < AIM:
		_shoot()
	var way := minf((_time - AIM) / FLIGHT, 1.0)
	_ball.global_position = _from.lerp(_to, way) + Vector3.UP * HIGH * 4.0 * way * (1.0 - way)
	if way == 1.0:
		_land(sea)


func _shoot() -> void:
	_from = _ship.to_global(_muzzle)
	_ball.visible = true
	DustBurst.at(_ship, _from, 1.4, Color("ffcf6b"))
	Sounds.play_on(_ship, &"cannon", 260.0)


func _land(sea: Sea) -> void:
	landed.emit(_to)
	if _to.y < 3.0:
		var top := Vector3(_to.x, sea.height(_to) + 0.4, _to.z)
		DustBurst.at(self, top, 2.6, Color("e6f6ff"))
		var splash := Node3D.new()  # kula zaraz zniknie, a plusk ma wybrzmieć
		get_parent().add_child(splash)
		splash.global_position = top
		Sounds.play_on(splash, &"big_splash", 120.0, -2.0).finished.connect(splash.queue_free)
	else:
		DustBurst.at(self, _to, 2.2, Color("ffb35c"))
	queue_free()


## Ciemny cień z czerwoną obwódką.
static func _target() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.62, 0.72, 0.8, 0.92, 1.0])
	fade.colors = PackedColorArray(
		[
			Color(0.02, 0.03, 0.06, 0.62),
			Color(0.02, 0.03, 0.06, 0.4),
			Color(1.0, 0.25, 0.12, 0.35),
			Color(1.0, 0.3, 0.15, 0.95),
			Color(1.0, 0.3, 0.15, 0.95),
			Color(1.0, 0.3, 0.15, 0.0)
		]
	)
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 128
	dot.height = 128
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot
