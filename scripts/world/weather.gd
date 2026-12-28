class_name Weather
extends Node
## Pogoda całego świata: najpierw zbierają się chmury, a dopiero z nich pada.
## Czy to deszcz, czy śnieg, zależy od strefy klimatycznej, w której jest gracz.

signal lightning

enum Kind { CLEAR, CLOUDY, FOG, SHOWER, STORM }

## Poniżej takiego zachmurzenia nigdy nic nie pada.
const CLOUDS_TO_FALL := 0.7
const DRIZZLE := 0.4
const NAMES: Dictionary[String, Kind] = {
	"słońce": Kind.CLEAR,
	"mgła": Kind.FOG,
	"śnieg": Kind.SHOWER,
	"snieg": Kind.SHOWER,
	"slonce": Kind.CLEAR,
	"chmury": Kind.CLOUDY,
	"mgla": Kind.FOG,
	"deszcz": Kind.SHOWER,
	"burza": Kind.STORM,
}
const OVERCAST: Dictionary[Kind, float] = {
	Kind.CLEAR: 0.0, Kind.CLOUDY: 0.82, Kind.FOG: 0.6, Kind.SHOWER: 0.92, Kind.STORM: 1.0
}
const FALL: Dictionary[Kind, float] = {
	Kind.CLEAR: 0.0, Kind.CLOUDY: 0.0, Kind.FOG: 0.0, Kind.SHOWER: 0.6, Kind.STORM: 1.0
}

@export var day: DayCycle
@export var kind: Kind = Kind.CLEAR
@export var running: bool = true
## Najkrótszy i najdłuższy czas jednej pogody, w sekundach.
@export var spell: Vector2 = Vector2(70, 160)
## Ile sekund chmury nadciągają albo się rozchodzą.
@export_range(1, 60) var change_time: float = 14.0
## Jak często trafia się słońce, chmury, mgła, opady i burza.
@export var chances: PackedFloat32Array = [4.0, 2.0, 1.0, 2.5, 1.0]
## Najkrótsza i najdłuższa przerwa między błyskawicami.
@export var lightning_pause: Vector2 = Vector2(6.0, 15.0)

var overcast: float = 0.0
var fall: float = 0.0
var mist: float = 0.0
var flash: float = 0.0
var rainbow: float = 0.0
var wet: float = 0.0

var _left: float = 0.0
var _next_flash: float = 4.0


func _ready() -> void:
	_left = randf_range(spell.x, spell.y)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--pogoda="):
			var wanted := argument.trim_prefix("--pogoda=")
			if NAMES.has(wanted):
				set_now(NAMES[wanted])
				running = false
			else:
				push_warning("Nieznana pogoda: %s. Do wyboru: %s" % [wanted, NAMES.keys()])
	_apply()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("wetness", 0.0)
	RenderingServer.global_shader_parameter_set("storm", 0.0)


func _process(delta: float) -> void:
	if running:
		_left -= delta
		if _left <= 0.0:
			kind = _pick_next()
			_left = randf_range(spell.x, spell.y)
	var step := delta / change_time
	overcast = move_toward(overcast, _wanted_clouds(), step)
	var ready := overcast >= CLOUDS_TO_FALL
	var was_falling := fall > 0.0
	fall = move_toward(fall, FALL[kind] if ready else 0.0, step * 1.5)
	if was_falling and fall == 0.0:
		rainbow = 1.0
	elif fall > 0.0:
		rainbow = 0.0
	else:
		rainbow = move_toward(rainbow, 0.0, delta / 75.0)
	mist = move_toward(mist, 1.0 if kind == Kind.FOG else 0.0, step)
	wet = move_toward(wet, 1.0 if fall > 0.0 else 0.0, delta / (8.0 if fall > 0.0 else 50.0))
	_update_lightning(delta)
	_apply()


## Ustawia pogodę od razu, bez czekania na chmury.
func set_now(what: Kind) -> void:
	kind = what
	overcast = OVERCAST[what]
	fall = FALL[what]
	mist = 1.0 if what == Kind.FOG else 0.0
	wet = 1.0 if fall > 0.0 else 0.0
	rainbow = 0.0


## Jak mocno pada w tej strefie. W wilgotnych strefach mży już z samych chmur.
func fall_in(climate: ClimateZone) -> float:
	if overcast < CLOUDS_TO_FALL:
		return 0.0
	if climate and climate.drizzles and kind == Kind.CLOUDY:
		return maxf(fall, DRIZZLE)
	return fall


## Chmury rozchodzą się dopiero wtedy, gdy przestanie padać.
func _wanted_clouds() -> float:
	return maxf(OVERCAST[kind], 0.85 if fall > 0.0 else 0.0)


func _pick_next() -> Kind:
	var total := 0.0
	for i in chances.size():
		total += chances[i] if i != kind else 0.0
	var pick := randf() * total
	for i in chances.size():
		if i == kind:
			continue
		pick -= chances[i]
		if pick <= 0.0:
			return i as Kind
	return Kind.CLEAR


## Jeden łagodny błysk naraz, nigdy szybkie migotanie.
func _update_lightning(delta: float) -> void:
	flash = move_toward(flash, 0.0, delta / 0.7)
	if kind != Kind.STORM or fall < 0.7:
		return
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(lightning_pause.x, lightning_pause.y)
		flash = 1.0
		day.bolt_angle = randf() * TAU
		lightning.emit()


func _apply() -> void:
	day.overcast = overcast
	day.haze = maxf(mist, fall * 0.16)
	day.flash = flash
	day.rainbow = rainbow
	RenderingServer.global_shader_parameter_set("wetness", wet)
	RenderingServer.global_shader_parameter_set("storm", maxf(fall - 0.5, 0.0) * 2.0)
