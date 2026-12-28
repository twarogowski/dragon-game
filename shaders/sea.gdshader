shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Morze: fale podnoszą siatkę, przybój biegnie do brzegu, a woda odbija kolory nieba.

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_texture : repeat_enable, filter_linear_mipmap;
// Wysokość terenu; z niej bierze się głębokość wody.
uniform sampler2D seabed : repeat_disable, filter_linear;
uniform float island_size = 640.0;
uniform float wave_height = 1.0;
uniform float surf = 1.0;
uniform float foam_amount = 1.0;
uniform vec3 deep_color : source_color = vec3(0.02, 0.16, 0.24);
// Kolor otwartego morza; przy brzegu mapy woda wyspy płynnie w niego przechodzi.
uniform vec3 open_color : source_color = vec3(0.027, 0.188, 0.290);
uniform vec3 shallow_color : source_color = vec3(0.16, 0.61, 0.60);

// Ustawia je DayCycle razem z niebem.
global uniform vec4 sky_top : source_color;
global uniform vec4 sky_horizon : source_color;
global uniform float storm;

varying vec2 place;
varying vec2 on_map;
varying vec2 slope;
varying float crest;

float depth_at(vec2 p) {
	vec2 map = p / island_size + 0.5;
	float inside = step(abs(map.x - 0.5), 0.498) * step(abs(map.y - 0.5), 0.498);
	return mix(9.0, -textureLod(seabed, map, 0.0).r, inside);
}

// Fala Gerstnera: ostrzejszy grzbiet niż zwykły sinus.
void add_wave(vec2 p, vec2 dir, float wave_length, float amp, inout vec3 offset, inout vec2 tilt) {
	float k = TAU / wave_length;
	float phase = k * dot(dir, p) - sqrt(9.8 * k) * TIME;
	offset += vec3(dir.x * amp * 0.8 * cos(phase), amp * sin(phase), dir.y * amp * 0.8 * cos(phase));
	tilt += dir * k * amp * cos(phase);
}

// Grzbiet przyboju. Pozycję fali wyznacza głębokość, więc fala zawsze płynie do plaży.
// Zwraca 1 na czole fali i maleje za nią, w stronę morza.
float breaker(float depth, vec2 p) {
	float uneven = sin(p.x * 0.045 + sin(p.y * 0.031) * 2.0) + sin(p.y * 0.052 + p.x * 0.017);
	float phase = depth * 0.42 + TIME * 0.16 + uneven * 0.16;
	float zone = smoothstep(-0.15, 0.25, depth) * smoothstep(4.2, 1.2, depth);
	float behind = fract(phase);
	return zone * exp(-behind * 5.0) * smoothstep(0.0, 0.05, behind);
}

void vertex() {
	on_map = VERTEX.xz;
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float depth = depth_at(on_map);
	vec2 rim = smoothstep(vec2(0.5), vec2(0.42), abs(on_map / island_size));
	float open_sea = smoothstep(0.3, 6.0, depth) * rim.x * rim.y * wave_height * (1.0 + storm * 0.7);
	vec3 offset = vec3(0.0);
	vec2 tilt = vec2(0.0);
	add_wave(p, vec2(0.80, 0.60), 41.0, 0.34, offset, tilt);
	add_wave(p, vec2(-0.34, 0.94), 27.0, 0.21, offset, tilt);
	add_wave(p, vec2(0.98, -0.20), 18.0, 0.13, offset, tilt);
	crest = offset.y * open_sea;
	// Cała woda przy brzegu powoli wchodzi na piasek i się cofa.
	float swash = sin(TIME * 0.75 + p.x * 0.02) * 0.10 * smoothstep(3.0, 0.0, depth) * surf;
	VERTEX += offset * open_sea;
	VERTEX.y += swash + breaker(depth, p) * 0.38 * surf;
	slope = tilt * open_sea;
	place = p;
}

void fragment() {
	float away = length(VERTEX);
	float depth = depth_at(on_map);

	// Drobne zmarszczki w trzech skalach; daleko gasną, żeby woda nie migotała.
	vec2 fine = texture(ripples, place * 0.085 + TIME * vec2(0.021, 0.013)).xy - 0.5;
	vec2 middle = texture(ripples, place.yx * 0.031 - TIME * vec2(0.009, 0.012)).xy - 0.5;
	vec2 broad = texture(ripples, place * 0.0085 + TIME * vec2(0.0035, -0.0025)).xy - 0.5;
	vec2 bumps = fine * mix(0.55, 0.0, smoothstep(20.0, 160.0, away))
			+ middle * mix(0.65, 0.12, smoothstep(60.0, 420.0, away)) + broad * 0.38;
	bumps *= mix(0.55, 1.0, smoothstep(0.0, 2.5, depth));
	vec3 wave = normalize(vec3(bumps.x - slope.x, 1.0, -bumps.y - slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wave, 0.0)).xyz);

	// Piana: na czole przyboju, na linii brzegu i na najwyższych grzbietach.
	float lace = texture(foam_texture, place * 0.095 + bumps * 0.10 + TIME * vec2(0.006, 0.004)).r;
	float lace_big = texture(foam_texture, place.yx * 0.034 - TIME * 0.003).r;
	float pattern = lace * 0.65 + lace_big * 0.45;
	float wash = breaker(depth, place) * surf;
	float edge = smoothstep(0.55 + 0.2 * sin(TIME * 0.75 + place.x * 0.02), 0.0, depth) * surf;
	float caps = smoothstep(0.42, 0.75, crest + (lace_big - 0.5) * 0.3);
	float where = wash * 1.45 + edge * 0.72 + caps * 0.34;
	float foam = smoothstep(1.0 - where, 1.6 - where, pattern + 0.2) * smoothstep(0.02, 0.35, where);
	foam = clamp(foam * foam_amount, 0.0, 1.0);

	// Płytka woda przepuszcza piasek, głęboka pochłania światło.
	float murky = 1.0 - exp(-max(depth, 0.0) * 0.30);
	vec3 deep = mix(deep_color, open_color, smoothstep(0.36, 0.49, length(on_map) / island_size));
	vec3 water = mix(shallow_color, deep, murky);
	water += vec3(0.02, 0.16, 0.14) * smoothstep(0.1, 0.8, crest);

	// Odbicie liczymy z łagodniejszej powierzchni, bo ostre zmarszczki dawały twarde plamy.
	vec3 calm = normalize((VIEW_MATRIX * vec4(normalize(wave + vec3(0.0, 0.9, 0.0)), 0.0)).xyz);
	float facing = max(dot(calm, VIEW), 0.0);
	float mirror = (0.03 + 0.72 * pow(1.0 - facing, 4.0)) * (1.0 - foam);
	vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, calm), 0.0)).xyz;
	vec3 sky = mix(sky_horizon.rgb, sky_top.rgb, pow(clamp(abs(bounce.y), 0.0, 1.0), 0.55));

	ALBEDO = mix(water * (1.0 - mirror), vec3(0.93, 0.97, 0.98), foam);
	EMISSION = sky * mirror + water * sky_horizon.rgb * 0.22 * (1.0 - foam);
	ALPHA = clamp(mix(0.30, 0.98, smoothstep(0.0, 4.0, depth)) + mirror * 0.6 + foam * 0.9, 0.0, 1.0)
			* smoothstep(-0.55, -0.12, depth + foam * 0.2);
	ROUGHNESS = mix(mix(0.09, 0.28, smoothstep(40.0, 500.0, away)), 0.85, foam);
	SPECULAR = 0.55;
}
