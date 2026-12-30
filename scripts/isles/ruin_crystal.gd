class_name RuinCrystal
extends Usable
## Kryształ na postumencie. Gracz zapala go dotknięciem, a o kolejności decydują SkyRuins.

const PLINTH: PackedScene = preload("res://assets/models/ruin_plinth.glb")
const GEM: PackedScene = preload("res://assets/models/ruin_crystal.glb")
const SIZE := Vector3(1.5, 1.3, 1.5)

var ruins: SkyRuins
## Który z czterech znaków z RuneSign nosi ten kryształ.
var sign_id: int = 0
var is_lit: bool = false:
	set(value):
		is_lit = value
		_paint_gem()

var _gem: Node3D
var _sign := MeshInstance3D.new()
var _glow := StandardMaterial3D.new()
var _time: float = randf() * 10.0
var _flash: float = 0.0


func _init(new_ruins: SkyRuins, new_sign: int) -> void:
	ruins = new_ruins
	sign_id = new_sign
	reach = 2.8


func _ready() -> void:
	add_child(Prop.create(PLINTH, SIZE, Color.WHITE))
	_gem = GEM.instantiate()
	add_child(_gem)
	for part: MeshInstance3D in _gem.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _glow
	var paint := RuneSign.paint()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sign.mesh = RuneSign.row([sign_id], 0.7)
	_sign.material_override = paint
	_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sign.visibility_range_end = 60.0
	_sign.position.y = 2.75
	add_child(_sign)
	_glow.roughness = 0.15
	_paint_gem()


## Rozbłyska na chwilę i gaśnie, chyba że zagadka jest już rozwiązana.
func flash(seconds: float) -> void:
	is_lit = true
	_flash = seconds


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0 and not ruins.is_solved:
			is_lit = false
	_time += delta * (2.0 if is_lit else 0.6)
	_gem.position.y = 1.55 + sin(_time) * 0.07
	_gem.rotation.y = _time * 0.8


func prompt_for(_rider: Rider) -> String:
	if ruins.is_solved or (is_lit and _flash <= 0.0):
		return ""
	return "Najpierw pokonaj strażników!" if ruins.is_fighting else ruins.prompt(self)


func can_use(_rider: Rider) -> bool:
	return ruins.may_touch()


func use(_rider: Rider) -> void:
	ruins.light(self)


func _paint_gem() -> void:
	var color := RuneSign.COLORS[sign_id]
	_glow.albedo_color = color.darkened(0.25 if is_lit else 0.6)
	_glow.emission_enabled = is_lit
	_glow.emission = color
	_glow.emission_energy_multiplier = 0.55
