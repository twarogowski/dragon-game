extends Node
## Scena startowa: wspólny świat i dwa widoki obok siebie.

## Czy moce smoków działają na drugiego gracza. Wyłącz, gdy ktoś się obrazi.
@export var powers_hit_players: bool = true

## Zero to świat ułożony ręcznie. Inna liczba losuje góry, brzegi, rzeki i lasy;
## ta sama liczba zawsze daje ten sam świat.
@export_range(0, 999999) var world_seed: int = 0

## Plik zapisu. Puste pole: osobny plik dla każdego świata, a w testach żaden.
@export var save_path: String = ""

var _portals := PortalNetwork.new()
var _sea := Sea.new()
var _fleet := Fleet.new()
var _finds := SeaFinds.new()

@onready var _quests: QuestLog = $Quests
@onready var _save: SaveGame = $SaveGame
@onready var _menu: PauseMenu = $Menu/PauseMenu
@onready var _dungeon: Dungeon = $World/Dungeon


## Działa, zanim wyspy się zbudują, bo dzieci są gotowe później niż wejście rodzica do drzewa.
func _enter_tree() -> void:
	world_seed = WorldSeed.from_command_line(world_seed)
	WorldSeed.apply($World, world_seed)
	_portals.name = "Portals"
	_portals.portals = PortalSites.place($World)
	add_child(_portals)
	DockSites.place($World)
	_sea.name = "Sea"
	add_child(_sea)
	SkyBoat.launch($World, $World/SkyCity)
	SkyIsle.place_all($World)
	_fleet.name = "Fleet"
	$World.add_child(_fleet)
	_finds.name = "SeaFinds"
	$World.add_child(_finds)
	if world_seed != 0:
		print("Ziarno świata: %d" % world_seed)
		get_window().title = "Smocza Wyspa – świat %d" % world_seed


func _ready() -> void:
	($World/Island as Island).discovered = true
	PowerEffects.allowed = powers_hit_players
	# Najpierw wczytanie, żeby odtwarzane postępy nie zaliczały questów drugi raz.
	_save.start(save_path if save_path else SaveGame.path_for(get_tree(), world_seed))
	set_players(_save.player_count)
	for id in [1, 2]:
		(get_node("Screen/View%d/Viewport/Camera" % id) as ChaseCamera).snap()
	_draw_map()
	_connect_quests()
	_connect_sounds()
	_menu.quit_chosen.connect(_save_and_quit)
	_menu.restart_chosen.connect(_start_again)
	_menu.races_chosen.connect(_choose_races)
	_menu.players_chosen.connect(_change_players)
	_dungeon.entered.connect(func() -> void: _menu.is_underground = true)
	_dungeon.left.connect(func() -> void: _menu.is_underground = false)
	if _save.is_new_game:
		_choose_races()
	elif _save.file:
		_choose_dragons()
	# Świat rysują widoki graczy, więc główne okno nie musi robić tego trzeci raz.
	get_tree().root.disable_3d = true


## Jedna mapa świata wystarcza obu graczom.
func _draw_map() -> void:
	var islands := get_tree().get_nodes_in_group("island")
	var map := ImageTexture.create_from_image(WorldMap.paint(islands))
	for id in [1, 2]:
		(get_node("Hud/Player%d" % id) as PlayerHud).show_world(map)


func _choose_races() -> void:
	for id in range(1, _save.player_count + 1):
		(get_node("Hud/Player%d" % id) as PlayerHud).choose_race()


## Kreator dla tych, którzy jeszcze nie ułożyli swojego smoka.
func _choose_dragons() -> void:
	for id in range(1, _save.player_count + 1):
		(get_node("Hud/Player%d" % id) as PlayerHud).choose_dragon()


func _change_players() -> void:
	set_players(3 - _save.player_count)
	if _save.file:
		_choose_dragons()


## Jeden gracz dostaje cały ekran, a drugi jeździec znika, dopóki nie wróci do gry.
func set_players(count: int) -> void:
	var both := count == 2
	_save.player_count = count
	_menu.player_count = count
	_quests.is_solo = not both
	var second: Rider = $World/Rider2
	if not both and second.mount:
		second.dismount()  # jego smok sam wyląduje
	if not both:
		second.sailor.abandon()
	second.playing = both
	second.visible = both
	second.process_mode = Node.PROCESS_MODE_INHERIT if both else Node.PROCESS_MODE_DISABLED
	($Screen/View2 as Control).visible = both
	var view: SubViewport = $Screen/View2/Viewport
	view.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if both else SubViewport.UPDATE_DISABLED
	)
	view.audio_listener_enable_3d = both
	var hud: PlayerHud = $Hud/Player2
	hud.visible = both
	hud.process_mode = second.process_mode
	($Hud/Player1 as Control).anchor_right = 0.5 if both else 1.0
	_save.save_soon()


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
	_portals.woken.connect(func(_portal: Portal) -> void: _quests.advance(&"portals"))
	var plight := SkyCity.of(get_tree()).plight
	plight.relit.connect(_quests.advance.bind(&"balloons"))
	plight.changed.connect(_watch_plight)
	_watch_plight()
	_quests.quest_finished.connect(_on_quest_finished)


## Gdy miasto opada, jego quest jest najważniejszy.
func _watch_plight() -> void:
	var is_sinking := SkyCity.of(get_tree()).plight.mood == SkyPlight.Mood.SINKING
	_quests.focus = &"balloons" if is_sinking else &""


func _connect_sounds() -> void:
	_quests.quest_finished.connect(
		func(_quest: Quest) -> void: Sounds.announce(self, &"quest_done", -4.0)
	)
	for profile: PlayerProfile in _quests.profiles:
		for growth: Growth in [profile.rider, profile.dragon]:
			growth.leveled_up.connect(
				func(_level: int) -> void: Sounds.announce(self, &"level_up", -6.0)
			)


func _on_quest_finished(quest: Quest) -> void:
	if quest.id == &"portals":
		for portal in _portals.portals:
			portal.celebrate()


## Wyspa liczy się raz, nieważne który gracz dotarł pierwszy. Startowa się nie liczy.
func _on_island_reached(island: Island) -> void:
	if island.discovered:
		return
	island.discovered = true
	_quests.advance(&"explorers")


func _save_and_quit() -> void:
	if _save.save():
		get_tree().quit()
	else:
		_menu.show_failure("Nie udało się zapisać gry!")


func _start_again() -> void:
	if not _save.forget():
		_menu.show_failure("Nie udało się zacząć od nowa!")
		return
	get_tree().paused = false
	get_tree().reload_current_scene()


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, false)
	Sounds.forget()
	get_tree().root.disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"mute"):
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
