class_name SkyZip
extends SkyCarrier
## Zjazd na linie z wyższej platformy na niższą. Skok w trakcie jazdy puszcza linę.

const FAST := 12.0
const PULL := 5.0
const BRAKE := 6.0
const REACH := 2.12  # od stóp do dłoni nad głową, przy zwykłym wzroście
const STOP := 1.2  # tyle przed końcem liny gracz zeskakuje
const SIGHT := 420.0

var line: SkyLayout.Zip

var _way: Dictionary[Rider, float] = {}  # przebyte metry
var _speed: Dictionary[Rider, float] = {}
var _grips: Dictionary[Rider, Node3D] = {}
var _winds: Dictionary[Rider, AudioStreamPlayer3D] = {}


func _init(new_line: SkyLayout.Zip) -> void:
	line = new_line


func _ready() -> void:
	var wood := PlankMesh.new("zip " + line.title)
	for post: Vector3 in [line.start, line.end]:
		var foot := post + Vector3.DOWN * (line.height_of(post))
		wood.beam(&"timber", foot + Vector3.DOWN * 0.3, post + Vector3.UP * 0.25, 0.26, 0.26)
		var side := (line.end - line.start).cross(Vector3.UP).normalized()
		for hand: float in [-1.0, 1.0]:
			var brace := foot + side * hand * 0.9
			wood.beam(&"timber", brace, post + Vector3.DOWN * 0.9, 0.14, 0.14)
	wood.rope(line.start, line.end, line.sag, 0.09, 14)
	add_child(paint(wood, SIGHT))
	var stop := SkyStop.new(
		func(_rider: Rider) -> String: return "zjedź na linie: %s" % line.title, take
	)
	stop.position = line.start + Vector3.DOWN * line.height_of(line.start)
	add_child(stop)


func _physics_process(delta: float) -> void:
	for rider: Rider in guests.duplicate():
		var left := line.length() - STOP - _way[rider]
		_speed[rider] = minf(_speed[rider] + PULL * delta, FAST)
		_speed[rider] = minf(_speed[rider], sqrt(2.0 * BRAKE * maxf(left, 0.0)) + 2.0)
		_way[rider] += _speed[rider] * delta
		_grips[rider].position = line.at(_way[rider])
		if left <= 0.0:
			release(rider, _along() * 2.0)
		elif rider.controls.just_pressed(&"up") and _way[rider] > 1.5 and not rider.resting:
			release(rider, _along() * _speed[rider])
	_hold(delta)


func take(rider: Rider) -> void:
	_way[rider] = 0.0
	_speed[rider] = 1.0
	super(rider)
	var way := _along()
	rider.global_rotation.y = atan2(-way.x, -way.z)
	var wood := PlankMesh.new("grip")
	var side := way.cross(Vector3.UP) * 0.3
	wood.beam(&"timber", -side + Vector3.DOWN * 0.05, side + Vector3.DOWN * 0.05, 0.07, 0.07)
	wood.box(&"timber", Vector3.UP * 0.06, Basis.from_scale(Vector3.ONE * 0.16))
	_grips[rider] = paint(wood, 90.0)
	add_child(_grips[rider])
	Sounds.play_on(rider, &"whoosh", 40.0)
	_winds[rider] = Sounds.loop_on(rider, &"flight_wind", 30.0, -8.0)


func release(rider: Rider, push: Vector3 = Vector3.ZERO) -> void:
	super(rider, push)
	_grips[rider].queue_free()
	if _winds[rider]:
		_winds[rider].queue_free()
	for data: Dictionary in [_way, _speed, _grips, _winds]:
		data.erase(rider)


func seat(rider: Rider) -> Vector3:
	return line.at(_way[rider]) + Vector3.DOWN * REACH * rider.model.scale.y


func refuge() -> Vector3:
	return line.end + Vector3.DOWN * line.height_of(line.end)


func is_hanging() -> bool:
	return true


func _along() -> Vector3:
	return ((line.end - line.start) * Vector3(1, 0, 1)).normalized()
