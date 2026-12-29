shader_type spatial;
// Tafla portalu: obraz innego miejsca, który faluje jak woda, i wir światła na brzegu.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D view : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D old_view : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
/** 0 to pusty krąg, 1 to pełna tafla. Światło rozlewa się od brzegu do środka. */
uniform float opened : hint_range(0.0, 1.0) = 0.0;
/** 0 pokazuje poprzedni cel, 1 obecny. */
uniform float turned : hint_range(0.0, 1.0) = 1.0;
uniform float has_view : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x);
	// Fale biegną od środka i lekko wyginają obraz.
	float wave = sin(far * 22.0 - TIME * 2.6) * 0.5 + sin(turn * 3.0 + far * 9.0 + TIME * 1.3) * 0.5;
	vec2 bend = at / max(far, 0.05) * wave * 0.007;
	vec2 place = clamp(UV + bend, vec2(0.004), vec2(0.996));
	// Nowy obraz rozchodzi się od środka jak krąg na wodzie.
	float front = turned * 1.35;
	float is_new = smoothstep(front, front - 0.12, far);
	vec3 picture = mix(texture(old_view, place).rgb, texture(view, place).rgb, is_new);
	float ripple = smoothstep(0.1, 0.0, abs(far - front)) * step(turned, 0.999);

	float arms = sin(turn * 5.0 + far * 13.0 - TIME * 1.7) * 0.6 + sin(turn * 3.0 - far * 21.0 - TIME * 2.9) * 0.4;
	vec3 empty = tint * (0.32 + 0.22 * arms * far);
	float rim = smoothstep(0.62, 1.0, far + arms * 0.07);
	vec3 color = mix(empty, picture * (0.94 + 0.06 * wave), has_view);
	color = mix(color, tint * 1.25, rim * 0.85);
	color += tint * ripple * 0.8 + vec3(1.0) * pow(rim, 5.0) * 0.35;

	float edge = 1.0 - opened * 1.12;
	float spill = smoothstep(edge - 0.02, edge + 0.1, far + arms * 0.03);
	color += tint * smoothstep(0.16, 0.0, abs(far - edge)) * step(opened, 0.999);
	ALBEDO = color;
	ALPHA = spill * mix(0.8, 0.97, has_view) * smoothstep(0.0, 0.05, opened);
}
