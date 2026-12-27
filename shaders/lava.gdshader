shader_type spatial;
render_mode unshaded, fog_disabled;
// Lawa: ciemna skorupa z jasnymi, płynącymi pęknięciami.

uniform sampler2D cracks : repeat_enable, filter_linear_mipmap;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	vec2 uv = place * 0.06;
	float slow = texture(cracks, uv + TIME * vec2(0.012, 0.007)).r;
	float fast = texture(cracks, uv.yx * 1.7 - TIME * vec2(0.018, 0.011)).r;
	float heat = smoothstep(0.15, 0.95, slow * 0.7 + fast * 0.6) + 0.12 * sin(TIME * 1.7);
	ALBEDO = mix(vec3(0.32, 0.03, 0.0), vec3(1.0, 0.42, 0.05), clamp(heat, 0.0, 1.0));
	ALBEDO += vec3(1.0, 0.85, 0.35) * smoothstep(0.75, 1.1, heat) * 0.7;
}
