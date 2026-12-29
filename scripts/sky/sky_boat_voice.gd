class_name SkyBoatVoice
extends Node3D
## Odgłosy latającej łódki: skrzypienie lin, szum powietrza i huk palnika przy wznoszeniu.

const QUIET := -45.0

var boat: SkyBoat

var _creak: AudioStreamPlayer3D
var _air: AudioStreamPlayer3D
var _burner: AudioStreamPlayer3D


func _init(of_boat: SkyBoat) -> void:
	boat = of_boat


func _ready() -> void:
	_creak = Sounds.loop_on(self, &"boat_creak", 30.0, QUIET)
	_air = Sounds.loop_on(self, &"flight_wind", 50.0, QUIET)
	_burner = Sounds.loop_on(self, &"fire_breath", 60.0, QUIET)
	_burner.position = Vector3(0, 2.2, 0.4)


func _physics_process(delta: float) -> void:
	var is_manned := not boat.crew.is_empty()
	_fade(_creak, -18.0 if is_manned else QUIET, delta)
	var rush := clampf(absf(boat.speed) / SkyBoat.TOP, 0.0, 1.0)
	_fade(_air, lerpf(-34.0, -14.0, rush) if is_manned and rush > 0.1 else QUIET, delta)
	_fade(_burner, -16.0 if is_manned and boat.lift > 0.1 else QUIET, delta * 2.0)


## Cicha łódka zatrzymuje odtwarzacz, żeby nic nie kosztował.
func _fade(player: AudioStreamPlayer3D, volume: float, delta: float) -> void:
	player.volume_db = move_toward(player.volume_db, volume, delta * 30.0)
	player.stream_paused = player.volume_db <= QUIET + 0.1
