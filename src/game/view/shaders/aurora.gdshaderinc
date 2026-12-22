// The northern lights: where their curtains hang and what they do to the ground below. The
// curtains and the ground ask the same functions, so the light follows them.
// Needs surface.gdshaderinc.

const int CURTAINS = 3;

// Like noise(), but in whole numbers. The other one jumps at the borders of its cells far from the
// middle of the world, which shows on large bright plains.
float even_hash(vec2 cell) {
	uvec2 mixed = uvec2(ivec2(cell)) * uvec2(1597334673u, 3812015801u);
	uint number = (mixed.x ^ mixed.y) * 1597334673u;
	return float(number >> 8u) / 16777215.0;
}

float even_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	float top = mix(even_hash(cell), even_hash(cell + vec2(1.0, 0.0)), part.x);
	float bottom = mix(even_hash(cell + vec2(0.0, 1.0)), even_hash(cell + vec2(1.0, 1.0)), part.x);
	return mix(top, bottom, part.y);
}

// North of the pit by so much is the curtain `index` at `x`.
float curtain_course(float x, int index) {
	float own = float(index);
	return -8.0 - 10.0 * own + 3.0 * sin(x * 0.075 + view_time * 0.09 + own * 2.1)
			+ 1.4 * sin(x * 0.21 - view_time * 0.14 + own * 4.0);
}

// How bright it is there. Whole stretches go dark and come back.
float curtain_power(float x, int index) {
	float own = float(index) * 7.3;
	float stretch = even_noise(vec2(x * 0.055 - view_time * 0.06, own + view_time * 0.03));
	return 0.12 + 1.1 * smoothstep(0.25, 0.7, stretch);
}

vec3 aurora_shine(vec2 spot, vec3 low, vec3 high) {
	vec3 shine = vec3(0.0);
	for (int index = 0; index < CURTAINS; index++) {
		float off = (spot.y - curtain_course(spot.x, index)) / 4.0;
		float ray = 0.7 + 0.6 * even_noise(vec2(spot.x * 0.6 + off, view_time * 0.4 + float(index)));
		float power = curtain_power(spot.x, index) * ray;
		shine += low * power * exp(-off * off);
		shine += high * power * 0.8 * exp(-(off + 1.4) * (off + 1.4));
	}
	return shine;
}
