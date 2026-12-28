shader_type sky;
// Niebo o każdej porze: chmury, zachód słońca, księżyc, gwiazdy, zorza i meteory.
// Wszystkie wartości ustawia skrypt DayCycle.

uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform vec3 top_color : source_color = vec3(0.16, 0.40, 0.82);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.86, 0.95);
uniform vec3 glow_color : source_color = vec3(1.0, 0.5, 0.2);
uniform float night = 0.0;
uniform float dusk = 0.0;
uniform float star_turn = 0.0;
uniform float clouds = 0.5;
uniform float aurora = 0.6;
uniform float overcast = 0.0;
uniform float flash = 0.0;
uniform float bolt_angle = 0.0;
uniform float rainbow = 0.0;
uniform vec3 rainbow_center = vec3(0.0, -0.2, -1.0);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Cztery meteory: xyz to kierunek głowy lub ogona, w głowy to jasność.
uniform vec4 meteor_head[4];
uniform vec4 meteor_tail[4];

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float star_layer(vec3 dir, float size, float amount, float time) {
	vec3 p = dir * size;
	vec3 cell = floor(p);
	vec3 rnd = hash3(cell);
	if (rnd.x > amount) {
		return 0.0;
	}
	vec3 center = cell + 0.25 + 0.5 * hash3(cell + 7.0);
	float shine = pow(rnd.y, 3.0) * 1.6 + 0.25;
	float twinkle = 0.72 + 0.28 * sin(time * (1.5 + rnd.z * 4.0) + rnd.y * 40.0);
	return smoothstep(0.20, 0.0, length(p - center)) * shine * twinkle;
}

vec3 starry_sky(vec3 dir, float time) {
	float c = cos(star_turn);
	float s = sin(star_turn);
	vec3 d = vec3(dir.x * c - dir.y * s, dir.x * s + dir.y * c, dir.z);
	vec3 color = vec3(0.85, 0.92, 1.0) * star_layer(d, 42.0, 0.16, time);
	color += vec3(1.0, 0.88, 0.72) * star_layer(d.zxy, 75.0, 0.13, time) * 0.7;
	// Droga Mleczna: jasny pas z ciemnymi smugami pyłu.
	float band = dot(d, normalize(vec3(0.45, 0.35, 0.82)));
	float dust = texture(noise, d.xy * 0.55 + d.z * 0.3).r;
	float milky = exp(-band * band * 20.0) * smoothstep(0.25, 0.85, dust);
	color += mix(vec3(0.20, 0.17, 0.42), vec3(0.62, 0.55, 0.72), dust) * milky * 0.55;
	color += vec3(0.8, 0.85, 1.0) * star_layer(d.yzx, 120.0, 0.35, time) * milky;
	return color;
}

vec3 aurora_light(vec3 dir, float time) {
	float north = smoothstep(0.1, 0.75, -dir.z);
	float side = dir.x / max(-dir.z, 0.15);
	float wave = texture(noise, vec2(side * 0.16 + time * 0.004, time * 0.0025)).r;
	float low = 0.20 + (wave - 0.5) * 0.42;
	float rays = texture(noise, vec2(side * 1.3 + wave, time * 0.012)).r;
	float up = dir.y - low;
	float curtain = smoothstep(0.0, 0.035, up) * exp(-up * 5.5) * (0.35 + rays);
	return mix(vec3(0.10, 0.95, 0.55), vec3(0.55, 0.22, 0.95), smoothstep(0.03, 0.34, up)) * curtain * north;
}

// Łuk 42 stopnie od swojego środka, naprzeciw słońca, czerwony na zewnątrz.
vec3 rainbow_light(vec3 dir) {
	float band = (acos(clamp(dot(dir, rainbow_center), -1.0, 1.0)) - 0.733) / 0.036;
	vec3 hue = vec3(1.0) - smoothstep(0.0, 0.55, abs(vec3(band) - vec3(0.55, 0.0, -0.55)));
	return hue * smoothstep(0.0, 0.08, dir.y);
}

// Poszarpana linia od chmur do ziemi.
float bolt(vec3 dir) {
	vec2 way = vec2(cos(bolt_angle), sin(bolt_angle));
	float ahead = dot(dir.xz, way);
	float side = dot(dir.xz, vec2(-way.y, way.x)) / max(ahead, 0.05);
	float path = (texture(noise, vec2(dir.y * 0.9, bolt_angle)).r - 0.5) * 0.45;
	path += (texture(noise, vec2(dir.y * 5.0, bolt_angle + 0.3)).r - 0.5) * 0.09;
	float gap = abs(side - path);
	return (smoothstep(0.007, 0.001, gap) + 0.3 * smoothstep(0.07, 0.0, gap))
			* step(0.0, ahead) * smoothstep(0.55, 0.4, dir.y);
}

void sky() {
	vec3 dir = EYEDIR;
	float up = max(dir.y, 0.0);
	vec3 color = mix(horizon_color, top_color, pow(up, 0.55));

	float to_sun = max(dot(dir, sun_dir), 0.0);
	float to_moon = max(dot(dir, moon_dir), 0.0);
	float above = smoothstep(-0.02, 0.03, dir.y);

	// Łuna zachodu i wschodu rozlana wzdłuż horyzontu.
	vec2 flat_dir = normalize(dir.xz + 1e-5);
	float toward = dot(flat_dir, normalize(sun_dir.xz + 1e-5)) * 0.5 + 0.5;
	color = mix(color, glow_color, dusk * exp(-up * 4.5) * pow(toward, 2.0) * 0.9);
	color += vec3(0.55, 0.16, 0.38) * dusk * exp(-pow((up - 0.24) * 5.0, 2.0)) * toward * 0.5;

	if (AT_CUBEMAP_PASS) {
		COLOR = color;
	} else {
		if (night > 0.01) {
			color += starry_sky(dir, TIME) * night * above * smoothstep(0.0, 0.22, dir.y);
			color += aurora_light(dir, TIME) * night * aurora * above;
			for (int i = 0; i < 4; i++) {
				vec3 along = meteor_tail[i].xyz - meteor_head[i].xyz;
				float t = clamp(dot(dir - meteor_head[i].xyz, along) / max(dot(along, along), 1e-5), 0.0, 1.0);
				float gap = length(dir - meteor_head[i].xyz - along * t);
				float trail = smoothstep(0.0045 * (1.0 - t * 0.8), 0.0, gap) * pow(1.0 - t, 1.6);
				float head = smoothstep(0.013, 0.0, length(dir - meteor_head[i].xyz));
				color += (vec3(0.8, 0.92, 1.0) * trail * 1.5 + vec3(1.0, 0.95, 0.8) * head) * meteor_head[i].w;
			}
		}

		// Słońce i księżyc.
		color += glow_color * pow(to_sun, 60.0) * 0.45 * above + vec3(1.0, 0.95, 0.8) * pow(to_sun, 900.0) * above;
		color = mix(color, vec3(1.0, 0.97, 0.86), smoothstep(0.9990, 0.9994, to_sun) * above);
		float moon = smoothstep(0.9982, 0.9985, to_moon) * above;
		if (moon > 0.0) {
			vec3 right = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.01)));
			vec2 face = vec2(dot(dir, right), dot(dir, cross(right, moon_dir))) / 0.058;
			float craters = texture(noise, face * 0.23 + 0.4).r;
			float round_shade = sqrt(max(1.0 - dot(face, face), 0.0));
			color = mix(color, vec3(0.95, 0.95, 0.88) * mix(0.62, 1.05, craters) * (0.6 + 0.4 * round_shade), moon);
		}
		color += vec3(0.45, 0.58, 0.9) * (pow(to_moon, 90.0) * 0.38 + pow(to_moon, 8.0) * 0.10) * night * above;

		// Chmury na dwóch warstwach szumu, podświetlone od strony słońca lub księżyca.
		if (dir.y > 0.015 && clouds + overcast > 0.0) {
			vec2 uv = dir.xz / (dir.y + 0.16) * 0.13;
			float big = texture(noise, uv + TIME * vec2(0.0011, 0.0004)).r;
			float small = texture(noise, uv * 3.1 - TIME * vec2(0.0009, 0.0013)).r;
			float body = big * 0.72 + small * 0.28;
			float cover = smoothstep(0.72 - clouds * 0.3, 0.92 - clouds * 0.26, body) * smoothstep(0.015, 0.2, dir.y);
			float thick = smoothstep(0.5, 0.85, body);
			vec3 bright = mix(vec3(1.0), mix(vec3(1.0, 0.72, 0.58), glow_color, toward * 0.6), dusk);
			vec3 shade = mix(vec3(0.80, 0.86, 0.94), vec3(0.42, 0.28, 0.45), dusk);
			vec3 lit = mix(bright, shade, thick * 0.75);
			vec3 dark = vec3(0.035, 0.05, 0.10) + vec3(0.22, 0.28, 0.42) * pow(to_moon, 6.0) * (1.0 - thick * 0.6);
			// Pełne zachmurzenie: jedna szara warstwa z ciemniejszymi kłębami.
			float sheet = overcast * smoothstep(0.015, 0.10, dir.y);
			vec3 heavy = mix(horizon_color, top_color, 0.35 + 0.65 * thick) * mix(1.12, 0.74, body);
			float covered = mix(cover * mix(0.9, 0.72, night), 1.0, sheet);
			color = mix(color, mix(mix(lit, dark, night), heavy, sheet), covered);
		}
		if (rainbow > 0.01) {
			color += rainbow_light(dir) * rainbow * 0.30;
		}
		if (flash > 0.01) {
			color += vec3(0.85, 0.88, 1.0) * bolt(dir) * flash * above;
		}
		// Pod horyzontem jest kolor mgły, więc morze łączy się z niebem.
		COLOR = mix(horizon_color, color, smoothstep(-0.01, 0.02, dir.y));
	}
}
