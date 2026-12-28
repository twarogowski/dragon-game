extends Node
## Scena startowa: wspólny świat i dwa widoki obok siebie.

## Czy moce smoków działają na drugiego gracza. Wyłącz, gdy ktoś się obrazi.
@export var powers_hit_players: bool = true

## Zero to świat ułożony ręcznie. Inna liczba losuje góry, brzegi, rzeki i lasy;
## ta sama liczba zawsze daje ten sam świat.
@export_range(0, 999999) var world_seed: int = 0

var _visited: Array[Island] = []

@onready var _quests: QuestLog = $Quests


## Działa, zanim wyspy się zbudują, bo dzieci są gotowe później niż wejście rodzica do drzewa.
func _enter_tree() -> void:
	world_seed = WorldSeed.from_command_line(world_seed)
	WorldSeed.apply($World, world_seed)
	if world_seed != 0:
		print("Ziarno świata: %d" % world_seed)
		get_window().title = "Smocza Wyspa – świat %d" % world_seed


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
	for id in [1, 2]:
		var traveller: Traveller = get_node("World/Traveller%d" % id)
		traveller.arrived.connect(_on_island_reached)


## Wyspa liczy się raz, nieważne który gracz dotarł pierwszy. Startowa się nie liczy.
func _on_island_reached(island: Island) -> void:
	if island in _visited or island == $World/Island:
		return
	_visited.append(island)
	_quests.advance(&"explorers")


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_tree().quit()
