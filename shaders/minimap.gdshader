shader_type canvas_item;
// Okrągły wycinek mapy świata, obrócony tak, jak patrzy gracz.

uniform sampler2D world : source_color, filter_linear, repeat_disable;
uniform float world_size = 3400.0;
uniform vec2 center;
uniform float turn = 0.0;
uniform float metres = 110.0;

void fragment() {
	vec2 spot = UV * 2.0 - 1.0;
	float away = length(spot);
	float c = cos(turn);
	float s = sin(turn);
	// Odwrotność obrotu, którym Minimap.place_of() ustawia znaki.
	vec2 ground = vec2(spot.x * c + spot.y * s, -spot.x * s + spot.y * c) * metres;
	vec3 color = texture(world, (center + ground) / world_size + 0.5).rgb;
	float soft = fwidth(away);
	float ring = smoothstep(0.95 - soft, 0.95, away);
	COLOR = vec4(mix(color, vec3(0.07, 0.10, 0.17), ring), 0.92 * (1.0 - smoothstep(1.0 - soft, 1.0, away)));
}
