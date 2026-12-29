shader_type spatial;
// Teren: piasek przy morzu, trawa, skała na stromiznach i śnieg na szczytach.

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D cliff_side : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dry_grass : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D litter : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D snow_cover : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 grass_tint : source_color = vec4(1.0);
uniform vec4 sand_tint : source_color = vec4(1.0);
uniform vec4 rock_tint : source_color = vec4(1.0);
uniform float bare_rock = 0.0;
uniform float litter_amount = 0.0;
uniform float beach_height = 2.6;
uniform float snow_height = 68.0;
uniform float wet_shore = 1.0;  // 0 na wyspach, które nie leżą w morzu

// Czerwony to rzeka, zielony lawa, niebieski czarny piasek.
uniform sampler2D features : repeat_disable, filter_linear;
uniform sampler2D foam : repeat_enable, filter_linear_mipmap;
uniform float map_size = 640.0;
uniform vec3 river_color : source_color = vec3(0.25, 0.62, 0.72);
uniform float river_speed = 1.0;

// Ustawia ją Weather: po deszczu ziemia jest ciemniejsza i błyszczy.
global uniform float wetness;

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

	float steep = 1.0 - normalize(up_normal).y;
	float green = smoothstep(beach_height - 0.5, beach_height + 0.9, place.y + wobble * 2.0);
	float stony = smoothstep(0.17, 0.30, steep + wobble * 0.12);
	float snow = smoothstep(snow_height - 7.0, snow_height + 6.0, place.y + wobble * 16.0)
			* smoothstep(0.62, 0.36, steep);

	// Każdą warstwę czytamy tylko tam, gdzie ją widać.
	vec3 beach = layered(sand, uv) * sand_tint.rgb;
	vec3 color = beach;
	if (green * (1.0 - stony) * (1.0 - snow) > 0.004) {
		vec3 meadow = layered(grass, uv);
		float spread = texture(rock, place.zx * 0.0041 + 0.3).g + wobble * 0.35;
		float dry = smoothstep(0.54, 0.76, spread);
		if (dry > 0.004) {
			meadow = mix(meadow, texture(dry_grass, uv * 0.9).rgb, dry * 0.65);
		}
		// Ściółka: łaty gołej ziemi i miejsca, gdzie robi się stromo.
		float bare = max(smoothstep(0.36, 0.20, spread), smoothstep(0.09, 0.19, steep + wobble * 0.10) * 0.8);
		bare = max(bare, litter_amount * smoothstep(0.25, 0.5, patches + wobble * 0.5));
		if (bare > 0.004) {
			meadow = mix(meadow, texture(litter, uv * 1.3).rgb * 1.25, bare * 0.85);
		}
		color = mix(color, meadow * grass_tint.rgb * mix(0.72, 1.12, patches), green);
	}
	if (stony > 0.004) {
		vec3 side = abs(up_normal);
		// Fale przesuwają warstwy skały, żeby z daleka nie układały się w kratkę.
		vec2 bend = 7.0 * vec2(sin(place.y * 0.11 + place.z * 0.031), sin(place.x * 0.047) + sin(place.z * 0.039 + 1.7));
		vec2 wall = vec2(place.x + place.z, -place.y) + bend;
		vec3 broad = texture(cliff_side, wall.yx * 0.013).rgb;
		vec3 cliff = mix(texture(cliff_side, (vec2(place.x, -place.y) + bend) * 0.05).rgb, broad, 0.4) * side.z
				+ mix(texture(cliff_side, (vec2(place.z, -place.y) + bend) * 0.05).rgb, broad, 0.4) * side.x
				+ texture(rock, place.xz * 0.07).rgb * side.y;
		cliff /= side.x + side.y + side.z;
		cliff = mix(cliff, vec3(dot(cliff, vec3(0.4, 0.35, 0.25))), bare_rock * 0.7);
		color = mix(color, cliff * rock_tint.rgb * mix(0.75, 1.1, patches), stony);
	}
	if (snow > 0.004) {
		vec3 white = texture(snow_cover, place.xz * 0.09).rgb * 0.5 + texture(snow_cover, place.zx * 0.021).rgb * 0.5;
		color = mix(color, mix(white, white * white, 0.4) * vec3(0.80, 0.86, 0.95), snow);
	}
	vec3 mark = texture(features, place.xz / map_size + 0.5).rgb * step(0.0, up_normal.y);
	float black = smoothstep(0.0, 0.25, mark.b + wobble * 0.15) * smoothstep(beach_height + 1.4, beach_height, place.y);
	color = mix(color, vec3(dot(beach, vec3(0.33))) * vec3(0.17, 0.165, 0.19), black);
	// Mokry piasek tuż przy wodzie.
	color *= mix(1.0 - 0.38 * wet_shore, 1.0, smoothstep(-0.2, 0.9, place.y));

	float damp = wetness * (1.0 - snow);
	color *= mix(1.0, 0.74, damp);
	float rough = mix(mix(0.95, 0.6, snow), 0.5, damp);
	vec3 glow = vec3(0.0);
	if (mark.r + mark.g > 0.01) {
		// Wzór spływa po wysokości terenu, więc na stromiznach sam zmienia się w wodospad.
		float across = place.x * 0.6 + place.z * 0.8;
		float fall = steep * 9.0;
		vec2 stream_uv = vec2(across * 0.12, place.y * 0.13 + dot(place.xz, vec2(0.05, -0.04)));
		float streaks = texture(foam, stream_uv + vec2(0.0, TIME * 0.22 * river_speed * (0.35 + min(fall, 1.0)))).r;
		float ripples = texture(foam, place.xz * 0.16 + TIME * 0.05 * river_speed).r;
		float river = smoothstep(0.22, 0.42, mark.r + (ripples - 0.4) * 0.16);
		float white = clamp(smoothstep(0.35, 0.8, streaks * (0.55 + fall)) + smoothstep(0.42, 0.24, mark.r) * 0.35, 0.0, 1.0);
		color = mix(color, color * 0.55, smoothstep(0.02, 0.25, mark.r) * (1.0 - river));
		color = mix(color, mix(river_color, vec3(0.93, 0.98, 1.0), white), river);
		rough = mix(rough, 0.15, river);

		float crust = texture(foam, stream_uv * 1.4 + vec2(0.0, TIME * 0.018)).r;
		float lava = smoothstep(0.10, 0.34, mark.g + (crust - 0.4) * 0.2);
		float heat = smoothstep(0.12, 0.75, crust + mark.g * 0.55 - 0.18);
		color = mix(color, vec3(0.07, 0.05, 0.05), smoothstep(0.0, 0.14, mark.g));
		glow = mix(vec3(0.35, 0.02, 0.0), vec3(1.0, 0.45, 0.06), heat) * lava * heat * 1.7;
	}

	ALBEDO = color;
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
