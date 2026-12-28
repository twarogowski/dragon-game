class_name DungeonPanel
extends Control
## To, co gracz widzi tylko w lochu: serca u góry ekranu i pasek życia strażnika.

const RED := Color("ff4b5c")

var rider: Rider
var dungeon: Dungeon

var _hearts := Label.new()
var _boss := Label.new()
var _bar := ProgressBar.new()
var _shown: int = -1


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.offset_top = 14.0
	add_child(box)
	for label: Label in [_hearts, _boss]:
		var style := LabelSettings.new()
		style.font_size = 34 if label == _hearts else 18
		style.outline_size = 10
		style.outline_color = Color(0, 0, 0, 0.75)
		label.label_settings = style
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	_hearts.label_settings.font_color = RED
	_bar.custom_minimum_size = Vector2(280, 14)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _plate(Color(0, 0, 0, 0.5)))
	_bar.add_theme_stylebox_override("fill", _plate(RED))
	box.add_child(_bar)


func _process(_delta: float) -> void:
	visible = rider.fighter.active
	if not visible:
		return
	var hearts := rider.fighter.hearts
	if hearts != _shown:
		_shown = hearts
		_hearts.text = "♥".repeat(hearts) + "♡".repeat(Fighter.HEARTS - hearts)
	var boss := dungeon.boss if dungeon else null
	var is_met := boss != null and boss.is_awake()
	_boss.visible = is_met
	_bar.visible = is_met
	if is_met:
		_boss.text = boss.kind.title
		_bar.max_value = boss.max_health
		_bar.value = boss.health


func _plate(color: Color) -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.bg_color = color
	plate.set_corner_radius_all(6)
	return plate
