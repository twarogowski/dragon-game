class_name DragonPanel
extends ChoiceList
## Kreator smoka na połowie ekranu jednego gracza. Smok zmienia się od razu.
## Pierwszy raz jest za darmo, a późniejsze zmiany kosztują u sprzedawcy.

signal closed

const ROWS_SHOWN := 6  # dalsze się przewijają, bo niżej musi się zmieścić smok
const PAID := "Odmienić (monety: %d)"

var dragon: Dragon
var bag: Backpack
## Klawisze tego gracza do podpowiedzi: up_down, left, right.
var keys: Dictionary[StringName, String] = {}
var price: int = 0

var _before: DragonLook
var _opened: int = 0


func _init() -> void:
	super(ROWS_SHOWN)
	set_anchors_preset(Control.PRESET_CENTER_TOP)  # na dole stoi smok
	offset_top = 12.0
	offset_bottom = 12.0
	grow_vertical = Control.GROW_DIRECTION_END


func open(new_price: int) -> void:
	price = new_price
	_opened = Engine.get_process_frames()
	_before = dragon.look
	selected = 0
	dragon.wear(_before.duplicate())
	_refresh()
	show()


## Klawisz, który otworzył to okno, nie może w tej samej chwili niczego zmienić.
func is_fresh() -> bool:
	return Engine.get_process_frames() - _opened < 2


## Zmienia zaznaczoną cechę, a na ostatnich wierszach zatwierdza albo rezygnuje.
func change(step: int) -> void:
	var id: StringName = entries[selected].id
	if id == &"done":
		if step > 0:
			_finish()
	elif id == &"cancel":
		if step > 0:
			cancel()
	else:
		var look := dragon.look
		look.change(id, step)
		dragon.wear(look)
		if id in [&"power", &"second_power"]:
			dragon.show_power(dragon.all_powers[look.get(id)])
		_refresh()


## Przywraca smoka sprzed zmian. Przy pierwszym wyborze zostaje taki, jaki jest.
func cancel() -> void:
	if price == 0:
		_finish()
		return
	dragon.wear(_before)
	_close()


func _finish() -> void:
	if price > 0 and dragon.look.to_save() != _before.to_save():
		if bag.coins < price:
			return
		bag.coins -= price
		Sounds.announce(self, &"coins", -8.0)
	dragon.is_look_chosen = true
	Sounds.play_on(dragon, &"magic", 40.0, -4.0)
	_close()


func _close() -> void:
	hide()
	closed.emit()


## Pokazuje, że nad albo pod widocznymi wierszami jest coś jeszcze.
func _draw_rows() -> void:
	super()
	var first := clampi(selected - ROWS_SHOWN / 2, 0, entries.size() - ROWS_SHOWN)
	_title.text = "Jaki jest twój smok?   %d z %d" % [selected + 1, entries.size()]
	if first > 0:
		_title.text += "  ▲"
	if first + ROWS_SHOWN < entries.size():
		_title.text += "  ▼"


func _refresh() -> void:
	var choices: Array[Dictionary] = []
	for id in DragonLook.CHOICES:
		(
			choices
			. append(
				{
					id = id,
					text = DragonLook.CHOICES[id].title,
					note = "◀ %s ▶" % dragon.look.title_of(id),
					hint = dragon.look.hint_of(id),
					item = null,
					dim = false,
				}
			)
		)
	var done := PAID % price if price else "Gotowe, to mój smok!"
	choices.append({id = &"done", text = done, note = "", hint = "", item = null, dim = false})
	if price:
		choices.append(
			{
				id = &"cancel",
				text = "Zostaje, jak był",
				note = "",
				hint = "",
				item = null,
				dim = false
			}
		)
	var help := "%s wybiera, %s i %s zmieniają, na dole %s zatwierdza."
	fill(
		"Jaki jest twój smok?",
		choices,
		"",
		help % [keys.up_down, keys.left, keys.right, keys.right]
	)
