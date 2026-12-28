class_name DragonModel
extends Node3D
## Porusza częściami modelu: skrzydłami, ogonem, szczęką i łapami. Nie wpływa na lot.

## Skrzydła ruszają w dół; power mówi, jak mocny to zamach, od 0 do 1.
signal flapped(power: float)

var flying: bool = false
## -1 nurkuje, 0 szybuje, 1 mocno się wznosi.
var effort: float = 0.0
var walk_speed: float = 0.0
var turn: float = 0.0
var roaring: bool = false

var _time: float = 0.0
var _flap: float = 0.0
var _step: float = 0.0
var _open: float = 0.0  # 0 skrzydła złożone, 1 rozłożone
var _jaw: float = 0.0
var _nod: float = 0.0

@onready var _body: Node3D = $Dragon
@onready var _head: Node3D = $Dragon/Head
@onready var _jaw_node: Node3D = $Dragon/Head/Jaw
@onready var _tail: Array[Node3D] = [$Dragon/Tail1, $Dragon/Tail1/Tail2, $Dragon/Tail1/Tail2/Tail3]


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if flying else 0.0, delta * 3.0)
	_jaw = move_toward(_jaw, 1.0 if roaring else 0.0, delta * 7.0)
	var beats := floori((_flap - PI / 2) / TAU)
	_flap += delta * lerpf(3.2, 9.5, clampf(effort, 0.0, 1.0))
	if flying and floori((_flap - PI / 2) / TAU) > beats:
		flapped.emit(0.45 + 0.55 * clampf(effort, -0.7, 1.0))
	_step += delta * walk_speed * 1.7
	_move_wings()
	_move_legs()

	var sway := 0.16 if flying else 0.1
	for i in _tail.size():
		_tail[i].rotation.y = sin(_time * 2.1 - i * 0.9) * sway - turn * 0.2
		_tail[i].rotation.x = (
			sin(_time * 1.6 - i * 0.8) * 0.07 + (0.0 if flying else 0.07 - i * 0.1)
		)
	_jaw_node.rotation.x = -_jaw * 0.55
	_nod = move_toward(_nod, 0.0, delta)
	var bow := sin(_nod * 9.0) * 0.3 * minf(_nod, 1.0)
	_head.rotation = Vector3(sin(_time * 1.3) * 0.04 + _jaw * 0.12 + bow, -turn * 0.35, 0.0)
	var bob := -sin(_flap) * 0.13 * (0.4 + maxf(effort, 0.0)) if flying else 0.0
	_body.position.y = lerpf(_body.position.y, bob, 1.0 - exp(-10.0 * delta))


## Smok kiwa głową, np. gdy zje rybę.
func nod() -> void:
	_nod = 1.4


func _move_wings() -> void:
	var power := lerpf(0.26, 0.72, clampf(effort, 0.0, 1.0)) * (1.0 - 0.8 * maxf(-effort, 0.0))
	var up := sin(_flap) * power + 0.12
	var bend := sin(_flap - 0.9) * power * 0.75 - 0.08
	var sweep := 0.55 * maxf(-effort, 0.0)  # w nurkowaniu skrzydła idą do tyłu
	for side in [1.0, -1.0]:
		var letter := "R" if side > 0.0 else "L"
		var wing: Node3D = _body.get_node("Wing" + letter)
		var hand: Node3D = wing.get_node("Hand" + letter)
		var open := smoothstep(0.0, 1.0, _open)
		wing.rotation = Vector3(0.0, -side * lerpf(0.95, sweep, open), side * lerpf(0.5, up, open))
		var hand_sweep := lerpf(0.75, sweep * 0.6, open)
		hand.rotation = Vector3(0.0, -side * hand_sweep, side * lerpf(-0.45, bend, open))


func _move_legs() -> void:
	var tuck := smoothstep(0.0, 1.0, _open)
	for leg in ["LegFrontR", "LegBackL", "LegFrontL", "LegBackR"]:
		var phase := 0.0 if leg in ["LegFrontR", "LegBackL"] else PI
		var swing := sin(_step + phase) * 0.45 * clampf(absf(walk_speed) / 3.0, 0.0, 1.0)
		var node: Node3D = _body.get_node(leg)
		node.rotation.x = lerpf(swing, -1.15, tuck)
