class_name PowerEffects
extends Node
## Co się dzieje z trafionym smokiem lub jeźdźcem. Nikt nie ginie, efekty same mijają.

signal hit(id: StringName)

const DURATION: Dictionary[StringName, float] = {
	&"fire": 3.0, &"lightning": 1.3, &"frost": 4.0, &"gas": 3.0, &"hypnosis": 3.5
}
## Po takim efekcie przez chwilę nie można trafić znowu, żeby dało się uciec.
const REST: Dictionary[StringName, float] = {&"lightning": 2.5, &"hypnosis": 4.0}
const SLOWDOWN := 0.6

## Wyłącza trafianie innych graczy. Ustawia to scena główna.
static var allowed: bool = true

@export var model: Node3D
## Mieszkańców wiosek moce trafiają zawsze, wyłącznik dotyczy tylko graczy.
@export var always: bool = false

var _left: Dictionary[StringName, float] = {}
var _rest: Dictionary[StringName, float] = {}
var _overlay := StandardMaterial3D.new()
var _parts: Array[MeshInstance3D] = []


func _ready() -> void:
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	change_model(model)


func _physics_process(delta: float) -> void:
	for id in _rest:
		_rest[id] = maxf(_rest[id] - delta, 0.0)
	if _left.is_empty():
		return
	for id: StringName in _left.keys():
		_left[id] -= delta
		if _left[id] <= 0.0:
			_left.erase(id)
	_paint()


## Zdejmuje nakładkę, zanim zniknie jej materiał.
func _exit_tree() -> void:
	for part in _parts:
		if is_instance_valid(part):
			part.material_overlay = null


## Przenosi efekty na nowy model, na przykład po zmianie rasy.
func change_model(new_model: Node3D) -> void:
	for part in _parts:
		part.material_overlay = null
	model = new_model
	_parts.assign(model.find_children("*", "MeshInstance3D", true, false))
	_paint()


## Bez podanego czasu efekt trwa tyle, ile zwykle. by_monster: działa też bez walki między graczami.
func apply(id: StringName, seconds: float = 0.0, by_monster := false) -> void:
	if not (allowed or always or by_monster) or not DURATION.has(id):
		return
	if _rest.get(id, 0.0) > 0.0:
		return
	if REST.has(id):
		_rest[id] = DURATION[id] + REST[id]
	var is_new := not _left.has(id)
	_left[id] = seconds if seconds > 0.0 else DURATION[id]
	if is_new:
		hit.emit(id)
	_paint()


func is_burned() -> bool:
	return _left.has(&"fire")


func is_shocked() -> bool:
	return _left.has(&"lightning")


func is_frozen() -> bool:
	return _left.has(&"frost")


func is_gassed() -> bool:
	return _left.has(&"gas")


func is_hypnotised() -> bool:
	return _left.has(&"hypnosis")


func speed_factor() -> float:
	return SLOWDOWN if is_burned() or is_gassed() else 1.0


## Trafiony wygląda na osmalonego albo miga od prądu.
func _paint() -> void:
	if is_shocked():
		var flash := 0.75 if int(_left[&"lightning"] * 18.0) % 2 == 0 else 0.1
		_overlay.albedo_color = Color(0.6, 0.9, 1.0, flash)
	elif is_frozen():
		_overlay.albedo_color = Color(0.7, 0.92, 1.0, 0.75 * minf(_left[&"frost"] * 2.0, 1.0))
	elif is_burned():
		_overlay.albedo_color = Color(0.03, 0.02, 0.02, 0.7 * minf(_left[&"fire"], 1.0))
	elif is_gassed():
		_overlay.albedo_color = Color(0.45, 0.75, 0.15, 0.45 * minf(_left[&"gas"], 1.0))
	elif is_hypnotised():
		var pulse := 0.2 + 0.18 * sin(_left[&"hypnosis"] * 9.0)
		_overlay.albedo_color = Color(0.85, 0.4, 1.0, pulse)
	for part in _parts:
		part.material_overlay = _overlay if not _left.is_empty() else null
