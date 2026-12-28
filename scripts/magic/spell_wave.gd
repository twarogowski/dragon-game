class_name SpellWave
extends MeshInstance3D
## Widoczny ślad czaru: świecący krąg, który rozchodzi się po ziemi, albo bańka tarczy.

const TIME := 0.55


static func burst(rider: Rider, spell: Spell) -> void:
	var wave := SpellWave.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 1.0
	ring.rings = 40
	ring.ring_segments = 6
	wave.mesh = ring
	wave.material_override = glow(spell.color, 0.85)
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rider.get_parent().add_child(wave)
	wave.global_position = rider.global_position + Vector3.UP * 0.5
	wave.scale = Vector3(0.3, 1.0, 0.3)
	var tween := wave.create_tween().set_parallel()
	tween.tween_property(wave, "scale", Vector3(spell.reach, 5.0, spell.reach), TIME).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(wave.material_override, "albedo_color:a", 0.0, TIME)
	tween.chain().tween_callback(wave.queue_free)


static func bubble(color: Color) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.25
	sphere.height = 2.5
	sphere.radial_segments = 24
	sphere.rings = 12
	ball.mesh = sphere
	var material := glow(color, 0.24)
	material.rim_enabled = true
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ball


static func glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(color, alpha)
	return material
