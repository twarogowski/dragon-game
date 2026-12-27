shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Słup światła nad zniczem, widoczny z daleka.

instance uniform vec4 tint : source_color = vec4(0.45, 0.75, 1.0, 0.28);

void fragment() {
	float soft_side = pow(abs(dot(NORMAL, VIEW)), 2.0);
	float fade = pow(UV.y * 2.0, 1.4) * smoothstep(1.0, 0.96, UV.y * 2.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * soft_side * clamp(fade, 0.0, 1.0) * (0.9 + 0.1 * sin(TIME * 2.0));
}
