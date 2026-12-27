extends Node
## Scena startowa: wspólny świat i dwa widoki obok siebie.

## Czy moce smoków działają na drugiego gracza. Wyłącz, gdy ktoś się obrazi.
@export var powers_hit_players: bool = true


func _ready() -> void:
	PowerEffects.allowed = powers_hit_players
	# Świat rysują widoki graczy, więc główne okno nie musi robić tego trzeci raz.
	get_tree().root.disable_3d = true


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_tree().quit()
