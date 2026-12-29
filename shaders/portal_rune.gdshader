shader_type spatial;
// Runy kręgu. Czerwona składowa koloru wierzchołka to miejsce runy na kręgu, od 0 do 1.
render_mode unshaded, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
/** Jaka część run już świeci. */
uniform float lit : hint_range(0.0, 1.0) = 0.0;

varying float place;

void vertex() {
	place = COLOR.r;
}

void fragment() {
	float on = smoothstep(place - 0.03, place + 0.03, lit * 1.08 - 0.03);
	float flash = on * smoothstep(0.16, 0.0, lit * 1.08 - place) * step(lit, 0.999);
	float pulse = 0.88 + 0.12 * sin(TIME * 2.0 - place * TAU * 2.0);
	vec3 asleep = vec3(0.17, 0.17, 0.19);
	ALBEDO = mix(asleep, mix(tint, vec3(1.0), 0.35) * 1.3 * pulse, on) + vec3(flash);
}
