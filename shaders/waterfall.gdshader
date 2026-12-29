shader_type spatial;
// Wodospad z krawędzi podniebnej wyspy: spada, rozszerza się i rozwiewa w mgłę.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

uniform sampler2D foam : repeat_enable, filter_linear_mipmap;

void fragment() {
	// UV.y to droga od krawędzi (0) do mgły (1).
	float fast = UV.y * 3.2 - TIME * 0.75;
	float streaks = texture(foam, vec2(UV.x * 0.7, fast * 0.45)).r;
	float drops = texture(foam, vec2(UV.x * 1.7 + 0.3, fast * 0.9)).r;
	float body = streaks * 0.65 + drops * 0.55;
	float side = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float gone = 1.0 - smoothstep(0.35, 1.0, UV.y);
	ALBEDO = mix(vec3(0.55, 0.8, 0.9), vec3(0.97, 0.99, 1.0), smoothstep(0.25, 0.75, body));
	ALPHA = clamp(smoothstep(0.1 + 0.4 * UV.y, 0.75, body + 0.25 * gone) * side * gone * 0.92, 0.0, 1.0);
	ROUGHNESS = 0.6;
}
