class_name ShockWave
extends MeshInstance3D
## Fala po uderzeniu strażnika w ziemię. Kto podskoczy, temu nic się nie stanie.

const SPEED := 8.0
const REACH := 13.0
const JUMP_OVER := 0.35  # stopy tyle nad ziemią wystarczą

var damage: int = 1
var radius: float = 0.8

var _touched: Array[Rider] = []


static func burst(monster: Monster, new_damage: int, color := Color("8fe6ff")) -> void:
	var wave := ShockWave.new()
	wave.damage = new_damage
	var ring := TorusMesh.new()
	ring.inner_radius = 0.93
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 6
	wave.mesh = ring
	wave.material_override = SpellWave.glow(color, 0.8)
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	monster.get_parent().add_child(wave)
	wave.global_position = monster.global_position + Vector3.UP * 0.15
	wave.scale = Vector3(0.8, 4.0, 0.8)
	Sounds.play_on(monster, &"dragon_step", 60.0, 4.0)


func _physics_process(delta: float) -> void:
	radius += SPEED * delta
	scale = Vector3(radius, 4.0, radius)
	(material_override as StandardMaterial3D).albedo_color.a = 0.8 * (1.0 - radius / REACH)
	for rider: Rider in get_tree().get_nodes_in_group("rider"):
		if not rider.fighter.active or rider in _touched:
			continue
		var way := rider.global_position - global_position
		if Vector2(way.x, way.z).length() < radius:
			_touched.append(rider)
			if way.y < JUMP_OVER and Vector2(way.x, way.z).length() > radius - 1.0:
				rider.fighter.take_hit(global_position, damage)
	if radius > REACH:
		queue_free()
