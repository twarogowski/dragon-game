class_name PlayerHud
extends Control
## Ekran jednego gracza: paski rozwoju, komunikaty i karta postaci z cechami.

const GOLD := Color("ffd35c")
const DIM := Color("9fb0c8")

@export var profile: PlayerProfile
@export var rider: Rider
@export_multiline var help_on_foot: String
@export_multiline var help_on_dragon: String
@export var interact_key: String
@export var sheet_key: String
## Podpowiedź na karcie postaci, z klawiszami tego gracza.
@export var sheet_help: String

var controls: PlayerInput
var is_sheet_open: bool = false

var _rows: Array[Dictionary] = []  # growth, id, label
var _headers: Dictionary[Growth, Label] = {}
var _selected: int = 0

@onready var _help: Label = $Help
@onready var _bars: Dictionary[Growth, Array] = {
	profile.dragon: [$Bars/DragonLabel, $Bars/DragonBar],
	profile.rider: [$Bars/RiderLabel, $Bars/RiderBar],
}
@onready var _notice: Label = $Bars/Notice
@onready var _fish: Label = $Bars/Fish
@onready var _toast: Label = $Toast
@onready var _prompt: Label = $Prompt
@onready var _stamina: ProgressBar = $Stamina
@onready var _sheet: PanelContainer = $Sheet
@onready var _list: VBoxContainer = $Sheet/Margin/List


func _ready() -> void:
	controls = PlayerInput.new(profile.player_id)
	_sheet.hide()
	_toast.modulate.a = 0.0
	_build_sheet()
	for growth: Growth in _bars:
		growth.changed.connect(_refresh)
		growth.leveled_up.connect(_on_leveled_up.bind(growth))
	profile.fish_changed.connect(func(_count: int) -> void: _refresh())
	_refresh()


func _process(_delta: float) -> void:
	_help.text = help_on_dragon if rider.mount else help_on_foot
	_stamina.visible = rider.mount == null and rider.stamina < 1.0
	_stamina.value = rider.stamina
	_prompt.text = ""
	if rider.can_mount():
		_prompt.text = "%s  wsiądź na smoka" % interact_key
	elif rider.can_dismount():
		_prompt.text = "%s  zsiądź" % interact_key
	if controls.just_pressed(&"sheet"):
		_toggle_sheet()
	if not is_sheet_open:
		return
	var step := int(controls.just_pressed(&"back")) - int(controls.just_pressed(&"forward"))
	if step != 0:
		_selected = posmod(_selected + step, _rows.size())
		_refresh()
	if controls.just_pressed(&"fire") or controls.just_pressed(&"right"):
		_rows[_selected].growth.raise(_rows[_selected].id)


func _toggle_sheet() -> void:
	is_sheet_open = not is_sheet_open
	_sheet.visible = is_sheet_open
	rider.resting = is_sheet_open
	_refresh()


func _build_sheet() -> void:
	for growth: Growth in [profile.dragon, profile.rider]:
		_headers[growth] = _add_label(18, GOLD)
		for attribute in growth.sheet.attributes:
			_rows.append({growth = growth, id = attribute.id, label = _add_label(17, Color.WHITE)})
	_add_label(15, DIM).name = "Hint"


func _add_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_list.add_child(label)
	return label


func _refresh() -> void:
	var waiting := 0
	for growth: Growth in _bars:
		var label: Label = _bars[growth][0]
		var bar: ProgressBar = _bars[growth][1]
		label.text = "%s  poziom %d" % [growth.sheet.title, growth.level]
		bar.max_value = growth.xp_to_next()
		bar.value = bar.max_value if growth.is_max_level() else float(growth.xp)
		waiting += growth.points
		_headers[growth].text = (
			"%s   poziom %d   wolne punkty: %d"
			% [growth.sheet.title.to_upper(), growth.level, growth.points]
		)
	_fish.text = "Ryby: %d" % profile.fish
	_notice.text = "%s  karta postaci" % sheet_key
	if waiting > 0:
		_notice.text += "  (wolne punkty: %d)" % waiting
	_notice.modulate = GOLD if waiting > 0 else Color.WHITE

	for i in _rows.size():
		var growth: Growth = _rows[i].growth
		var id: StringName = _rows[i].id
		var value := growth.value(id)
		var label: Label = _rows[i].label
		var dots := "●".repeat(value) + "○".repeat(growth.rules.max_attribute - value)
		var plus := "  +" if growth.can_raise(id) else ""
		var cursor := "▶ " if i == _selected else "    "
		label.text = "%s%s  %s%s" % [cursor, dots, growth.sheet.find(id).label, plus]
		label.modulate = GOLD if i == _selected else Color.WHITE
	var row := _rows[_selected]
	var hint: Label = _list.get_node("Hint")
	hint.text = "%s\n%s" % [row.growth.sheet.find(row.id).hint, sheet_help]


func _on_leveled_up(level: int, growth: Growth) -> void:
	_toast.text = "%s: poziom %d!" % [growth.sheet.title, level]
	_toast.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.8)
