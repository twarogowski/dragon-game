class_name BoatVoice
extends Node3D
## Odgłosy łódki: plusk wioseł, skrzypienie drewna i łopot żagla.

const QUIET := -45.0

var boat: Boat

var _creak: AudioStreamPlayer3D
var _flap: AudioStreamPlayer3D
var _strokes: int = 0


func _init(of_boat: Boat) -> void:
	boat = of_boat


func _ready() -> void:
	_creak = Sounds.loop_on(self, &"boat_creak", 30.0, QUIET)
	if boat.has_sail:
		_flap = Sounds.loop_on(self, &"sail_flap", 45.0, QUIET)


func _physics_process(delta: float) -> void:
	var is_manned := not boat.crew.is_empty()
	_fade(_creak, -16.0 if is_manned else QUIET, delta)
	if boat.has_sail:
		# Najgłośniej łopocze żagiel, w który wieje z przodu.
		var flap := lerpf(-10.0, -22.0, (boat.tail_wind() + 1.0) / 2.0)
		_fade(_flap, flap if is_manned else QUIET, delta)
		return
	var strokes := floori((boat.model.stroke() - PI) / TAU)
	if strokes != _strokes:
		_strokes = strokes
		if is_manned and absf(boat.speed) > 0.8:
			Sounds.play_on(self, &"oar", 40.0, -9.0)


## Nieużywana łódka milczy, a jej odtwarzacz stoi, żeby nic nie kosztował.
func _fade(player: AudioStreamPlayer3D, volume: float, delta: float) -> void:
	player.volume_db = move_toward(player.volume_db, volume, delta * 30.0)
	player.stream_paused = player.volume_db <= QUIET + 0.1
