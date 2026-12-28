class_name DustBurst
extends CPUParticles3D
## Chmurka dymu i iskier, na przykład po pokonanym potworze. Sama znika.


static func at(near: Node3D, spot: Vector3, size: float, color: Color) -> void:
	near.get_parent().add_child(_puff(spot, size, Color(0.55, 0.52, 0.6, 0.6), 16, 0.7, 1.6))
	near.get_parent().add_child(_puff(spot, size, color, 22, 0.13, 4.5))


static func _puff(
	spot: Vector3, size: float, color: Color, count: int, grain: float, speed: float
) -> DustBurst:
	var dust := DustBurst.new()
	dust.position = spot
	dust.top_level = true
	dust.amount = count
	dust.lifetime = 0.9
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.45 * size
	dust.direction = Vector3.UP
	dust.spread = 180.0
	dust.initial_velocity_min = speed * 0.4
	dust.initial_velocity_max = speed
	dust.gravity = Vector3(0, -2.5 if grain < 0.3 else 0.8, 0)
	dust.scale_amount_min = grain * size
	dust.scale_amount_max = grain * size * 2.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([color, Color(color, 0.0)])
	dust.color_ramp = fade
	var quad := QuadMesh.new()
	var paint := SpellWave.glow(Color.WHITE, 1.0)
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.albedo_texture = _dot()
	quad.material = paint
	dust.mesh = quad
	dust.finished.connect(dust.queue_free)
	dust.emitting = true
	return dust


static func _dot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot
