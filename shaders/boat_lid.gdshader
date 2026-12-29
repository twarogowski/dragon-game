shader_type spatial;
// Niewidzialna pokrywa kadłuba: zapisuje samą głębię, więc morze rysowane później
// nie pojawia się wewnątrz łódki.
render_mode unshaded, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
