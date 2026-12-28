class_name PlayerHud
extends Control
## Ekran jednego gracza: paski rozwoju, komunikaty i karta postaci z cechami.

const GOLD := Color("ffd35c")
const DIM := Color("9fb0c8")
const ARROWS := "↑↗→↘↓↙←↖"  # od kierunku patrzenia, w prawo

@export var profile: PlayerProfile
@export var rider: Rider
@export var quests: QuestLog
@export var traveller: Traveller
@export var camera: Camera3D
@export_multiline var help_on_foot: String
@export_multiline var help_on_dragon: String
@export var interact_key: String
@export var power_key: String
@export var sheet_key: String
## Podpowiedź na karcie postaci, z klawiszami tego gracza.
@export var sheet_help: String

var controls: PlayerInput
var is_sheet_open: bool = false

var _rows: Array[Dictionary] = []  # growth, id, label
var _headers: Dictionary[Growth, Label] = {}
var _selected: int = 0
var _toast_tween: Tween

@onready var _help: Label = $Help
@onready var _bars: Dictionary[Growth, Array] = {
	profile.dragon: [$Bars/DragonLabel, $Bars/DragonBar],
	profile.rider: [$Bars/RiderLabel, $Bars/RiderBar],
}
@onready var _notice: Label = $Bars/Notice
@onready var _quest: Label = $Quest
@onready var _power: Label = $Bars/Power
@onready var _fish: Label = $Bars/Fish
@onready var _trust: Label = $Bars/Trust
@onready var _toast: Label = $Toast
@onready var _prompt: Label = $Prompt
@onready var _stamina: ProgressBar = $Stamina
@onready var _sheet: PanelContainer = $Sheet
@onready var _list: VBoxContainer = $Sheet/Margin/List


func _ready() -> void:
	controls = PlayerInput.new(profile.player_id)
	($Bubbles as SpeechBubbles).camera = camera
	_sheet.hide()
	_toast.modulate.a = 0.0
	_build_sheet()
	for growth: Growth in _bars:
		growth.changed.connect(_refresh)
		growth.leveled_up.connect(_on_leveled_up.bind(growth))
	profile.fish_changed.connect(func(_count: int) -> void: _refresh())
	rider.dragon.taming.changed.connect(_refresh)
	traveller.arrived.connect(func(isle: Island) -> void: _show_toast(isle.title, 3.0))
	rider.whistled.connect(_on_whistled)
	rider.dragon.autopilot.arrived.connect(_show_toast.bind("Smok jest przy tobie!"))
	rider.was_hit.connect(
		func(stolen: bool) -> void: _show_toast("Wiking ukradł ci rybę!" if stolen else "Auć!")
	)
	quests.quest_finished.connect(func(quest: Quest) -> void: _show_toast(quest.finish_text, 4.0))
	quests.all_finished.connect(_show_toast.bind("Zwycięstwo! Jesteście bohaterami wysp!", 9.0))
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		torch.wrong_power.connect(_on_wrong_power.bind(torch))
	rider.dragon.taming.tamed.connect(_show_toast.bind("Smok ci zaufał!"))
	_refresh()


func _process(_delta: float) -> void:
	_help.text = help_on_dragon if rider.mount else help_on_foot
	_stamina.visible = rider.mount == null and rider.stamina < 1.0
	_stamina.value = rider.stamina
	_prompt.text = _prompt_text()
	_quest.text = _quest_text()
	_power.visible = rider.mount != null
	_power.text = "%s  moc: %s" % [power_key, rider.dragon.breath.label]
	_power.modulate = rider.dragon.breath.color.lightened(0.35)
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


func _quest_text() -> String:
	var quest := quests.current()
	if quest == null:
		return "Wszystkie questy ukończone!\nLatajcie, gdzie chcecie."
	var done := quests.progress(quest)
	var dots := "●".repeat(done) + "○".repeat(quest.goal - done)
	var text := "%s  %s\n%s" % [quest.title, dots, quest.description]
	if quest.id == &"torches":
		text += "\nNajbliższy znicz: %d m" % _nearest_torch()
	return text + _island_hint()


## Prowadzi lecącego gracza do najbliższej nieodkrytej wyspy.
func _island_hint() -> String:
	if rider.mount == null:
		return ""
	var goal: Island = null
	var best := INF
	for isle: Island in get_tree().get_nodes_in_group("island"):
		var gap := isle.global_position.distance_to(rider.global_position)
		if not isle.discovered and gap < best:
			best = gap
			goal = isle
	if goal == null:
		return ""
	var way := goal.global_position - camera.global_position
	var ahead := -camera.global_basis.z
	var turn := Vector2(ahead.x, ahead.z).angle_to(Vector2(way.x, way.z))
	var arrow := ARROWS[posmod(roundi(turn / (TAU / 8)), 8)]
	return "\n%s  Nieodkryta wyspa: %d m" % [arrow, int(best)]


func _nearest_torch() -> int:
	var best := INF
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		if not torch.is_lit:
			best = minf(best, torch.global_position.distance_to(rider.global_position))
	return 0 if best == INF else int(best)


func _on_whistled(heard: bool) -> void:
	_show_toast("Fiu, fiuuu!" if heard else "Smok ci jeszcze nie ufa i nie słucha.", 2.0)


func _on_wrong_power(torch: Torch) -> void:
	if torch.global_position.distance_to(rider.global_position) < 40.0:
		_show_toast("Znicz zapali tylko ogień!", 2.5)


func _prompt_text() -> String:
	var text := ""
	if rider.can_mount():
		text = "%s  wsiądź na smoka" % interact_key
	elif rider.can_dismount():
		text = "%s  zsiądź" % interact_key
	elif rider.can_feed():
		text = "%s  daj smokowi rybę" % interact_key
	elif rider.talk_partner():
		text = "%s  porozmawiaj" % interact_key
	elif rider.mount == null and rider.dragon.autopilot.is_active:
		text = "Smok leci do ciebie: %d m" % int(rider.dragon.autopilot.distance())
	elif rider.can_call_dragon() and rider.dragon.taming.is_tame():
		text = "%s  przywołaj smoka" % power_key
	elif rider.dragon.taming.is_scared():
		text = "Smok się spłoszył. Podejdź spokojnie, bez biegania."
	elif rider.is_near_dragon():
		text = "Smok ci nie ufa. Przynieś mu rybę."
	return text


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
	var taming := rider.dragon.taming
	_trust.visible = not taming.is_tame()
	_trust.text = "Zaufanie: " + "♥".repeat(taming.trust)
	_trust.text += "♡".repeat(maxi(taming.fish_needed - taming.trust, 0))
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
	_show_toast("%s: poziom %d!" % [growth.sheet.title, level])


func _show_toast(text: String, seconds: float = 1.6) -> void:
	_toast.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.8)
