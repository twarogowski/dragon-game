class_name TorchHold
extends Usable
## Jeździec, którego smok nie zieje ogniem, może wylądować i zapalić znicz własną pochodnią.

@export var torch: Torch


func prompt_for(rider: Rider) -> String:
	if torch.is_lit or rider.fighter.active or rider.dragon.look.has_power(&"fire"):
		return ""
	return "zapal znicz pochodnią"


func use(_rider: Rider) -> void:
	torch.ignite()
