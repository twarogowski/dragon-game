class_name RacePanel
extends ChoiceList
## Wybór rasy na połowie ekranu jednego gracza.
## Postać zmienia się od razu, więc widać, kogo się wybiera.

const RACES: Array[Race] = [
	preload("res://resources/races/human.tres"),
	preload("res://resources/races/elf.tres"),
	preload("res://resources/races/dwarf.tres"),
]

var profile: PlayerProfile

var _opened: int = 0


func _init() -> void:
	super()
	set_anchors_preset(Control.PRESET_CENTER_TOP)  # na dole stoi postać
	offset_top = 16.0
	offset_bottom = 16.0
	grow_vertical = Control.GROW_DIRECTION_END


func open(keys: String) -> void:
	_opened = Engine.get_process_frames()
	var choices: Array[Dictionary] = []
	for race in RACES:
		choices.append({text = race.title, note = "", hint = race.hint, item = null, dim = false})
	selected = maxi(RACES.find(profile.race), 0)
	fill("Kim jesteś?", choices, "", keys)
	show()


func pick(step: int) -> void:
	move(step)
	profile.race = RACES[selected]


## Klawisz, który otworzył to okno, nie może go w tej samej chwili zatwierdzić.
func is_fresh() -> bool:
	return Engine.get_process_frames() - _opened < 2
