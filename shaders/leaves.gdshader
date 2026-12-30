shader_type spatial;
// Gałązki wystające z korony: liście z przezroczystym tłem, kołysane wiatrem.
// Pełny rdzeń korony ma zwykły materiał, bo wiatr i wycinanie tła są kosztowne.
render_mode cull_disabled, specular_disabled;

uniform sampler2D sprigs : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float kind = 0.0;  // wiersz atlasu: gatunek liści
const float KINDS = 4.0;
uniform float wind = 0.04;
uniform float pale = 0.0;  // 1 usuwa zieleń, żeby kolor nadał sam odcień
const float FAR = 80.0;  // dalej gałązek i tak nie widać

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	bool is_shadow = PROJECTION_MATRIX[3][3] > 0.5;
	if (is_shadow || distance(root, CAMERA_POSITION_WORLD) > FAR) {
		VERTEX = vec3(0.0);
	} else {
		float phase = root.x * 0.13 + root.z * 0.17;
		float gust = sin(TIME * 1.3 + phase) + 0.5 * sin(TIME * 2.9 + phase * 2.0 + VERTEX.x * 1.5);
		VERTEX.xz += vec2(0.8, 0.6) * gust * wind * max(VERTEX.y, 0.0) * 0.35;
	}
}

void fragment() {
	vec4 sprig = texture(sprigs, vec2(UV.x, (UV.y + kind) / KINDS));
	if (sprig.a < 0.45) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // gałązka świeci tak samo z obu stron
	}
	vec3 gray = vec3(0.55 + 0.75 * dot(sprig.rgb, vec3(0.3, 0.6, 0.1)));
	ALBEDO = mix(sprig.rgb, gray, pale) * tint * COLOR.rgb;
	ROUGHNESS = 0.9;
}
