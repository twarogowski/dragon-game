shader_type spatial;
// Świetlista obręcz: jasny rdzeń, a wokół niego poświata, która znika na brzegach.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 core_color : source_color = vec3(1.0, 0.97, 0.62);
uniform vec3 glow_color : source_color = vec3(1.0, 0.66, 0.05);
/** Krycie w środku obręczy. Poniżej 1 widać przez nią świat. */
uniform float core_strength : hint_range(0.0, 1.0) = 0.42;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	// 1 na wprost, 0 na brzegu rury: dzięki temu brzeg jest rozmyty, a nie ostry.
	// Dzielenie wyrównuje jasność tam, gdzie patrzymy wzdłuż rury, a nie w poprzek.
	float along = dot(normalize(TANGENT), VIEW);
	float facing = clamp(dot(NORMAL, VIEW) / sqrt(max(1.0 - along * along, 0.1)), 0.0, 1.0);
	float core = smoothstep(0.86, 1.0, facing);
	float glow = facing * facing;
	// Światło powoli płynie dookoła i lekko pulsuje.
	float flow = 0.9 + 0.1 * sin(UV.x * TAU * 3.0 - TIME * 2.0);
	ALBEDO = mix(glow_color, core_color, core);
	ALPHA = clamp(glow * glow_strength + core * core_strength, 0.0, 1.0) * flow;
}
