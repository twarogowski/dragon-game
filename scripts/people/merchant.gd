class_name Merchant
extends Node3D
## Sprzedawca przy straganie. Przy nim nikt nikogo nie bije, więc można spokojnie kupować.

const HEARING := 9.0
const PEACE := 8.0  # tylu metrów od siebie pilnuje sprzedawca
const GREET_PAUSE := 25.0

@export var title: String = "Sprzedawca"
@export var model: PackedScene
@export var look: RiderLook
@export var stall: PackedScene
## Dom za plecami sprzedawcy; może go nie być.
@export var house: PackedScene
@export var house_size: Vector3 = Vector3(4.2, 7, 4.2)
@export_range(3, 20) var house_distance: float = 7.0
@export var paint: Color = Color("5a3fa0")
@export var stock: Array[Item] = []
@export var greetings: PackedStringArray = ["Zapraszam!"]
@export var thanks: PackedStringArray = ["Dziękuję!"]
## Czar, który każdy gracz dostaje za darmo przy pierwszej wizycie.
@export var gift: Spell

var speech: String = ""

var _speech_time: float = 0.0
var _pause: float = 0.0
var _view: RiderModel


func _ready() -> void:
	add_to_group("merchant")
	add_to_group("speaker")
	var person: Node3D = model.instantiate()
	person.set_script(preload("res://scripts/rider_model.gd"))
	_view = person as RiderModel
	add_child(_view)
	look.apply_to(_view)
	if stall:
		add_child(Prop.create(stall, Vector3.ZERO, paint))
	if house:
		var home := Prop.create(house, house_size, paint)
		add_child(home)
		home.position.z = house_distance
	for part: MeshInstance3D in _view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 150.0


func _physics_process(delta: float) -> void:
	_pause = maxf(_pause - delta, 0.0)
	_speech_time -= delta
	if _speech_time <= 0.0:
		speech = ""
	var guest := _nearest_guest()
	_view.gesture = &"" if guest == null else (&"talk" if speech else &"wave")
	if guest and _pause == 0.0:
		_pause = GREET_PAUSE
		say(greetings[randi() % greetings.size()])


func say(text: String) -> void:
	speech = text
	_speech_time = 1.6 + text.length() * 0.065


func speech_point() -> Vector3:
	return global_position + Vector3.UP * 2.35 * look.height


## Wręcza prezent powitalny; zwraca czar albo null, gdy gracz już go zna.
func welcome(bag: Backpack) -> Spell:
	if gift == null or bag.knows(gift):
		return null
	bag.learn(gift)
	say("To prezent dla ciebie: czar „%s”!" % gift.title)
	return gift


func sell_to(bag: Backpack, item: Item) -> bool:
	if not bag.buy(item):
		return false
	say(thanks[randi() % thanks.size()])
	return true


static func keeps_peace_at(tree: SceneTree, point: Vector3) -> bool:
	for merchant: Merchant in tree.get_nodes_in_group("merchant"):
		if merchant.global_position.distance_to(point) < PEACE:
			return true
	return false


func _nearest_guest() -> Rider:
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.mount == null and rider.global_position.distance_to(global_position) < HEARING:
			return rider
	return null
