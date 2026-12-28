class_name PauseMenu
extends ChoiceList
## Wspólne menu pod klawiszem Esc. Zatrzymuje grę obu graczom, a wybierać może każdy z nich.

signal quit_chosen
signal restart_chosen
signal races_chosen

const MAIN: Array[Dictionary] = [
	{id = &"play", text = "Gramy dalej", hint = "Wracacie do gry."},
	{
		id = &"races",
		text = "Zmień postacie",
		hint = "Człowiek, elf albo krasnolud. Poziomy i rzeczy zostają."
	},
	{
		id = &"quit",
		text = "Zapisz i wyjdź",
		hint = "Następnym razem zaczniecie w tym samym miejscu."
	},
	{id = &"ask", text = "Nowa gra", hint = "Zaczynacie przygodę od początku."},
]
const SURE: Array[Dictionary] = [
	{id = &"back", text = "Nie, zostawiamy", hint = "Nic się nie zmieni."},
	{
		id = &"restart",
		text = "Tak, zaczynamy od nowa",
		hint = "Stracicie poziomy, monety, rzeczy i questy obu graczy."
	},
]
const FAILED: Array[Dictionary] = [
	{id = &"play", text = "Gramy dalej", hint = "Wracacie do gry."},
	{
		id = &"quit_anyway",
		text = "Wyjdź bez zapisu",
		hint = "Przepadnie to, co po ostatnim zapisie."
	},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	# Na początku, bo wybór „Nowa gra” usuwa całą scenę razem z tym menu.
	if visible or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"ui_cancel"):
		if visible:
			close()
		else:
			open()
	elif not visible:
		return
	elif _is_any(event, [&"ui_up", &"p1_forward", &"p2_forward"]):
		move(-1)
	elif _is_any(event, [&"ui_down", &"p1_back", &"p2_back"]):
		move(1)
	elif _is_any(event, [&"ui_accept", &"p1_right", &"p2_right", &"p1_fire", &"p2_fire"]):
		choose()


func open() -> void:
	get_tree().paused = true
	_show_page("Przerwa", MAIN)
	show()


func close() -> void:
	get_tree().paused = false
	hide()


func show_failure(title: String) -> void:
	_show_page(title, FAILED)


func choose() -> void:
	match entries[selected].id:
		&"play":
			close()
		&"races":
			close()
			races_chosen.emit()
		&"quit":
			quit_chosen.emit()
		&"quit_anyway":
			get_tree().quit()
		&"ask":
			_show_page("Na pewno od nowa?", SURE)
		&"back":
			_show_page("Przerwa", MAIN)
		&"restart":
			restart_chosen.emit()


func _show_page(title: String, page: Array[Dictionary]) -> void:
	selected = 0
	var choices: Array[Dictionary] = []
	for entry in page:
		choices.append(entry.merged({note = "", item = null, dim = false}))
	fill(title, choices, "", "W S albo ↑ ↓ wybiera, Enter, D albo → zatwierdza, Esc wraca do gry.")


func _is_any(event: InputEvent, actions: Array[StringName]) -> bool:
	return actions.any(func(id: StringName) -> bool: return event.is_action_pressed(id))
