class_name GasCloud
extends Node3D
## Chmura gazu, która wisi kilka sekund. Działa na każdego oprócz smoka, który ją zostawił.

const TIME := 4.5
const RADIUS := 3.4
const CHECK := 0.3
const MOST := 5  # tyle chmur jednego smoka wisi naraz
const PUFFS := 7

var dragon: Dragon
var radius: float = RADIUS

var _left: float = TIME
var _check: float = 0.0
var _looks: StandardMaterial3D


## Zostawia chmurę tam, dokąd sięga gaz z paszczy.
static func leave(breath: DragonPower) -> void:
	var owner_dragon: Dragon = breath.owner_dragon()
	if owner_dragon == null:
		return
	var old := breath.get_tree().get_nodes_in_group("gas_cloud").filter(
		func(cloud: GasCloud) -> bool: return cloud.dragon == owner_dragon
	)
	if old.size() >= MOST:
		old[0].queue_free()
	var cloud := GasCloud.new()
	cloud.dragon = owner_dragon
	cloud.radius = RADIUS * breath.strength
	owner_dragon.get_parent().add_child(cloud)
	var ahead := -breath.global_basis.z.normalized() * breath.reach * breath.strength * 0.75
	cloud.global_position = breath.global_position + ahead


func _ready() -> void:
	add_to_group("gas_cloud")
	_looks = SpellWave.glow(Color("8fc93a"), 0.0)
	_looks.cull_mode = BaseMaterial3D.CULL_BACK
	_looks.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_looks.albedo_texture = _soft_dot()
	for i in PUFFS:
		var puff := MeshInstance3D.new()
		puff.mesh = QuadMesh.new()
		puff.mesh.size = Vector2.ONE * radius * randf_range(1.1, 1.7)
		puff.material_override = _looks
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = (
			Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * radius * 0.5
		)
		add_child(puff)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	rotate_y(delta * 0.35)
	_looks.albedo_color.a = 0.42 * minf((TIME - _left) * 2.5, 1.0) * minf(_left, 1.0)
	_check -= delta
	if _check > 0.0 or _left < 0.8 or not is_instance_valid(dragon):
		return
	_check = CHECK
	for target: Node3D in get_tree().get_nodes_in_group("power_target"):
		if target == dragon or target == dragon.pilot:
			continue
		if target.power_point().distance_to(global_position) < radius + target.power_radius() * 0.5:
			target.receive_power(&"gas", dragon)


static func _soft_dot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot
