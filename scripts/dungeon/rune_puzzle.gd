class_name RunePuzzle
extends Puzzle
## Płyty ze znakami: trzeba na nie stawać w kolejności, którą pokazują znaki nad kamieniem.

const STAND: PackedScene = preload("res://assets/models/runestand.glb")

## Kolejność znaków, od pierwszego.
var order: Array[int] = [0, 1, 2, 3]

var _done: int = 0
var _tablet := MeshInstance3D.new()
var _time: float = 0.0


func _init() -> void:
	add_child(_tablet)


func _ready() -> void:
	add_child(Prop.create(STAND, Vector3(1.4, 1.2, 1.4), Color.WHITE))
	_tablet.position.y = 2.1
	var paint := RuneSign.paint()
	# Znaki obracają się do każdej kamery osobno, więc obaj gracze czytają je od lewej.
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_tablet.material_override = paint
	_tablet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	order.shuffle()
	var signs: Array[int] = [0, 1, 2, 3]
	signs.shuffle()
	for plate in plates():
		plate.sign_id = signs.pop_back()
		plate.stepped.connect(_on_stepped.bind(plate))
	_show()


func _physics_process(delta: float) -> void:
	super(delta)
	_time += delta
	_tablet.position.y = 2.1 + sin(_time * 1.6) * 0.06


func _on_stepped(plate: FloorPlate) -> void:
	if is_solved or plate.is_lit:
		return
	if plate.sign_id == order[_done]:
		_done += 1
		plate.is_lit = true
		Sounds.play_on(plate, &"ring", 40.0, -4.0)
		if _done == order.size():
			solve()
	else:
		_done = 0
		for other in plates():
			other.is_lit = false
		Sounds.play_on(plate, &"land", 40.0, 0.0)
	_show()


func _show() -> void:
	_tablet.mesh = RuneSign.row(order, 0.6, _done)
