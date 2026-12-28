class_name ChoiceList
extends PanelContainer
## Okienko z listą, po której gracz chodzi swoimi klawiszami: sklep albo plecak.

const GOLD := Color("ffd35c")
const DIM := Color("9fb0c8")
const ROWS := 9  # tyle widać naraz, dalsze się przewijają

var selected: int = 0
## Wpisy: text (nazwa), note (np. cena), hint (opis), item (przedmiot), dim (czy przygaszony).
var entries: Array[Dictionary] = []

var _title := _label(20, GOLD)
var _empty := _label(17, DIM)
var _rows: Array[HBoxContainer] = []
var _hint := _label(15, Color.WHITE)
var _keys := _label(14, DIM)


func _init(rows: int = ROWS) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.07, 0.1, 0.17, 0.92)
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(20)
	add_theme_stylebox_override("panel", panel)
	custom_minimum_size = Vector2(480, 0)
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list := VBoxContainer.new()
	add_child(list)
	list.add_child(_title)
	list.add_child(_empty)
	for i in rows:
		var row := HBoxContainer.new()
		var text := _label(17, Color.WHITE)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		row.add_child(_label(17, Color.WHITE))
		list.add_child(row)
		_rows.append(row)
	for label: Label in [_hint, _keys]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 440
		list.add_child(label)
	hide()


func fill(title: String, choices: Array[Dictionary], nothing: String, keys: String) -> void:
	entries = choices
	selected = clampi(selected, 0, maxi(entries.size() - 1, 0))
	_title.text = title
	_empty.text = nothing
	_empty.visible = entries.is_empty()
	_keys.text = keys
	_draw_rows()


func move(step: int) -> void:
	if not entries.is_empty():
		selected = posmod(selected + step, entries.size())
		_draw_rows()


## Zaznaczony przedmiot albo null.
func item() -> Item:
	return null if entries.is_empty() else entries[selected].item


func _draw_rows() -> void:
	var first := clampi(selected - _rows.size() / 2, 0, maxi(entries.size() - _rows.size(), 0))
	for i in _rows.size():
		var at := first + i
		_rows[i].visible = at < entries.size()
		if at >= entries.size():
			continue
		var is_chosen := at == selected
		var text: Label = _rows[i].get_child(0)
		var note: Label = _rows[i].get_child(1)
		text.text = ("▶ " if is_chosen else "    ") + entries[at].text
		note.text = entries[at].note
		var color := GOLD if is_chosen else (DIM if entries[at].dim else Color.WHITE)
		text.modulate = color
		note.modulate = color
	_hint.text = "" if entries.is_empty() else "\n" + entries[selected].hint


static func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
