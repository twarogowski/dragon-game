shader_type spatial;
// Teren: piasek przy morzu, trawa, skała na stromiznach i śnieg na szczytach.

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 grass_tint : source_color = vec4(1.0);
uniform vec4 sand_tint : source_color = vec4(1.0);
uniform vec4 rock_tint : source_color = vec4(1.0);
uniform float bare_rock = 0.0;
uniform float beach_height = 2.6;
uniform float snow_height = 68.0;

varying vec3 place;
varying vec3 up_normal;

void vertex() {
	place = VERTEX;
	up_normal = NORMAL;
}

// Dwie skale tej samej tekstury ukrywają powtarzanie się wzoru.
vec3 layered(sampler2D tex, vec2 uv) {
	vec3 near = texture(tex, uv).rgb;
	vec3 far = texture(tex, uv.yx * 0.17 + 0.37).rgb;
	return mix(near, far, 0.45);
}

void fragment() {
	vec2 uv = place.xz * 0.11;
	float patches = texture(rock, place.xz * 0.006).g;
	float wobble = (texture(rock, place.xz * 0.023).r - 0.5);

	vec3 meadow = layered(grass, uv) * grass_tint.rgb * mix(0.72, 1.12, patches);
	vec3 beach = layered(sand, uv) * sand_tint.rgb;
	vec3 side = abs(up_normal);
	vec3 cliff = texture(rock, place.xy * 0.07).rgb * side.z + texture(rock, place.zy * 0.07).rgb * side.x
			+ texture(rock, place.xz * 0.07).rgb * side.y;
	cliff /= side.x + side.y + side.z;
	cliff = mix(cliff, vec3(dot(cliff, vec3(0.4, 0.35, 0.25))), bare_rock);
	cliff = cliff * rock_tint.rgb * mix(0.75, 1.1, patches);

	float steep = 1.0 - normalize(up_normal).y;
	vec3 color = mix(beach, meadow, smoothstep(beach_height - 0.5, beach_height + 0.9, place.y + wobble * 2.0));
	color = mix(color, cliff, smoothstep(0.17, 0.30, steep + wobble * 0.12));
	float snow = smoothstep(snow_height - 7.0, snow_height + 6.0, place.y + wobble * 16.0)
			* smoothstep(0.62, 0.36, steep);
	float drifts = texture(sand, place.xz * 0.045).g * 0.6 + texture(sand, place.zx * 0.013).g * 0.4;
	color = mix(color, vec3(0.80, 0.88, 0.98) * mix(0.80, 1.12, drifts), snow);
	// Mokry piasek tuż przy wodzie.
	color *= mix(0.62, 1.0, smoothstep(-0.2, 0.9, place.y));

	ALBEDO = color;
	ROUGHNESS = mix(0.95, 0.6, snow);
	SPECULAR = 0.25;
}
