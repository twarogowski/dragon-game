class_name Wake
extends GPUParticles3D
## Piana, którą zostawia za sobą łódka albo statek.

const PAINT: Shader = preload("res://shaders/wake.gdshader")


## half: połowa szerokości kadłuba, back: ile metrów za środkiem kończy się rufa.
static func create(half: float, back: float, count: int = 260) -> Wake:
	var foam := Wake.new()
	foam.amount = count
	foam.lifetime = 4.0
	foam.local_coords = false
	foam.emitting = false
	foam.position = Vector3(0, 0.12, back)
	foam.visibility_aabb = AABB(Vector3(-30, -3, -30), Vector3(60, 6, 60))
	foam.visibility_range_end = 220.0
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(half, 0.02, 0.8)
	move.gravity = Vector3.ZERO
	move.spread = 180.0
	move.flatness = 1.0
	move.initial_velocity_min = 0.2
	move.initial_velocity_max = 0.9
	move.angle_min = 0.0
	move.angle_max = 360.0
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 3.0))
	var size := CurveTexture.new()
	size.curve = grow
	move.scale_curve = size
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	move.color_ramp = ramp
	foam.process_material = move
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE * 1.5
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	paint.set_shader_parameter(&"foam", Island.FOAM)
	paint.render_priority = 3
	patch.material = paint
	foam.draw_pass_1 = patch
	return foam
