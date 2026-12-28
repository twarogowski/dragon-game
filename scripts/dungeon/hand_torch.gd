class_name HandTorch
extends Node3D
## Pochodnia, którą jeździec trzyma w lochu w lewej ręce. Oświetla wszystko wokół niego.

const MODEL: PackedScene = preload("res://assets/models/handtorch.glb")
const COLOR := Color("ffb066")
const HAND := Vector3(-0.237, -0.208, 0.0)  # środek dłoni względem łokcia
const TIP := 0.4  # odległość płomienia od dłoni

var _light := OmniLight3D.new()
var _flame: MeshInstance3D
var _time: float = randf() * 100.0


func _ready() -> void:
	var view: Node3D = MODEL.instantiate()
	Prop.paint_model(view, Color("4a3324"))
	add_child(view)
	_flame = WallTorch.make_flame(COLOR, 0.5)
	_flame.top_level = true
	add_child(_flame)
	_light.light_color = COLOR
	_light.omni_range = 10.0
	_light.omni_attenuation = 1.0
	_light.top_level = true
	add_child(_light)
	_process(0.0)


## Płomień zawsze strzela do góry, więc nie obraca się razem z ręką.
func _process(delta: float) -> void:
	_time += delta
	var grip := (get_child(0) as Node3D).global_transform * HAND
	var spot := grip - global_basis.z.normalized() * TIP
	_flame.global_position = spot + Vector3.UP * 0.12
	_light.global_position = spot + Vector3.UP * 0.35
	_light.light_energy = 1.5 + 0.14 * sin(_time * 11.0) + 0.12 * sin(_time * 27.0)
