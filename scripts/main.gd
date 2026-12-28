extends Node
## Scena startowa: wspólny świat i dwa widoki obok siebie.

## Czy moce smoków działają na drugiego gracza. Wyłącz, gdy ktoś się obrazi.
@export var powers_hit_players: bool = true

## Zero to świat ułożony ręcznie. Inna liczba losuje góry, brzegi, rzeki i lasy;
## ta sama liczba zawsze daje ten sam świat.
@export_range(0, 999999) var world_seed: int = 0

@onready var _quests: QuestLog = $Quests


## Działa, zanim wyspy się zbudują, bo dzieci są gotowe później niż wejście rodzica do drzewa.
func _enter_tree() -> void:
	world_seed = WorldSeed.from_command_line(world_seed)
	WorldSeed.apply($World, world_seed)
	if world_seed != 0:
		print("Ziarno świata: %d" % world_seed)
		get_window().title = "Smocza Wyspa – świat %d" % world_seed


func _ready() -> void:
	($World/Island as Island).discovered = true
	PowerEffects.allowed = powers_hit_players
	_connect_quests()
	_connect_sounds()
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


func _connect_sounds() -> void:
	_quests.quest_finished.connect(
		func(_quest: Quest) -> void: Sounds.announce(self, &"quest_done", -4.0)
	)
	for profile: PlayerProfile in _quests.profiles:
		for growth: Growth in [profile.rider, profile.dragon]:
			growth.leveled_up.connect(
				func(_level: int) -> void: Sounds.announce(self, &"level_up", -6.0)
			)


## Wyspa liczy się raz, nieważne który gracz dotarł pierwszy. Startowa się nie liczy.
func _on_island_reached(island: Island) -> void:
	if island.discovered:
		return
	island.discovered = true
	_quests.advance(&"explorers")


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, false)
	Sounds.forget()
	get_tree().root.disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_tree().quit()
	elif event.is_action_pressed(&"mute"):
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
