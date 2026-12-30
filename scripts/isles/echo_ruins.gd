class_name EchoRuins
extends SkyRuins
## Ruiny z zagadką na pamięć: kryształy grają melodię światła, a gracze mają ją powtórzyć.
## Każda runda jest o jeden kryształ dłuższa. Po pierwszej budzą się strażnicy.

enum Phase { IDLE, SHOW, REPEAT }

const ROUNDS: Array[int] = [2, 3, 4]
const NOTE_TIME := 0.8
const FLASH := 0.55
const PATIENCE := 10.0  # po tylu sekundach bez dotknięcia melodia gra jeszcze raz
const PITCHES: Array[float] = [0.75, 0.94, 1.12, 1.5]

var phase := Phase.IDLE
## Znaki kryształów po kolei; w danej rundzie gra tylko początek.
var tune: Array[int] = []

var _round: int = 0
var _note: int = 0
var _clock: float = 0.0


func _init(new_isle: SkyIsle) -> void:
	super(new_isle)
	while tune.size() < ROUNDS[-1]:
		var next := randi() % 4
		if tune.is_empty() or tune[-1] != next:
			tune.append(next)


func _physics_process(delta: float) -> void:
	super(delta)
	if phase == Phase.IDLE or is_fighting:
		return
	_clock -= delta
	if _clock > 0.0:
		return
	if phase == Phase.REPEAT:
		if _riders().any(func(rider: Rider) -> bool: return _gap(rider) < NEAR):
			_play(0.0)
		else:
			phase = Phase.IDLE
	elif _note < ROUNDS[_round]:
		_sound(crystal_of(tune[_note]))
		_note += 1
		_clock = NOTE_TIME
	else:
		phase = Phase.REPEAT
		_note = 0
		_clock = PATIENCE


func light(crystal: RuinCrystal) -> void:
	if is_solved or is_fighting or phase == Phase.SHOW:
		return
	if phase == Phase.IDLE:
		_play(0.4)
		return
	_clock = PATIENCE
	_sound(crystal)
	if crystal.sign_id != tune[_note]:
		Sounds.play_on(crystal, &"land", 40.0, 0.0)
		_tell_all("Prawie! Posłuchaj jeszcze raz.", 2.5)
		_play(1.6)
		return
	_note += 1
	if _note < ROUNDS[_round]:
		return
	_round += 1
	if _round == ROUNDS.size():
		phase = Phase.IDLE
		_solve()
		for one in crystals:
			one.is_lit = true
	elif not are_guards_beaten:
		_wake_guards()
	else:
		_tell_all("Dobrze! Teraz dłuższa melodia.", 2.5)
		_play(1.8)


func prompt(_crystal: RuinCrystal) -> String:
	match phase:
		Phase.IDLE:
			return "obudź melodię kryształów"
		Phase.SHOW:
			return "Patrz i słuchaj…"
	return "zagraj ten kryształ  (%d z %d)" % [_note + 1, ROUNDS[_round]]


func may_touch() -> bool:
	return super() and phase != Phase.SHOW


func crystal_of(sign_id: int) -> RuinCrystal:
	return crystals.filter(func(one: RuinCrystal) -> bool: return one.sign_id == sign_id)[0]


func _play(delay: float) -> void:
	phase = Phase.SHOW
	_note = 0
	_clock = delay


func _sound(crystal: RuinCrystal) -> void:
	crystal.flash(FLASH)
	var player := Sounds.play_on(crystal, &"ring", 70.0, 0.0)
	if player:
		player.pitch_scale = PITCHES[crystal.sign_id]


func _advice() -> String:
	return "Dotknij kryształu, zapamiętaj melodię świateł i zagraj ją tak samo."


func _after_fight() -> void:
	_tell_all("Strażnicy pokonani! Posłuchaj, kryształy grają dalej.", 4.0)
	_play(3.0)


func _darken() -> void:
	super()
	phase = Phase.IDLE
	_round = 0


## Tu nie ma kamieni z podpowiedzią, bo wszystko pokazują same kryształy.
func _add_clue(_index: int, _angle: float) -> void:
	pass
