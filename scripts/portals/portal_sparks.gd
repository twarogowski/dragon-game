class_name PortalSparks
extends RefCounted
## Iskry, które krążą po obręczy portalu i powoli wpadają do środka.

const COUNT := 70


static func create(tint: Color) -> GPUParticles3D:
	var sparks := GPUParticles3D.new()
	sparks.amount = COUNT
	sparks.lifetime = 2.6
	sparks.local_coords = true
	sparks.visibility_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
	sparks.visibility_range_end = 110.0
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	move.emission_ring_axis = Vector3.BACK
	move.emission_ring_radius = 6.5
	move.emission_ring_inner_radius = 5.7
	move.emission_ring_height = 1.6
	move.gravity = Vector3(0, 0.35, 0)
	move.initial_velocity_min = 0.1
	move.initial_velocity_max = 0.5
	move.spread = 180.0
	move.radial_accel_min = -0.9
	move.radial_accel_max = -0.2
	move.tangential_accel_min = 0.8
	move.tangential_accel_max = 1.8
	move.scale_min = 0.4
	move.scale_max = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0))
	fade.add_point(Vector2(0.2, 1))
	fade.add_point(Vector2(1, 0))
	var size := CurveTexture.new()
	size.curve = fade
	move.scale_curve = size
	sparks.process_material = move
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.4
	var paint_it := StandardMaterial3D.new()
	paint_it.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint_it.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint_it.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint_it.billboard_keep_scale = true
	paint_it.albedo_texture = _dot()
	speck.material = paint_it
	sparks.draw_pass_1 = speck
	paint(sparks, tint)
	return sparks


static func paint(sparks: GPUParticles3D, tint: Color) -> void:
	var speck := sparks.draw_pass_1 as QuadMesh
	(speck.material as StandardMaterial3D).albedo_color = tint.lightened(0.45)


static func _dot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	return dot
