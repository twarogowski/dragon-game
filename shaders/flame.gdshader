shader_type spatial;
// Płomień na płaskiej kartce, która zawsze stoi przodem do kamery.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.28);
uniform float phase = 0.0;

void vertex() {
	vec3 look = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), look));
	float size = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(look * size, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float up = 1.0 - UV.y;
	float time = TIME * 6.0 + phase;
	float sway = (sin(time + up * 5.0) * 0.6 + sin(time * 1.7 + up * 9.0) * 0.4) * 0.13 * up;
	float x = (UV.x - 0.5 + sway) * 2.0;
	// Kropla: szeroka nisko, wąska u góry.
	float wide = 0.62 * sqrt(clamp(up * 5.0, 0.0, 1.0)) * pow(1.0 - up, 0.75) * (0.93 + 0.07 * sin(time * 2.3));
	float body = 1.0 - smoothstep(0.35, 1.0, abs(x) / max(wide, 0.001));
	float heart = body * (1.0 - smoothstep(0.1, 0.6, up));
	ALBEDO = mix(tint, vec3(1.0, 0.95, 0.75), heart * 0.8) * (0.8 + heart);
	ALPHA = body * (1.0 - up * 0.5);
}
