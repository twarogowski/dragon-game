class_name FirePuzzle
extends Puzzle
## Trzy misy i trzy dźwignie. Każda dźwignia zapala lub gasi swoje misy; mają płonąć wszystkie.

const BOWL: PackedScene = preload("res://assets/models/brazier.glb")
const COLOR := Color("ff9a48")
const GAP := 3.2
## Które misy przełącza dźwignia. Taki zestaw zawsze da się rozwiązać.
const SWITCHES: Array[Array] = [[0], [0, 1], [0, 1, 2]]

var burning: Array[bool] = [true, true, true]

var _flames: Array[MeshInstance3D] = []


func _ready() -> void:
	for i in burning.size():
		var bowl := Prop.create(BOWL, Vector3(1.0, 1.1, 1.0), Color.WHITE)
		bowl.position.x = (i - 1) * GAP
		add_child(bowl)
		var flame := WallTorch.make_flame(COLOR, 1.3)
		flame.position.y = 1.6
		bowl.add_child(flame)
		_flames.append(flame)
	var order: Array[int] = [0, 1, 2]
	order.shuffle()
	for lever in levers():
		lever.once = false
		lever.pulled.connect(_on_pulled.bind(order.pop_back()))
	# Od pełnego ognia cofamy się o jeden do trzech ruchów, więc rozwiązanie zawsze istnieje.
	var moves := randi_range(1, 7)
	for i in SWITCHES.size():
		if moves & (1 << i):
			_switch(i)
	_show()


func _on_pulled(index: int) -> void:
	if is_solved:
		return
	_switch(index)
	_show()
	Sounds.play_on(self, &"ignite", 40.0, -4.0)
	if burning.all(func(fire: bool) -> bool: return fire):
		solve()


func _switch(index: int) -> void:
	for bowl: int in SWITCHES[index]:
		burning[bowl] = not burning[bowl]


func _show() -> void:
	for i in _flames.size():
		_flames[i].visible = burning[i]
