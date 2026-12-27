shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Morze: płytkie jest jasne i przejrzyste, głębokie ciemne, a przy brzegu pojawia się piana.

uniform sampler2D ripples : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D seabed : repeat_disable, filter_linear;
uniform float island_size = 640.0;
uniform vec4 deep_color : source_color = vec4(0.02, 0.17, 0.33, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.10, 0.62, 0.66, 1.0);

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

float bumps(vec2 p) {
	float a = texture(ripples, p * 0.021 + TIME * vec2(0.008, 0.005)).g;
	float b = texture(ripples, p.yx * 0.034 - TIME * vec2(0.006, 0.009)).g;
	return a * 0.6 + b * 0.4;
}

void fragment() {
	float h = bumps(place);
	float dx = bumps(place + vec2(0.7, 0.0)) - h;
	float dz = bumps(place + vec2(0.0, 0.7)) - h;
	vec3 wave = normalize(vec3(-dx * 1.1, 1.0, -dz * 1.1));
	NORMAL = normalize((VIEW_MATRIX * vec4(wave, 0.0)).xyz);

	vec2 map = place / island_size + 0.5;
	float inside = step(abs(map.x - 0.5), 0.499) * step(abs(map.y - 0.5), 0.499);
	float depth = mix(9.0, max(-texture(seabed, map).r, 0.0), inside);

	vec3 color = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.2, 8.0, depth));
	color += (h - 0.45) * 0.16;
	float surf = sin(depth * 5.0 - TIME * 1.3 + h * 7.0) * 0.5 + 0.5;
	float foam = smoothstep(1.3, 0.0, depth) * smoothstep(0.35, 0.8, surf * 0.6 + h * 0.7);
	foam = max(foam, smoothstep(0.22, 0.0, depth));

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(color, vec3(0.95, 0.99, 1.0), foam * 0.85);
	ALPHA = clamp(mix(0.55, 0.97, smoothstep(0.0, 3.5, depth)) + foam * 0.4 + rim * 0.3, 0.0, 1.0);
	ROUGHNESS = mix(0.12, 0.6, foam);
	SPECULAR = 0.6;
}
