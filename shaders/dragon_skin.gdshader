// Skóra smoka: szara tekstura łusek, piór albo gładkiej skóry pokolorowana dwoma kolorami.
// UV2 to miejsce na ciele w pozie modelu, więc paski i plamy nie pływają, gdy smok się rusza.
shader_type spatial;

uniform sampler2D cover : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 tile = vec2(1.0);
uniform vec3 main_color : source_color = vec3(0.7, 0.1, 0.1);
uniform vec3 other_color : source_color = vec3(0.9, 0.5, 0.1);
// 0 bez wzoru, 1 paski, 2 plamy
uniform int pattern = 0;
uniform float contrast = 1.0;
uniform float rough = 0.4;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float stripes(vec2 spot) {
	float wave = sin(spot.x * 7.5 + sin(spot.y * 3.1) * 0.7 + sin(spot.x * 2.3) * 0.8);
	float thick = 0.15 + 0.75 * smoothstep(2.4, 0.4, spot.y); // ku brzuchowi paski się zwężają
	return smoothstep(thick, thick + 0.12, wave);
}

float spots(vec2 spot) {
	vec2 grid = spot * 3.4;
	vec2 cell = floor(grid);
	float ink = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 near = cell + vec2(float(x), float(y));
			float luck = hash(near);
			vec2 middle = near + 0.25 + 0.5 * vec2(hash(near + 7.0), hash(near + 19.0));
			float size = 0.16 + 0.26 * luck;
			ink = max(ink, 1.0 - smoothstep(size, size + 0.07, distance(grid, middle)));
		}
	}
	return ink;
}

void fragment() {
	vec2 spot = vec2(UV2.x, 1.0 - UV2.y);
	float ink = 0.0;
	if (pattern == 1) {
		ink = stripes(spot);
	} else if (pattern == 2) {
		ink = spots(spot);
	}
	vec3 base = mix(main_color, other_color, ink);
	float light = clamp(0.45 + (texture(cover, UV * tile).r - 0.5) * 1.5 * contrast, 0.0, 1.0);
	// Zagłębienia są ciemne i nasycone, a krawędzie łusek jaśnieją.
	vec3 dark = base * base * 0.45;
	vec3 bright = mix(base, vec3(1.0, 0.95, 0.85), 0.4) * 1.05;
	vec3 color = light < 0.35 ? mix(dark, base, light / 0.35) : mix(base, bright, (light - 0.35) / 0.65);
	ALBEDO = color * COLOR.rgb;
	ROUGHNESS = rough;
}
