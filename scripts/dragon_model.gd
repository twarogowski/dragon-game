class_name DragonModel
extends Node3D
## Porusza częściami modelu: skrzydłami, ogonem, szczęką i łapami. Nie wpływa na lot.

## Skrzydła ruszają w dół; power mówi, jak mocny to zamach, od 0 do 1.
signal flapped(power: float)

const TAIL_BONES := 5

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
@onready var _rig := ModelRig.new(self)


## Miejsce na przedmiot, które rusza się razem z kością, np. &"Head".
func place(bone: StringName) -> Node3D:
	return _rig.place(bone)


func resize_head(size: float) -> void:
	_rig.resize(&"Head", size)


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

	var sway := 0.11 if flying else 0.07
	for i in TAIL_BONES:
		var side := sin(_time * 2.1 - i * 0.6) * sway - turn * 0.13
		var lift := sin(_time * 1.6 - i * 0.5) * 0.045 + (0.0 if flying else 0.07 - i * 0.05)
		_turn("Tail%d" % (i + 1), Vector3(lift, side, 0.0))
	_turn(&"Jaw", Vector3(-_jaw * 0.55, 0.0, 0.0))
	_nod = move_toward(_nod, 0.0, delta)
	var bow := sin(_nod * 9.0) * 0.3 * minf(_nod, 1.0)
	_turn(&"Head", Vector3(sin(_time * 1.3) * 0.04 + _jaw * 0.12 + bow, -turn * 0.35, 0.0))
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
		var open := smoothstep(0.0, 1.0, _open)
		var wing_sweep := lerpf(0.95, sweep, open)
		_turn("Wing" + letter, Vector3(0.0, -side * wing_sweep, side * lerpf(0.5, up, open)))
		var hand_sweep := lerpf(0.75, sweep * 0.6, open)
		_turn("Hand" + letter, Vector3(0.0, -side * hand_sweep, side * lerpf(-0.45, bend, open)))


func _move_legs() -> void:
	var tuck := smoothstep(0.0, 1.0, _open)
	var pace := clampf(absf(walk_speed) / 3.0, 0.0, 1.0)
	for leg: String in ["FrontR", "BackL", "FrontL", "BackR"]:
		var phase := 0.0 if leg in ["FrontR", "BackL"] else PI
		var swing := sin(_step + phase) * 0.42 * pace
		# Łapa zgina się, gdy idzie do przodu: przednia do tyłu, tylna pod brzuch.
		var bend := maxf(cos(_step + phase), 0.0) * 0.55 * pace
		_turn("Leg" + leg, Vector3(lerpf(swing + bend * 0.3, -1.0, tuck), 0.0, 0.0))
		_turn("Shin" + leg, Vector3(lerpf(-bend, -0.35, tuck), 0.0, 0.0))


func _turn(bone: StringName, angle: Vector3) -> void:
	_rig.turn(bone, Quaternion.from_euler(angle))
