shader_type spatial;
// Spieniony ślad za łódką. Każda plama leży na fali i rozrywa się z wiekiem.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

#include "waves.gdshaderinc"

uniform sampler2D foam : repeat_enable, filter_linear_mipmap;

varying vec2 place;

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 offset = vec3(0.0);
	vec2 tilt = vec2(0.0);
	add_waves(spot.xz, offset, tilt);
	spot.y = offset.y + 0.07;
	place = spot.xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spot, 1.0);
}

void fragment() {
	float inside = smoothstep(1.0, 0.1, length(UV * 2.0 - 1.0));
	float lace = texture(foam, place * 0.33).r * 0.6 + texture(foam, place.yx * 0.13).r * 0.5;
	ALBEDO = vec3(0.93, 0.97, 0.98);
	ALPHA = smoothstep(0.08, 0.95, lace * inside * (0.4 + COLOR.a)) * COLOR.a * 0.8;
}
