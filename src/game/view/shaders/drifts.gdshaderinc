// Soft clouds of noise for fog, land and water. Needs surface.gdshaderinc for nothing but time.

// The hash in surface.gdshaderinc runs out of digits some fields away from the airport.
float far_hash(vec2 at) {
	vec3 mixed = fract(vec3(at.xyx) * 0.1031);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float far_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * part * (part * (part * 6.0 - 15.0) + 10.0);
	float top = mix(far_hash(cell), far_hash(cell + vec2(1.0, 0.0)), part.x);
	float bottom = mix(far_hash(cell + vec2(0.0, 1.0)), far_hash(cell + vec2(1.0, 1.0)), part.x);
	return mix(top, bottom, part.y);
}

// Every octave lies at another angle, or the eye would find the grid of the noise.
float drift(vec2 spot, vec2 quick) {
	return far_noise(mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * spot) * 0.52
			+ far_noise(mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * (spot * 2.3 - quick) + 7.0) * 0.31
			+ far_noise(mat2(vec2(0.95, 0.3), vec2(-0.3, 0.95)) * (spot * 5.3 - quick * 2.0) + 19.0) * 0.17;
}
