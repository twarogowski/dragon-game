class_name Spikes
extends Node3D
## Płyta z kolcami, które co chwilę się wysuwają. Najpierw widać same czubki: to ostrzeżenie.

const PLATE: PackedScene = preload("res://assets/models/spikeplate.glb")
const MODEL: PackedScene = preload("res://assets/models/spikes.glb")
const CALM := 2.0
const WARNING := 0.7
const UP := 0.9
const CYCLE := CALM + WARNING + UP
const HALF := 1.0
const HIDDEN := -1.0
const TIPS := -0.8

## Przesunięcie w czasie, żeby sąsiednie płyty nie wysuwały się razem.
@export_range(0, 3.6) var delay: float = 0.0

## Nieprzezroczysty kolor zamienia kolce w słup ognia albo gazu.
var jet_color := Color.TRANSPARENT

var _time: float = 0.0
var _jet: MeshInstance3D
var _view: Node3D
var _hurt: Array[Node3D] = []


func _ready() -> void:
	_time = -delay
	for scene: PackedScene in [PLATE, MODEL]:
		_view = scene.instantiate()
		Prop.paint_model(_view, Color("4b4853"))
		add_child(_view)
	_view.position.y = HIDDEN
	if jet_color.a > 0.0:
		_view.visible = false
		_jet = WallTorch.make_flame(jet_color, 3.4)
		_jet.position.y = 1.4
		add_child(_jet)


func is_up() -> bool:
	return fposmod(_time, CYCLE) > CALM + WARNING


func _physics_process(delta: float) -> void:
	var was_up := is_up()
	_time += delta
	var now := fposmod(_time, CYCLE)
	var goal := HIDDEN
	if is_up():
		goal = 0.0
	elif now > CALM:
		goal = TIPS
	_view.position.y = move_toward(_view.position.y, goal, (12.0 if is_up() else 3.0) * delta)
	if _jet:
		# Mały płomyk ostrzega, a potem bucha cały słup.
		var tall := remap(_view.position.y, HIDDEN, 0.0, 0.0, 1.0)
		_jet.visible = tall > 0.01
		_jet.scale = Vector3.ONE * maxf(tall, 0.01)
		_jet.position.y = 1.4 * tall
	if not is_up():
		_hurt.clear()
		return
	if not was_up:
		Sounds.play_on(self, &"ignite" if _jet else &"whoosh", 14.0, -12.0)
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if rider.fighter.active and _catches(rider):
			rider.fighter.take_hit(global_position)
	for monster: Monster in get_tree().get_nodes_in_group("monster"):
		if _catches(monster) and not monster.kind.is_boss:
			_hurt.append(monster)
			monster.take_hit(1.0)


func _catches(body: Node3D) -> bool:
	var way := global_transform.affine_inverse() * body.global_position
	return absf(way.x) < HALF and absf(way.z) < HALF and absf(way.y) < 0.8 and body not in _hurt
