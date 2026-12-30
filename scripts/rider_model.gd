class_name RiderModel
extends Node3D
## Porusza rękami, nogami i peleryną jeźdźca. Nie wpływa na ruch postaci.

const ARM_OUT := 0.9  # w modelu ręce są odchylone w bok; to samo co ARM_OUT w generate_rider.py
const SADDLE_HIP := 0.84  # na tej wysokości siodło spodziewa się bioder
const NEAR := 45.0  # do tylu metrów od gracza ruch jest w pełni płynny
const SLOW := 3  # dalej postać rusza się co tyle klatek
const LOOK_AROUND := 15  # co tyle klatek sprawdza, jak daleko jest gracz
const SIDES: Dictionary[StringName, float] = {&"R": 1.0, &"L": -1.0}

var speed: float = 0.0
var airborne: bool = false
var sitting: bool = false
## Leży po trafieniu.
var fallen: bool = false
## Gest rąk: wave, talk, hula, cheer, steer, swing albo pusty.
var gesture: StringName = &""
## Cios bronią: od 0 (broń w górze) do 1 (po uderzeniu); -1, gdy nikt nie uderza.
var strike: float = -1.0
## Lewa ręka trzyma przed sobą pochodnię.
var holds_light: bool = false
## Faza ruchu wioseł albo INF, gdy nie wiosłuje.
var stroke: float = INF
var swimming: bool = false
## Trzyma się oburącz uchwytu nad głową.
var hanging: bool = false

## Co ile klatek postać się rusza; zero, gdy nikt jej nie widzi.
var rhythm: int = 1

var _step: float = 0.0
var _time: float = 0.0
var _rig: ModelRig
var _angles: Dictionary[StringName, Vector3] = {}
## Kostur lub włócznia: prawa ręka trzyma je pionowo.
var _holds_upright: bool = false
var _frame: int = randi() % LOOK_AROUND  # żeby wszyscy nie liczyli w tej samej klatce
var _waiting: float = 0.0  # czas od ostatniego ruchu

@onready var _root: Node3D = $Rider


func _ready() -> void:
	_rig = ModelRig.new(self)
	_holds_upright = _rig.has(&"Upright")
	_time = randf() * 10.0  # żeby stojący obok siebie nie oddychali równo


## Miejsce na przedmiot, które rusza się razem z kością, np. &"Head".
func place(bone: StringName) -> Node3D:
	return _rig.place(bone)


## O ile podnieść postać na siodle, żeby jej biodra były tam, gdzie u człowieka.
func seat_lift() -> float:
	var skeleton := _rig.skeleton
	var hips := skeleton.get_bone_rest(skeleton.find_bone(&"Hips")).origin.y
	return SADDLE_HIP - hips * scale.y


func _process(delta: float) -> void:
	_frame += 1
	if _frame % LOOK_AROUND == 0:
		rhythm = _wanted_rhythm()
	_waiting += delta
	if rhythm == 0 or _frame % rhythm != 0:
		return
	_move(_waiting)
	_waiting = 0.0


func _wanted_rhythm() -> int:
	var gap := INF
	for rider: Node3D in get_tree().get_nodes_in_group("rider"):
		gap = minf(gap, rider.global_position.distance_to(global_position))
	if gap == INF or gap < NEAR:  # bez graczy (np. w menu) też się rusza
		return 1
	return SLOW if gap < FarBody.FAR + 10.0 else 0


func _move(delta: float) -> void:
	_time += delta
	_step += delta * (3.0 + speed * 1.15) if speed > 0.2 else 0.0
	var stride := clampf(speed / 6.0, 0.0, 1.0)
	var ease_out := 1.0 - exp(-14.0 * delta)
	for letter: StringName in SIDES:
		var side := SIDES[letter]
		var thigh := Vector3.ZERO
		var shin := 0.0
		var arm := Vector3(0.0, 0.0, side * 0.1)
		var forearm := Vector3(0.22 + sin(_time * 1.4) * 0.03, 0.0, 0.0)
		if sitting:
			thigh = Vector3(1.15, 0.0, side * 0.62)
			shin = -1.2
			arm = Vector3(0.6, 0.0, side * 0.08)
			forearm = Vector3(0.65, 0.0, -side * 0.15)
			if stroke != INF:  # ręce idą za rękojeściami wioseł
				arm = Vector3(0.85 - cos(stroke) * 0.4, 0.0, side * 0.05)
				forearm = Vector3(0.75 + cos(stroke) * 0.5, 0.0, 0.0)
		elif swimming:  # żabka
			var pull := sin(_time * 3.2)
			arm = Vector3(1.25 + pull * 0.35, 0.0, side * (0.45 + pull * 0.45))
			forearm = Vector3(0.3 - pull * 0.25, 0.0, 0.0)
			thigh.x = -0.5 + pull * 0.35 * side
			shin = -0.5
		elif hanging:
			thigh.x = 0.35 + sin(_time * 2.2 + side) * 0.12
			shin = -0.6
			arm = Vector3(3.0, 0.0, side * 0.12)
			forearm = Vector3(0.1, 0.0, 0.0)
		elif airborne:
			thigh.x = 0.7 if side > 0.0 else -0.25
			shin = -0.9
			arm = Vector3(-0.3, 0.0, side * 1.0)
			forearm.x = 0.45
		else:
			var swing := sin(_step) * side
			thigh.x = swing * 0.85 * stride
			shin = -maxf(-cos(_step) * side, 0.0) * 1.1 * stride
			arm.x = -swing * 0.8 * stride
			forearm.x += (0.75 - swing * 0.35) * stride
		if gesture != &"" and not sitting:
			arm = _gesture_arm(side, arm)
			forearm = _gesture_forearm(side, forearm)
		if gesture == &"steer":  # obie ręce na kole sterowym
			arm = Vector3(0.95 + sin(_time * 0.7) * side * 0.12, 0.0, -side * 0.05)
			forearm = Vector3(0.45, 0.0, 0.0)
		if _holds_upright and side > 0.0 and gesture != &"swing":
			arm = Vector3(0.12 + arm.x * 0.25, 0.0, 0.16)
			forearm = Vector3(PI / 2 - arm.x, 0.0, 0.0)
		if holds_light and side < 0.0 and not fallen:
			arm = Vector3(0.45 + arm.x * 0.15, 0.0, -0.3)
			forearm = Vector3(PI / 2 - arm.x, 0.0, 0.0)
		var quick := ease_out
		if strike >= 0.0 and side > 0.0:
			# Najpierw zamach nad głowę, potem szybkie cięcie w dół i na ukos.
			var cut := smoothstep(0.3, 0.75, strike)
			arm = Vector3(lerpf(2.75, 0.35, cut), 0.0, lerpf(0.35, -0.35, cut))
			forearm = Vector3(lerpf(0.9, 0.15, cut), 0.0, 0.0)
			quick = 1.0 - exp(-32.0 * delta)
		_blend("Thigh" + letter, thigh, ease_out)
		_blend("Shin" + letter, Vector3(shin, 0.0, 0.0), ease_out)
		_blend("Arm" + letter, arm, quick, side * ARM_OUT)
		_blend("Forearm" + letter, forearm, quick, side * ARM_OUT)
	var hips := sin(_time * 5.0) * 0.16 if gesture == &"hula" else 0.0
	var lean := -0.16 * stride if not sitting else -0.12
	var twist := sin(_step) * 0.13 * stride if not sitting else 0.0
	lean += sin(_time * 1.4) * 0.012
	if swimming:
		lean = -0.55
	elif stroke != INF:
		lean = -0.2 + cos(stroke) * 0.2
	if strike >= 0.0:
		lean += lerpf(0.12, -0.28, smoothstep(0.3, 0.75, strike))
		twist += lerpf(-0.3, 0.35, smoothstep(0.3, 0.75, strike))
	_blend(&"Torso", Vector3(lean, twist, hips), ease_out)
	var look := sin(_time * 0.37) * sin(_time * 0.23) * 0.25 * (1.0 - stride)
	_blend(&"Head", Vector3(-lean * 0.8, look - twist * 0.8, -hips * 0.6), ease_out)
	var wind := 0.75 if sitting or airborne else stride * 0.6
	_blend(&"Cape", Vector3(-wind + sin(_time * 5.0) * 0.06, 0.0, 0.0), ease_out)
	_root.position.y = absf(sin(_step)) * 0.05 * stride + (0.18 if fallen else 0.0)
	_root.rotation.x = lerp_angle(
		_root.rotation.x, PI / 2 if fallen else 0.0, 1.0 - exp(-9.0 * delta)
	)


## Obrót ramienia dla gestu; side to 1 dla prawej i -1 dla lewej.
func _gesture_arm(side: float, resting: Vector3) -> Vector3:
	match gesture:
		&"wave":
			return Vector3(0.0, 0.0, side * 1.9) if side == _waving_side() else resting
		&"hula":
			var flow := sin(_time * 2.5)
			return Vector3(0.5 + sin(_time * 5.0 + side) * 0.2, 0.0, side * 1.1 + flow * 0.35)
		&"talk":
			return Vector3(0.35 + sin(_time * 3.0 + side * 1.3) * 0.15, 0.0, side * 0.25)
		&"cheer":
			return Vector3(0.2, 0.0, side * (2.2 + sin(_time * 8.0 + side) * 0.25))
		&"swing":
			return (
				Vector3(2.7 - fposmod(_time * 5.0, 1.0) * 1.6, 0.0, 0.1) if side > 0.0 else resting
			)
	return resting


func _gesture_forearm(side: float, resting: Vector3) -> Vector3:
	match gesture:
		&"wave":
			var sway := 0.7 + sin(_time * 9.0) * 0.4
			return Vector3(0.1, 0.0, side * sway) if side == _waving_side() else resting
		&"hula":
			return Vector3(0.15, 0.0, side * 0.25 + sin(_time * 2.5 - 0.8) * 0.4)
		&"talk":
			return Vector3(1.15 + sin(_time * 4.0 + side) * 0.3, 0.0, -side * 0.1)
		&"cheer":
			return Vector3(0.1, 0.0, side * (0.35 + sin(_time * 8.0 + side - 0.7) * 0.25))
		&"swing":
			return Vector3(0.35, 0.0, 0.0) if side > 0.0 else resting
	return resting


## Macha prawą ręką, chyba że coś w niej trzyma.
func _waving_side() -> float:
	return -1.0 if _holds_upright else 1.0


## built_out: o ile kończyna jest w modelu odchylona w bok od pionu.
func _blend(bone: StringName, target: Vector3, weight: float, built_out := 0.0) -> void:
	if not _rig.has(bone):
		return
	var angle: Vector3 = _angles.get(bone, Vector3.ZERO)
	angle = angle.lerp(target, weight)
	_angles[bone] = angle
	var turn := Quaternion.from_euler(angle)
	if built_out:
		var out := Quaternion(Vector3.BACK, built_out)
		turn = turn * out.inverse()
		if bone.begins_with("Forearm"):
			turn = out * turn
	_rig.turn(bone, turn)
