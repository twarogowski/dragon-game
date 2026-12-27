extends Node
## Scena startowa: wspólny świat i dwa widoki obok siebie.

## Czy moce smoków działają na drugiego gracza. Wyłącz, gdy ktoś się obrazi.
@export var powers_hit_players: bool = true

@onready var _quests: QuestLog = $Quests


func _ready() -> void:
	PowerEffects.allowed = powers_hit_players
	_connect_quests()
	# Świat rysują widoki graczy, więc główne okno nie musi robić tego trzeci raz.
	get_tree().root.disable_3d = true


func _connect_quests() -> void:
	for id in [1, 2]:
		var dragon: Dragon = get_node("World/Dragon%d" % id)
		dragon.taming.tamed.connect(_quests.advance.bind(&"taming"))
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		torch.lit.connect(_quests.advance.bind(&"torches"))
		_quests.all_finished.connect(torch.celebrate)


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_tree().quit()
