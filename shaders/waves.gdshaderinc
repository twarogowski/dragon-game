// Fale morza. Ten sam wzór liczy scripts/sea/sea.gd: zmieniasz jedno, zmień też drugie.
global uniform float sea_time;

// Fala Gerstnera: ostrzejszy grzbiet niż zwykły sinus.
void add_wave(vec2 p, vec2 dir, float wave_length, float amp, inout vec3 offset, inout vec2 tilt) {
	float k = TAU / wave_length;
	float phase = k * dot(dir, p) - sqrt(9.8 * k) * sea_time;
	offset += vec3(dir.x * amp * 0.8 * cos(phase), amp * sin(phase), dir.y * amp * 0.8 * cos(phase));
	tilt += dir * k * amp * cos(phase);
}

void add_waves(vec2 p, inout vec3 offset, inout vec2 tilt) {
	add_wave(p, vec2(0.80, 0.60), 41.0, 0.34, offset, tilt);
	add_wave(p, vec2(-0.34, 0.94), 27.0, 0.21, offset, tilt);
	add_wave(p, vec2(0.98, -0.20), 18.0, 0.13, offset, tilt);
}
