class_name PlayerHud
extends Control
## Ekran jednego gracza: paski rozwoju, komunikaty i karta postaci z cechami.

const GOLD := Color("ffd35c")
const DIM := Color("9fb0c8")
const MAKEOVER_DISTANCE := 45.0
const ARROWS := "↑↗→↘↓↙←↖"  # od kierunku patrzenia, w prawo

@export var profile: PlayerProfile
@export var rider: Rider
@export var quests: QuestLog
@export var traveller: Traveller
@export var camera: Camera3D
@export var dungeon: Dungeon
@export_multiline var help_on_foot: String
@export_multiline var help_on_dragon: String
## Ruch, skok i bieg, np. „W S”, do podpowiedzi w lochu.
@export var jump_key: String
@export var run_key: String
@export var interact_key: String
@export var power_key: String
@export var sheet_key: String
## Podpowiedź na karcie postaci, z klawiszami tego gracza.
@export var sheet_help: String
@export var spell_key: String
@export var cast_key: String
@export var left_key: String
@export var right_key: String
@export var up_down_keys: String

var controls: PlayerInput
var is_sheet_open: bool = false

var _rows: Array[Dictionary] = []  # growth, id, label
var _headers: Dictionary[Growth, Label] = {}
var _selected: int = 0
var _toast_tween: Tween
var _bag := BagPanel.new()
var _map := Minimap.new()
var _races := RacePanel.new()
var _dragon := DragonPanel.new()
var _fight := DungeonPanel.new()
var _flash := ColorRect.new()  # błysk przy przejściu przez portal

@onready var _help: Label = $Help
@onready var _bars: Dictionary[Growth, Array] = {
	profile.dragon: [$Bars/DragonLabel, $Bars/DragonBar],
	profile.rider: [$Bars/RiderLabel, $Bars/RiderBar],
}
@onready var _notice: Label = $Bars/Notice
@onready var _quest: Label = $Quest
@onready var _power: Label = $Bars/Power
@onready var _fish: Label = $Bars/Fish
@onready var _coins: Label = $Bars/Coins
@onready var _spell: Label = $Bars/Spell
@onready var _mana: ProgressBar = $Bars/ManaBar
@onready var _boosts: Label = $Bars/Boosts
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
	_map.rider = rider
	add_child(_map)
	_fight.rider = rider
	_fight.dungeon = dungeon
	add_child(_fight)
	if dungeon:
		dungeon.announced.connect(_show_toast)
	_build_sheet()
	_build_bag()
	_races.profile = profile
	add_child(_races)
	_build_dragon_panel()
	profile.race_changed.connect(_refresh)
	for growth: Growth in _bars:
		growth.changed.connect(_refresh)
		growth.leveled_up.connect(_on_leveled_up.bind(growth))
	profile.fish_changed.connect(func(_count: int) -> void: _refresh())
	rider.dragon.taming.changed.connect(_refresh)
	traveller.arrived.connect(func(isle: Island) -> void: _show_toast(isle.title, 3.0))
	_connect_city()
	_connect_portals()
	_connect_pirates()
	rider.sailor.angler.caught.connect(_show_toast.bind(2.5))
	if SeaFinds.of(get_tree()):
		SeaFinds.of(get_tree()).announced.connect(_show_toast)
	rider.whistled.connect(_on_whistled)
	rider.dragon.autopilot.arrived.connect(
		func() -> void:
			var is_far := rider.dragon.autopilot.distance() > Rider.CALL_DISTANCE * 2.0
			_show_toast("Smok czeka na pomoście!" if is_far else "Smok jest przy tobie!")
	)
	rider.was_hit.connect(
		func(stolen: bool) -> void: _show_toast("Wiking ukradł ci rybę!" if stolen else "Auć!")
	)
	quests.quest_finished.connect(func(quest: Quest) -> void: _show_toast(quest.finish_text, 4.0))
	quests.all_finished.connect(_show_toast.bind("Zwycięstwo! Jesteście bohaterami wysp!", 9.0))
	for torch: Torch in get_tree().get_nodes_in_group("torch"):
		torch.wrong_power.connect(_on_wrong_power.bind(torch))
	rider.dragon.taming.tamed.connect(_show_toast.bind("Smok ci zaufał!"))
	_refresh()


func _connect_city() -> void:
	var city := SkyCity.of(get_tree())
	if city:
		_connect_rescue(city.rescue, SkyCity.TITLE)
		city.plight.told.connect(
			func(who: Rider, text: String, seconds: float) -> void:
				if who == rider:
					_show_toast(text, seconds)
		)
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		_connect_rescue(isle.rescue, isle.style.title)
		if isle.ruins:
			isle.ruins.told.connect(
				func(who: Rider, text: String, seconds: float) -> void:
					if who == rider:
						_show_toast(text, seconds)
			)


func _connect_rescue(rescue: SkyRescue, title: String) -> void:
	rescue.boarded.connect(
		func(who: Rider) -> void:
			if who == rider:
				_show_toast(title, 3.0)
	)
	rescue.rescued.connect(
		func(who: Rider, by_dragon: bool) -> void:
			if who == rider:
				_show_toast("Smok cię złapał!" if by_dragon else "Wiatr zaniósł cię z powrotem!")
	)


func _connect_portals() -> void:
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color.TRANSPARENT
	add_child(_flash)
	move_child(_flash, 0)
	var network := PortalNetwork.of(get_tree())
	if network:
		network.travelled.connect(_on_travelled)


func _connect_pirates() -> void:
	var fleet := Fleet.of(get_tree())
	var pirates := fleet.find(&"pirate") if fleet else null
	if pirates == null:
		return
	pirates.raid.robbed.connect(
		func(who: Rider, coins: int) -> void:
			if who == rider:
				_show_toast(
					"Trafili cię! Tracisz monety: %d" % coins if coins else "Trafili cię!", 2.5
				)
	)
	pirates.raid.wounded.connect(
		func(who: Rider, hits: int) -> void:
			if hits >= Raid.HITS:
				_show_toast("Piraci uciekają! Zgubili skrzynię.", 4.0)
			elif who == rider:
				_show_toast("Trafiasz piratów: %d z %d" % [hits, Raid.HITS], 2.5)
	)
	pirates.raid.thrown.connect(
		func(who: Rider) -> void:
			if who == rider:
				_show_toast("Piraci wyrzucili cię za burtę!", 3.0)
	)


func _on_travelled(who: Rider, _from: Portal, to: Portal) -> void:
	if who != rider:
		return
	(camera as ChaseCamera).snap()
	_flash.color = to.style.tint.lightened(0.5)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.7)
	_show_toast(to.style.title, 3.0)


func show_world(map: Texture2D) -> void:
	_map.show_world(map)


func _process(_delta: float) -> void:
	if controls.just_pressed(&"map"):
		profile.show_map = not profile.show_map
	var underground := rider.fighter.is_underground()
	_map.visible = profile.show_map and not underground and not _dragon.visible
	($Bars as Control).visible = not _dragon.visible
	if rider.sailor.is_flying():
		_help.text = _airship_help()
	elif rider.sailor.boat:
		_help.text = (
			"%s  płyń / wstecz\n%s %s  ster\n%s  przywołaj smoka"
			% [up_down_keys, left_key, right_key, power_key]
		)
		if rider.sailor.angler.can_cast():
			_help.text += "\n%s  zarzuć wędkę" % run_key
	elif rider.fighter.active:
		_help.text = _dungeon_help()
	else:
		_help.text = help_on_dragon if rider.mount else help_on_foot
	for label: Label in [_fish, _trust]:
		label.visible = not underground
	_trust.visible = _trust.visible and not rider.dragon.taming.is_tame()
	_stamina.visible = rider.mount == null and rider.stamina < 1.0
	_stamina.value = rider.stamina
	_prompt.text = _prompt_text()
	_quest.text = _quest_text()
	# Napis zmienia się raz na klatkę, bo inaczej cały panel układałby się od nowa.
	var is_sailing := rider.sailor.boat != null and rider.sailor.boat.has_sail
	_power.visible = rider.mount != null or is_sailing
	if is_sailing:
		_show_wind(rider.sailor.boat)
	else:
		_power.text = "%s  moc: %s" % [power_key, rider.dragon.breath.label]
		_power.modulate = rider.dragon.breath.color.lightened(0.35)
	_show_magic()
	for label: Label in [_help, _quest, _prompt, _toast]:
		label.visible = not (_races.visible or _dragon.visible)
	if _races.visible:
		_use_races()
		return
	if _dragon.visible:
		_use_dragon_panel()
		return
	if controls.just_pressed(&"sheet"):
		if _bag.visible:
			_close_bag()
		else:
			_toggle_sheet()
		return
	var step := int(controls.just_pressed(&"back")) - int(controls.just_pressed(&"forward"))
	if _bag.visible:
		_use_bag(step)
		return
	if not is_sheet_open:
		return
	if controls.just_pressed(&"left"):
		_toggle_sheet()
		rider.resting = true
		_bag.open_bag()
		return
	if step != 0:
		_selected = posmod(_selected + step, _rows.size())
		_refresh()
	if controls.just_pressed(&"fire") or controls.just_pressed(&"right"):
		_rows[_selected].growth.raise(_rows[_selected].id)


## Otwiera wybór rasy. Jeździec odwraca się przodem do kamery, żeby było go widać.
func choose_race() -> void:
	if _bag.visible:
		_bag.close()
	if is_sheet_open:
		_toggle_sheet()
	rider.resting = true
	_races.open("%s wybiera, %s zatwierdza." % [up_down_keys, right_key])


func _use_races() -> void:
	rider.model.rotation.y = 0.0 if rider.mount else PI
	var step := int(controls.just_pressed(&"back")) - int(controls.just_pressed(&"forward"))
	if step != 0:
		_races.pick(step)
	var is_done := controls.just_pressed(&"right") or controls.just_pressed(&"fire")
	if (is_done or controls.just_pressed(&"sheet")) and not _races.is_fresh():
		_races.hide()
		rider.model.rotation.y = 0.0
		rider.resting = false
		choose_dragon()


## Pierwszy, darmowy wybór smoka. Kto już ma swojego, tego gra o nic nie pyta.
func choose_dragon() -> void:
	if not rider.dragon.is_look_chosen and not _races.visible:
		_open_dragon_panel(0)


func _build_dragon_panel() -> void:
	_dragon.dragon = rider.dragon
	_dragon.bag = profile.bag
	_dragon.keys = {&"up_down": up_down_keys, &"left": left_key, &"right": right_key}
	add_child(_dragon)
	_dragon.closed.connect(
		func() -> void:
			rider.resting = false
			(camera as ChaseCamera).showcase = null
			(camera as ChaseCamera).snap()
	)
	_bag.makeover_chosen.connect(_on_makeover_chosen)
	for effects: PowerEffects in [rider.effects, rider.dragon.effects]:
		effects.hit.connect(_on_power_hit)


func _on_makeover_chosen(price: int) -> void:
	if rider.global_position.distance_to(rider.dragon.global_position) > MAKEOVER_DISTANCE:
		_bag.message = "Najpierw przywołaj smoka, musi stać w pobliżu."
		_bag.refresh()
		return
	_bag.close()
	_open_dragon_panel(price)


func _open_dragon_panel(price: int) -> void:
	if _bag.visible:
		_bag.close()
	if is_sheet_open:
		_toggle_sheet()
	rider.resting = true
	(camera as ChaseCamera).showcase = rider.dragon
	_dragon.open(price)


func _use_dragon_panel() -> void:
	if _dragon.is_fresh():
		return
	var step := int(controls.just_pressed(&"back")) - int(controls.just_pressed(&"forward"))
	var way := int(controls.just_pressed(&"right")) - int(controls.just_pressed(&"left"))
	if step != 0:
		_dragon.move(step)
	elif way != 0:
		_dragon.change(way)
	elif controls.just_pressed(&"sheet"):
		_dragon.cancel()


func _on_power_hit(id: StringName) -> void:
	if id == &"hypnosis":
		_show_toast("Hipnoza! Lewo i prawo się zamieniły!", 3.0)
	elif id == &"gas":
		_show_toast("Ekhe, ekhe! Trujący gaz!", 2.0)


func _build_bag() -> void:
	add_child(_bag)
	_bag.bag = profile.bag
	_bag.keys = {
		&"up_down": up_down_keys, &"left": left_key, &"right": right_key, &"sheet": sheet_key
	}
	profile.bag.changed.connect(_refresh)
	rider.shop_entered.connect(_on_shop_entered)
	rider.magic.cast_failed.connect(_show_toast.bind(1.6))
	rider.boosted.connect(func(potion: Item) -> void: _show_toast("Gul, gul! %s" % potion.title))


func _on_shop_entered(merchant: Merchant) -> void:
	var gift := merchant.welcome(profile.bag)
	rider.resting = true
	_bag.open_shop(merchant)
	if gift:
		_bag.message = "Prezent! Nowy czar: %s. Rzucasz go klawiszem %s." % [gift.title, cast_key]
		_bag.refresh()


func _use_bag(step: int) -> void:
	if step != 0:
		_bag.message = ""
		_bag.move(step)
	if controls.just_pressed(&"left"):
		if _bag.mode == BagPanel.Mode.BAG:
			_bag.close()
			_toggle_sheet()
		else:
			_bag.swap_mode()
	elif controls.just_pressed(&"right") or controls.just_pressed(&"fire"):
		_bag.confirm()


func _close_bag() -> void:
	_bag.close()
	rider.resting = false


func _show_magic() -> void:
	var spell := rider.magic.current()
	var on_foot := rider.mount == null and spell != null
	_spell.visible = on_foot
	_mana.visible = on_foot
	if on_foot:
		_mana.max_value = rider.magic.max_mana()
		_mana.value = rider.magic.mana
		_spell.text = "%s  czar: %s" % [cast_key, spell.title]
		if rider.magic.spells().size() > 1:
			_spell.text += "   (%s zmienia)" % spell_key
		_spell.modulate = spell.color.lightened(0.3)
	var active: Array[String] = []
	for id in rider.boosts:
		var title := "szybkość" if id == &"speed" else "wysoki skok"
		active.append("%s %d s" % [title, ceili(rider.boosts[id])])
	_boosts.visible = not active.is_empty()
	_boosts.text = "Eliksir: " + ", ".join(active)


func _dungeon_help() -> String:
	var lines: Array[String] = [
		"%s  cios mieczem" % power_key,
		"%s  skok" % jump_key,
		"%s  bieg" % run_key,
	]
	if rider.magic.current():
		lines.append("%s  czar" % cast_key)
	return "\n".join(lines)


func _quest_text() -> String:
	if rider.fighter.is_underground():
		var here := dungeon.kind
		return "%s\n%s" % [here.title, dungeon.advice()]
	var quest := quests.current()
	if quest == null:
		return "Wszystkie questy ukończone!\nLatajcie, gdzie chcecie." + _treasure_hint()
	var done := quests.progress(quest)
	var dots := "●".repeat(done) + "○".repeat(quests.goal(quest) - done)
	var text := "%s  %s\n%s" % [quest.title, dots, quests.description(quest)]
	if quest.id == &"torches":
		text += "\nNajbliższy znicz: %d m" % _nearest_torch()
	elif quest.id == &"balloons":
		text += _balloon_hint()
	return text + _island_hint() + _treasure_hint()


## Prowadzi do burmistrza albo do najbliższego zgasłego palnika.
func _balloon_hint() -> String:
	var city := SkyCity.of(get_tree())
	if city.plight.mood == SkyPlight.Mood.CALM:
		return _pointer("Burmistrz", city.mayor.global_position) if city.is_known else ""
	var best: SkyBellows = null
	for one in city.plight.bellows:
		var gap := one.global_position.distance_to(rider.global_position)
		if not one.is_lit:
			if best == null or gap < best.global_position.distance_to(rider.global_position):
				best = one
	return _pointer("Zgasły palnik", best.global_position) if best else ""


## Żeglarz widzi, dokąd wieje wiatr względem dziobu.
func _show_wind(boat: Boat) -> void:
	var wind := boat.global_basis.inverse() * Sea.of(get_tree()).wind()
	var turn := Vector2(0, -1).angle_to(Vector2(wind.x, wind.z))
	var tail := boat.tail_wind()
	var title := "z boku"
	if tail > 0.5:
		title = "w plecy, pełna szybkość!"
	elif tail < -0.5:
		title = "w twarz, płyniesz wolno"
	_power.text = "Wiatr %s  %s" % [ARROWS[posmod(roundi(turn / (TAU / 8)), 8)], title]
	_power.modulate = Color("bfe6ff")


func _airship_help() -> String:
	if rider.sailor.boat.crew[0] != rider:
		return "Jesteś pasażerem\n%s  strzał z działka" % run_key
	var text := (
		"%s  leć / wstecz\n%s %s  ster\n%s  w górę\n%s  w dół"
		% [up_down_keys, left_key, right_key, jump_key, cast_key]
	)
	return text if rider.sailor.boat.crew.size() > 1 else text + "\n%s  strzał z działka" % run_key


func _climb_text() -> String:
	return "%s  wejdź na pokład: %s" % [interact_key, rider.sailor.ship_nearby().kind.title]


func _boat_text() -> String:
	match rider.sailor.angler.mood:
		Angler.Mood.BITE:
			return "Bierze! %s  ciągnij!" % run_key
		Angler.Mood.WAIT:
			return "Czekaj, aż spławik zanurkuje…"
	if rider.sailor.ship_nearby():
		return _climb_text()
	if rider.sailor.can_land():
		return "%s  wysiądź" % interact_key
	if rider.can_mount():
		return "%s  wskocz na smoka" % interact_key
	return ""


## Prowadzi do krzyżyka z mapy, także pieszo.
func _treasure_hint() -> String:
	var spot := get_tree().get_first_node_in_group("treasure") as Treasure
	if spot == null or rider.fighter.is_underground():
		return ""
	return _pointer("Skarb", spot.global_position)


func _pointer(title: String, point: Vector3) -> String:
	var way := point - camera.global_position
	var ahead := -camera.global_basis.z
	var turn := Vector2(ahead.x, ahead.z).angle_to(Vector2(way.x, way.z))
	var arrow := ARROWS[posmod(roundi(turn / (TAU / 8)), 8)]
	return "\n%s  %s: %d m" % [arrow, title, int(point.distance_to(rider.global_position))]


## Prowadzi lecącego albo płynącego gracza do najbliższej nieodkrytej wyspy.
func _island_hint() -> String:
	if rider.mount == null and rider.sailor.boat == null:
		return ""
	var goal: Node3D = null
	var best := INF
	var city := SkyCity.of(get_tree())
	if city and not city.is_known and rider.mount:
		goal = city
		best = city.global_position.distance_to(rider.global_position)
	for isle: Island in get_tree().get_nodes_in_group("island"):
		var gap := isle.global_position.distance_to(rider.global_position)
		if not isle.discovered and gap < best:
			best = gap
			goal = isle
	for isle: SkyIsle in get_tree().get_nodes_in_group("sky_isle"):
		var gap := isle.global_position.distance_to(rider.global_position)
		if not isle.discovered and gap < best:
			best = gap
			goal = isle
	if goal == null:
		return ""
	var title := "Coś wisi pod balonami" if goal == city else "Nieodkryta wyspa"
	if goal is SkyIsle:
		title = "Wyspa w chmurach"
	return _pointer(title, goal.global_position)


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
	if rider.carrier:
		return "%s  puść linę" % jump_key if rider.carrier.is_hanging() else ""
	if rider.fighter.active or Usable.nearest(rider):
		return _place_text()
	if rider.sailor.boat:
		return _boat_text()
	if rider.sailor.ship_nearby():
		return _climb_text()
	if rider.sailor.is_carried:
		return "Tu jest za głęboko! Prąd zanosi cię do brzegu."
	if rider.shop_nearby():
		text = "%s  sklep: %s" % [interact_key, rider.shop_nearby().title]
	elif rider.can_mount():
		text = "%s  wsiądź na smoka" % interact_key
	elif rider.sailor.boat_nearby():
		var boat := rider.sailor.boat_nearby()
		text = "%s  wsiądź do %s" % [interact_key, boat.title()]
		if boat.crew.size() == 1:
			text += " jako pasażer"
	elif PortalNetwork.beside(rider):
		text = _portal_text(PortalNetwork.beside(rider))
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


func _portal_text(portal: Portal) -> String:
	if portal.target == null:
		return "Obudź drugi portal, żeby ten dokądś prowadził."
	if PortalNetwork.of(get_tree()).targets_of(portal).size() < 2:
		return "Portal prowadzi do: %s" % portal.target.style.title
	return "%s  zmień cel (teraz: %s)" % [interact_key, portal.target.style.title]


## Podpowiedź w lochu i przy jego bramie.
func _place_text() -> String:
	var fighter := rider.fighter
	if fighter.is_down:
		if quests.is_solo:
			return ""
		return "Kolega może ci pomóc wstać!"
	var friend := fighter.fallen_friend()
	if friend:
		var done := "●".repeat(int(friend.rescue * 5.0))
		return "Przytrzymaj %s, żeby pomóc koledze wstać  %s" % [interact_key, done]
	var thing := Usable.nearest(rider)
	if thing == null:
		return ""
	var text := thing.prompt_for(rider)
	return "%s  %s" % [interact_key, text] if thing.can_use(rider) else text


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
			% [_full_title(growth).to_upper(), growth.level, growth.points]
		)
	_fish.text = "Ryby: %d" % profile.fish
	_coins.text = "Monety: %d" % profile.bag.coins
	if _bag.visible:
		_bag.refresh()
	var taming := rider.dragon.taming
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
		var extra: int = growth.gear.get(id, 0)
		var gear := "  (+%d z rzeczy)" % extra if extra else ""
		label.text = "%s%s  %s%s%s" % [cursor, dots, growth.sheet.find(id).label, gear, plus]
		label.modulate = GOLD if i == _selected else Color.WHITE
	var row := _rows[_selected]
	var hint: Label = _list.get_node("Hint")
	hint.text = (
		"%s\n%s\n%s otwiera plecak." % [row.growth.sheet.find(row.id).hint, sheet_help, left_key]
	)


## Na karcie jeźdźca widać też jego rasę.
func _full_title(growth: Growth) -> String:
	if growth == profile.rider and profile.race:
		return "%s: %s" % [growth.sheet.title, profile.race.title]
	return growth.sheet.title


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
