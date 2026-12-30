class_name SkyMayor
extends Usable
## Burmistrz powietrznego miasta: prosi o pomoc przy palnikach.

const MODEL: PackedScene = preload("res://assets/models/sailor.glb")
const LOOK: RiderLook = preload("res://resources/people/sailor_mayor.tres")
const HAT: Item = preload("res://resources/items/hat_captain.tres")
const HEARING := 11.0
const GREET_PAUSE := 30.0
const HELLO: Array[String] = [
	"Hej, gościu! Dobrze, że jesteś. Mamy kłopot z palnikami!",
	"Szybciej, miasto opada!",
	"Ahoj, bohaterowie przestworzy!"
]
const TALK: Array[String] = [
	"Palniki gasną jeden po drugim! Bez ognia miasto opadnie. Rozpalcie je, proszę!",
	"Pod każdym balonem stoi miech: dmuchnij trzy razy. Smok ogniem zrobi to z powietrza!",
	"Dzięki wam znów widzę wszystkie wyspy z góry. Kosze i liny są zawsze do waszej dyspozycji!"
]

var speech: String = ""

var _plight: SkyPlight
var _view: RiderModel
var _speech_time: float = 0.0
var _pause: float = 0.0


func _init(plight: SkyPlight) -> void:
	_plight = plight
	reach = 3.4
	add_to_group("speaker")


func _ready() -> void:
	var person: Node3D = MODEL.instantiate()
	person.set_script(preload("res://scripts/rider_model.gd"))
	_view = person as RiderModel
	add_child(_view)
	LOOK.apply_to(_view)
	for part: MeshInstance3D in _view.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 150.0
	_view.place(&"Head").add_child(Prop.view_of(HAT.model, HAT.color))


func _physics_process(delta: float) -> void:
	_pause = maxf(_pause - delta, 0.0)
	_speech_time -= delta
	if _speech_time <= 0.0:
		speech = ""
	var is_near := get_tree().get_nodes_in_group("rider").any(
		func(rider: Rider) -> bool:
			return (
				rider.playing
				and rider.mount == null
				and rider.global_position.distance_to(global_position) < HEARING
			)
	)
	_view.gesture = &"talk" if speech else (&"wave" if is_near else &"")
	if is_near and _pause == 0.0:
		_say(HELLO[_plight.mood])


func prompt_for(_rider: Rider) -> String:
	return "porozmawiaj z burmistrzem"


func use(_rider: Rider) -> void:
	_say(TALK[_plight.mood])
	_plight.begin()


func speech_point() -> Vector3:
	return global_position + Vector3.UP * 2.5 * LOOK.height


func _say(text: String) -> void:
	_pause = GREET_PAUSE
	speech = text
	_speech_time = 2.0 + text.length() * 0.065
