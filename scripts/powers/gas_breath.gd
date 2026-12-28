class_name GasBreath
extends DragonPower
## Trujący gaz: krótki kłąb z paszczy, który zostawia w powietrzu chmurę.

const CLOUD_EVERY := 0.55  # sekund ziania na jedną chmurę

var _wait: float = CLOUD_EVERY * 0.5

@onready var _smoke: GPUParticles3D = $Smoke


func _physics_process(delta: float) -> void:
	_smoke.emitting = active
	_smoke.scale = Vector3.ONE * strength
	if not active:
		_wait = CLOUD_EVERY * 0.5
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = CLOUD_EVERY
		GasCloud.leave(self)
