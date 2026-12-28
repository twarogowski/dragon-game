class_name DragonVoice
extends Node3D
## Odgłosy smoka: skrzydła, pęd powietrza, ryk, moc z paszczy, kroki i lądowanie.

const BREATHS: Dictionary[StringName, StringName] = {
	&"fire": &"fire_breath",
	&"lightning": &"sparks",
	&"gas": &"gas_breath",
	&"hypnosis": &"hypnosis"
}
const STRIDE := 2.6  # metry między krokami
const SILENT := -60.0

@export var dragon: Dragon

var _wind: AudioStreamPlayer3D
var _breaths: Dictionary[StringName, AudioStreamPlayer3D] = {}
var _walked: float = 0.0


func _ready() -> void:
	# Smok przygotowuje się po swoich dzieciach, więc dopiero teraz ma model i moce.
	set_process(false)
	await dragon.ready
	set_process(true)
	dragon.took_off.connect(_on_took_off)
	dragon.landed.connect(func() -> void: Sounds.play_on(self, &"land", 60.0, -4.0))
	dragon.model.flapped.connect(_on_flapped)
	dragon.taming.scared.connect(func() -> void: Sounds.play_on(self, &"dragon_hiss", 60.0))
	dragon.taming.tamed.connect(func() -> void: Sounds.play_on(self, &"roar", 220.0))
	_wind = Sounds.loop_on(self, &"flight_wind", 90.0, SILENT)
	for power: DragonPower in dragon.all_powers.values():
		var breath := Sounds.loop_on(self, BREATHS[power.id], 110.0, SILENT)
		breath.stream_paused = true
		_breaths[power.id] = breath


func _process(delta: float) -> void:
	var pace := clampf(dragon.velocity.length() / dragon.flight.max_speed, 0.0, 1.3)
	var wanted := linear_to_db(pow(pace, 1.4) * 0.8) if dragon.is_flying() else SILENT
	_wind.volume_db = move_toward(_wind.volume_db, maxf(wanted, SILENT), delta * 60.0)
	_wind.pitch_scale = 0.8 + pace * 0.45
	_wind.stream_paused = _wind.volume_db <= SILENT
	for id in _breaths:
		var is_on := dragon.is_firing and dragon.breath.id == id
		var breath := _breaths[id]
		breath.volume_db = move_toward(breath.volume_db, 0.0 if is_on else SILENT, delta * 260.0)
		breath.stream_paused = breath.volume_db <= SILENT
	if not dragon.is_flying():
		_walked += absf(dragon.speed) * delta
		if _walked > STRIDE:
			_walked = 0.0
			Sounds.play_on(self, &"dragon_step", 35.0, -8.0)


## Smok ryczy na start tylko z jeźdźcem, żeby spadanie ze skarpy nie było ryczące.
func _on_took_off() -> void:
	if dragon.pilot:
		Sounds.play_on(self, &"roar", 220.0, -3.0)


func _on_flapped(power: float) -> void:
	Sounds.play_on(self, &"wing", 70.0, linear_to_db(clampf(power, 0.05, 1.0)))
