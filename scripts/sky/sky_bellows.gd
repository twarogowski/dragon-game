class_name SkyBellows
extends Usable
## Miech pod palnikiem balonu. Zgasły palnik rozpala ogień smoka albo trzy dmuchnięcia miechem.

const PUMPS := 3
const PAUSE := 0.55
const FIRE_TIME := 0.8  # tyle sekund smok musi ziać

var deck_id: StringName
var is_lit: bool = true

var _plight: SkyPlight
var _balloon: SkyBalloon
var _pumps: int = 0
var _pause: float = 0.0
var _heat: float = 0.0
var _heated_now: bool = false
var _wrong_pause: float = 0.0
var _bag: Node3D


func _init(plight: SkyPlight, balloon: SkyBalloon, deck: StringName) -> void:
	_plight = plight
	_balloon = balloon
	deck_id = deck
	reach = 2.8
	add_to_group("power_target")


func _ready() -> void:
	var wood := PlankMesh.new("bellows " + deck_id)
	for x: float in [-0.45, 0.45]:
		wood.beam(&"timber", Vector3(x, -0.2, 0), Vector3(x, 1.0, 0), 0.14, 0.14)
	wood.box(&"timber", Vector3(0, 0.42, 0), Basis.from_scale(Vector3(1.1, 0.1, 0.8)))
	# Przewód biegnie od miecha aż do palnika.
	var burner := to_local(_balloon.burner())
	wood.rope(Vector3(0, 0.45, 0.4), burner, 0.6, 0.12, 6)
	add_child(SkyCarrier.paint(wood, 280.0))
	var bag := PlankMesh.new("bag")
	bag.box(&"canvas", Vector3(0, 0.25, 0), Basis.from_scale(Vector3(0.8, 0.5, 0.6)))
	bag.box(&"timber", Vector3(0, 0.53, 0), Basis.from_scale(Vector3(0.95, 0.08, 0.75)))
	bag.beam(&"timber", Vector3(0, 0.55, 0), Vector3(0, 0.75, -0.9), 0.09, 0.09)
	_bag = SkyCarrier.paint(bag, 140.0)
	_bag.position.y = 0.46
	add_child(_bag)


func _physics_process(delta: float) -> void:
	_pause = maxf(_pause - delta, 0.0)
	_wrong_pause = maxf(_wrong_pause - delta, 0.0)
	_bag.scale.y = lerpf(1.0, 0.3, sin(_pause / PAUSE * PI))
	if not is_lit:
		_heat = _heat + delta if _heated_now else maxf(_heat - delta, 0.0)
		if _heat >= FIRE_TIME:
			_ignite()
	_heated_now = false


func prompt_for(_rider: Rider) -> String:
	if is_lit:
		return ""
	return "dmuchaj miechem  %s%s" % ["●".repeat(_pumps), "○".repeat(PUMPS - _pumps)]


func use(_rider: Rider) -> void:
	if is_lit or _pause > 0.0:
		return
	_pause = PAUSE
	_pumps += 1
	Sounds.play_on(self, &"gust", 45.0, -4.0)
	if _pumps >= PUMPS:
		_ignite()


func power_point() -> Vector3:
	return _balloon.burner()


func power_radius() -> float:
	return 3.5


func receive_power(id: StringName, _from: Dragon = null) -> void:
	if is_lit:
		return
	if id == &"fire":
		_heated_now = true
	elif _wrong_pause == 0.0:
		_wrong_pause = 4.0
		_plight.tell("Palnik rozpali tylko ogień albo miech!", 2.5)


func go_out(delay: float) -> void:
	is_lit = false
	_pumps = 0
	_heat = 0.0
	await get_tree().create_timer(delay, false).timeout
	if not is_lit:
		_balloon.is_lit = false
		Sounds.play_on(self, &"sizzle", 70.0)


## Bez dźwięków i nagród, po wczytaniu gry.
func set_lit(value: bool) -> void:
	is_lit = value
	_pumps = 0
	_balloon.is_lit = value


func celebrate() -> void:
	Portal.launch_fireworks(_balloon)


func _ignite() -> void:
	set_lit(true)
	Sounds.play_on(self, &"ignite", 120.0)
	_plight.on_relit()
