class_name DayCycle
extends Node
## Pory dnia: przesuwa słońce i księżyc, zmienia światło i kolory nieba, puszcza meteory.

signal night_started
signal day_started

const METEORS := 4
const FOG := 0.0016
const THICK_FOG := 0.017

@export var environment: WorldEnvironment
@export var light: DirectionalLight3D
## Godzina, o której zaczyna się gra.
@export_range(0, 24) var hour: float = 9.0
## Ile minut trwa cała doba.
@export_range(0.5, 120) var day_minutes: float = 12.0
@export var running: bool = true

@export_group("Niebo")
@export_range(0, 1) var clouds: float = 0.5
@export_range(0, 1) var aurora: float = 0.6
## Najkrótsza i najdłuższa przerwa między meteorami, w sekundach.
@export var meteor_pause: Vector2 = Vector2(3.0, 11.0)

## Ustawia je Weather: zachmurzenie, mgła, błysk pioruna i tęcza, wszystkie od 0 do 1.
var overcast: float = 0.0
var haze: float = 0.0
var flash: float = 0.0
var rainbow: float = 0.0
var bolt_angle: float = 0.0

var _sky: ShaderMaterial
var _was_night: bool = false
var _next_meteor: float = 2.0
var _meteors: Array[Dictionary] = []


func _ready() -> void:
	_sky = environment.environment.sky.sky_material
	_was_night = is_night()
	_apply()


func _process(delta: float) -> void:
	if running:
		hour = fposmod(hour + delta * 24.0 / (day_minutes * 60.0), 24.0)
	if is_night() != _was_night:
		_was_night = is_night()
		(night_started if _was_night else day_started).emit()
	_update_meteors(delta)
	_apply()


func sun_direction() -> Vector3:
	var angle := (hour - 6.0) / 24.0 * TAU
	return Vector3(cos(angle), sin(angle), 0.35).normalized()


func moon_direction() -> Vector3:
	var angle := (hour - 18.0) / 24.0 * TAU
	return Vector3(cos(angle), sin(angle), -0.55).normalized()


## 0 w dzień, 1 w środku nocy, z płynnym przejściem o zmierzchu i świcie.
func night_amount() -> float:
	return smoothstep(0.04, -0.2, sun_direction().y)


## 1, gdy słońce jest przy horyzoncie.
func dusk_amount() -> float:
	return exp(-pow((sun_direction().y - 0.02) * 5.0, 2.0))


func is_night() -> bool:
	return night_amount() > 0.5


## Puszcza jeden meteor po losowej stronie nieba.
func launch_meteor() -> void:
	if _meteors.size() >= METEORS:
		return
	var from := Vector3.FORWARD.rotated(Vector3.RIGHT, randf_range(0.45, 1.0))
	from = from.rotated(Vector3.UP, randf() * TAU)
	var side := from.cross(Vector3.UP).normalized() * randf_range(-1.0, 1.0)
	var path := (side + Vector3.DOWN * randf_range(0.35, 0.9)).normalized()
	_meteors.append(
		{from = from, path = path * randf_range(0.35, 0.7), age = 0.0, life = randf_range(0.7, 1.5)}
	)


func meteor_count() -> int:
	return _meteors.size()


func _update_meteors(delta: float) -> void:
	for meteor in _meteors:
		meteor.age += delta
	_meteors = _meteors.filter(func(m: Dictionary) -> bool: return m.age < m.life)
	if night_amount() < 0.6 or overcast > 0.5:
		return
	_next_meteor -= delta
	if _next_meteor <= 0.0:
		_next_meteor = randf_range(meteor_pause.x, meteor_pause.y)
		launch_meteor()
		if randf() < 0.3:  # czasem lecą dwa naraz
			launch_meteor()


func _apply() -> void:
	var night := night_amount()
	var dusk := dusk_amount()
	var sun := sun_direction()
	var moon := moon_direction()

	var top := Color("2866cf").lerp(Color("2b2a63"), dusk * 0.75).lerp(Color("050a1e"), night)
	var horizon := Color("b9dcf2").lerp(Color("e8a184"), dusk * 0.7).lerp(Color("14203f"), night)
	# Pod chmurami znika błękit i zachód słońca, a zostaje szarość.
	var gray_top := Color("6d7884").lerp(Color("0b0f17"), night)
	var gray_low := Color("a3adb5").lerp(Color("1a212c"), night)
	top = top.lerp(gray_top, overcast * 0.95).lerp(Color("aab4e0"), flash * 0.35)
	horizon = horizon.lerp(gray_low, overcast * 0.92).lerp(Color("c5cdf0"), flash * 0.3)
	_sky.set_shader_parameter("overcast", overcast)
	_sky.set_shader_parameter("flash", flash)
	_sky.set_shader_parameter("bolt_angle", bolt_angle)
	# Prawdziwa tęcza znika, gdy słońce stoi wysoko; tu zawsze wystaje ponad las.
	var center := Vector3(-sun.x, clampf(-sun.y, -0.22, 0.0), -sun.z - 0.3).normalized()
	_sky.set_shader_parameter("rainbow_center", center)
	_sky.set_shader_parameter("rainbow", rainbow * smoothstep(0.0, 0.1, sun.y))
	_sky.set_shader_parameter("sun_dir", sun)
	_sky.set_shader_parameter("moon_dir", moon)
	_sky.set_shader_parameter("top_color", top)
	_sky.set_shader_parameter("horizon_color", horizon)
	RenderingServer.global_shader_parameter_set("sky_top", top)  # odbicie nieba w morzu
	RenderingServer.global_shader_parameter_set("sky_horizon", horizon)
	_sky.set_shader_parameter("glow_color", Color("ffe2a8").lerp(Color("ff7a33"), dusk))
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("dusk", dusk * (1.0 - night * 0.8) * (1.0 - overcast * 0.85))
	_sky.set_shader_parameter("star_turn", hour / 24.0 * TAU)
	_sky.set_shader_parameter("clouds", clouds)
	_sky.set_shader_parameter("aurora", aurora)
	_apply_meteors()

	# Jedno światło: w dzień jest słońcem, w nocy księżycem. Zamiana wypada, gdy oba gasną.
	var by_sun := sun.y > -0.03
	var direction := sun if by_sun else moon
	light.look_at_from_position(Vector3.ZERO, -direction)
	if by_sun:
		light.light_color = Color("ffa262").lerp(Color("fff6e6"), smoothstep(0.02, 0.4, sun.y))
		light.light_energy = 0.72 * smoothstep(-0.03, 0.22, sun.y)
	else:
		light.light_color = Color("8fb0ff")
		light.light_energy = 0.3 * smoothstep(0.03, 0.3, moon.y)

	light.light_color = light.light_color.lerp(Color("d5dde6"), overcast * 0.6)
	light.light_energy *= lerpf(1.0, 0.38, overcast)
	light.shadow_opacity = lerpf(1.0, 0.35, overcast)

	var world := environment.environment
	world.ambient_light_color = (Color("fff7e6").lerp(Color("d79a9c"), dusk * 0.6).lerp(
		Color("5f7fd0"), night
	))
	var cool := Color("c3ccd6").lerp(Color("5a6c94"), night)
	world.ambient_light_color = world.ambient_light_color.lerp(cool, overcast * 0.8)
	world.ambient_light_energy = lerpf(0.34, 0.26, night) + flash * 0.4
	world.fog_density = lerpf(lerpf(FOG, FOG * 1.35, overcast), THICK_FOG, haze)
	world.fog_light_color = horizon


func _apply_meteors() -> void:
	var heads: Array[Vector4] = []
	var tails: Array[Vector4] = []
	for i in METEORS:
		if i >= _meteors.size():
			heads.append(Vector4(0, -1, 0, 0))
			tails.append(Vector4(0, -1, 0.1, 0))
			continue
		var meteor := _meteors[i]
		var t: float = meteor.age / meteor.life
		var head: Vector3 = (meteor.from + meteor.path * t).normalized()
		var tail: Vector3 = (meteor.from + meteor.path * maxf(t - 0.45, 0.0)).normalized()
		heads.append(Vector4(head.x, head.y, head.z, sin(t * PI)))
		tails.append(Vector4(tail.x, tail.y, tail.z, 0.0))
	_sky.set_shader_parameter("meteor_head", heads)
	_sky.set_shader_parameter("meteor_tail", tails)
