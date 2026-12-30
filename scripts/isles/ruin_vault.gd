class_name RuinVault
extends Node3D
## Skarbiec w kształcie pąka. Po rozwiązaniu zagadki kamienne płatki rozchylają się
## i odsłaniają skrzynię.


## Skrzynia ze skarbem dla obu graczy; działa bez lochu i bez walki.
class VaultChest:
	extends Chest

	var vault: RuinVault

	func prompt_for(_rider: Rider) -> String:
		return "otwórz skarbiec" if vault.is_open and not is_open else ""

	func _give() -> void:
		vault.looted.emit()


signal looted

const DAIS: PackedScene = preload("res://assets/models/ruin_dais.glb")
const PETAL: PackedScene = preload("res://assets/models/ruin_petal.glb")
const PETALS := 5
const HINGE := 1.75  # odległość zawiasu od środka
const FLOOR := 0.3
const OPEN_ANGLE := 1.75
const OPEN_TIME := 3.0

var is_open: bool = false
var chest := VaultChest.new()

var _hinges: Array[Node3D] = []
var _part: float = 0.0
var _shell := CollisionShape3D.new()


func _ready() -> void:
	add_child(Prop.view_of(DAIS, Color.WHITE))
	var body := StaticBody3D.new()
	var base := CollisionShape3D.new()
	var round_base := CylinderShape3D.new()
	round_base.radius = 2.6
	round_base.height = FLOOR
	base.shape = round_base
	base.position.y = FLOOR / 2
	body.add_child(base)
	var bud := CylinderShape3D.new()
	bud.radius = HINGE + 0.2
	bud.height = 3.0
	_shell.shape = bud
	_shell.position.y = 1.5
	body.add_child(_shell)
	add_child(body)
	for i in PETALS:
		var turn := Node3D.new()
		turn.rotation.y = i * TAU / PETALS
		var hinge := Node3D.new()
		hinge.position = Vector3(0, FLOOR, -HINGE)
		hinge.add_child(Prop.view_of(PETAL, Color.WHITE))
		turn.add_child(hinge)
		add_child(turn)
		_hinges.append(hinge)
	chest.vault = self
	chest.position.y = FLOOR
	chest.reach = 3.2
	add_child(chest)
	chest.visible = false


func _process(delta: float) -> void:
	_part = move_toward(_part, 1.0 if is_open else 0.0, delta / OPEN_TIME)
	for hinge in _hinges:
		hinge.rotation.x = -smoothstep(0.0, 1.0, _part) * OPEN_ANGLE


## at_once: przy wczytaniu gry, bez dźwięku i czekania.
func open(at_once: bool = false) -> void:
	is_open = true
	chest.visible = true
	_shell.set_deferred(&"disabled", true)
	if at_once:
		_part = 1.0
	else:
		Sounds.play_on(self, &"stone_door", 80.0, 0.0)
