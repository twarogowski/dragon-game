class_name Angler
extends Node3D
## Wędkowanie ze stojącej łódki: zarzuć, poczekaj, aż spławik zanurkuje, i ciągnij.

signal caught(text: String)

enum Mood { IDLE, WAIT, BITE }

const ROD: PackedScene = preload("res://assets/models/rod.glb")
const BOBBER: PackedScene = preload("res://assets/models/bobber.glb")
const CALM := 1.0  # szybciej płynąca łódka zrywa żyłkę
const WAIT := Vector2(3.0, 8.0)
const BITE := 1.4  # tyle sekund jest na zacięcie
const CAST := 0.7  # tyle leci spławik
const FAR := Vector3(3.6, 0.0, -4.8)
const TIP := Vector3(0, 0, -2.3)
const XP := 5

var mood := Mood.IDLE

var _rider: Rider
var _left: float = 0.0
var _time: float = 0.0
var _rod: Node3D
var _bobber: Node3D
var _line := MeshInstance3D.new()


func _init(rider: Rider) -> void:
	_rider = rider


func _ready() -> void:
	_rod = Prop.view_of(ROD, Color.WHITE)
	add_child(_rod)
	_bobber = Prop.view_of(BOBBER, Color("e0332a"))
	_bobber.top_level = true
	_bobber.scale = Vector3.ONE * 1.4
	add_child(_bobber)
	var thread := BoxMesh.new()
	thread.size = Vector3(0.012, 0.012, 1.0)
	thread.material = SpellWave.glow(Color("f4f4ff"), 0.7)
	_line.mesh = thread
	_line.top_level = true
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	visible = false


func is_fishing() -> bool:
	return mood != Mood.IDLE


## Czy można teraz zarzucić wędkę.
func can_cast() -> bool:
	return not is_fishing() and _is_afloat() and _is_calm()


## Z latającej łódki się nie łowi, bo tym samym klawiszem strzela działko.
func _is_afloat() -> bool:
	return _rider.sailor.boat != null and _rider.sailor.boat is not SkyBoat


func _physics_process(delta: float) -> void:
	if is_fishing() and (_rider.sailor.boat == null or not _is_calm()):
		stop()
	if _rider.sailor.boat == null:
		return
	var is_pressed := not _rider.resting and _rider.controls.just_pressed(&"fire")
	if is_fishing():
		_wait(delta)
		if is_pressed and _time > CAST:
			pull()
	elif is_pressed and can_cast():
		cast()


func _process(_delta: float) -> void:
	if not is_fishing() or _rider.sailor.boat == null:
		return
	# Sternik łowi po prawej burcie, a pasażer po lewej.
	var side := 1.0 if _rider.sailor.boat.crew[0] == _rider else -1.0
	var bend := 0.35 if mood == Mood.BITE else 0.0
	_rod.position = Vector3(side * 0.18, 0.95, -0.45)
	_rod.rotation = Vector3(0.75 - bend, -side * 0.6, 0)
	var tip := _rod.to_global(TIP)
	var spot := _rider.global_transform * (FAR * Vector3(side, 1, 1))
	spot.y = Sea.of(get_tree()).height(spot) + sin(_time * 2.2) * 0.04
	if mood == Mood.BITE:
		spot.y -= 0.28 + sin(_time * 22.0) * 0.1
	var way := minf(_time / CAST, 1.0)
	_bobber.global_position = tip.lerp(spot, way) + Vector3.UP * 6.0 * way * (1.0 - way)
	var gap := _bobber.global_position - tip
	if gap.length() > 0.05:
		var length := gap.length()
		var up := Vector3.UP if absf(gap.normalized().y) < 0.98 else Vector3.RIGHT
		_line.global_transform = Transform3D(
			Basis.looking_at(gap, up).scaled_local(Vector3(1, 1, length)), tip + gap / 2.0
		)


func cast() -> void:
	mood = Mood.WAIT
	_time = 0.0
	_left = randf_range(WAIT.x, WAIT.y)
	visible = true
	Sounds.play_on(self, &"whoosh", 30.0, -8.0)


## Zacina. Za wcześnie: wędka wraca pusta.
func pull() -> void:
	var is_bite := mood == Mood.BITE
	stop()
	if is_bite:
		_land(randf())
	else:
		caught.emit("Za wcześnie! Poczekaj, aż spławik zanurkuje.")


func stop() -> void:
	mood = Mood.IDLE
	visible = false


func _wait(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left > 0.0:
		return
	if mood == Mood.WAIT:
		mood = Mood.BITE
		_left = BITE
		Sounds.play_on(self, &"fish", 30.0, -2.0)
	else:
		mood = Mood.WAIT
		_left = randf_range(WAIT.x, WAIT.y)
		caught.emit("Uciekła! Czekaj na następną.")


## luck od 0 do 1 mówi, co się złapało.
func _land(luck: float) -> void:
	var finds := SeaFinds.of(get_tree())
	Sounds.play_on(self, &"splash", 30.0, -6.0)
	if luck < 0.06 and finds and finds.treasure == null:
		finds.read_map(_rider)
		return
	if luck < 0.16:
		_rider.profile.bag.coins += 2
		caught.emit("Stary but! A w środku 2 monety.")
		return
	var count := 2 if luck > 0.88 else 1
	_rider.profile.fish += count
	_rider.profile.gain_xp(XP * count)
	caught.emit("Ogromna ryba! Liczy się za dwie." if count == 2 else "Masz rybę!")


func _is_calm() -> bool:
	return absf(_rider.sailor.boat.speed) < CALM
