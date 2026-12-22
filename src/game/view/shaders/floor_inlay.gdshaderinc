// What is laid into the floor of a hall besides its stones: an ornament under every lamp, a
// frieze around every piece of land. `soft` is the width of a pixel in the same measure as the
// position. The answers are how much there is of the first and of the second color.

float within(float distance_to, float soft) {
	return smoothstep(soft, -soft, distance_to);
}

float ring_of(float radius, float middle, float half_width, float soft) {
	return within(abs(radius - middle) - half_width, soft);
}

vec2 turned(vec2 at, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(at.x * c - at.y * s, at.x * s + at.y * c);
}

// Distance to a star with `points` tips at `outer` and notches at `inner`.
float star_edge(vec2 at, float points, float outer, float inner) {
	float sector = TAU / points;
	float angle = mod(atan(at.y, at.x) + sector * 0.5, sector) - sector * 0.5;
	vec2 folded = length(at) * vec2(cos(angle), abs(sin(angle)));
	vec2 tip = vec2(outer, 0.0);
	vec2 notch = inner * vec2(cos(sector * 0.5), sin(sector * 0.5));
	vec2 along = normalize(notch - tip);
	return dot(folded - tip, vec2(along.y, -along.x));
}

// 1 compass, 2 tiled flower, 3 knitted star, 4 rings of the sixties, 5 star of two squares.
// `at` goes from -1 to 1.
vec2 ornament(int kind, vec2 at, float soft) {
	float radius = length(at);
	if (kind == 1) {
		float tips = within(star_edge(at, 4.0, 0.98, 0.2), soft);
		float between = within(star_edge(turned(at, PI * 0.25), 4.0, 0.62, 0.2), soft) * (1.0 - tips);
		float rim = ring_of(radius, 0.76, 0.035, soft) * (1.0 - tips);
		return vec2(max(tips, rim), between);
	}
	if (kind == 2) {
		float angle = atan(at.y, at.x);
		float petals = within(radius - 0.5 - 0.34 * abs(cos(angle * 4.0)), soft);
		float heart = within(radius - 0.3, soft);
		float rim = ring_of(radius, 0.95, 0.045, soft);
		return vec2(max(petals * (1.0 - heart), rim), heart * (1.0 - within(radius - 0.14, soft)));
	}
	if (kind == 3) {
		vec2 stitch = (floor(at * 9.5) + 0.5) / 9.5;
		float star = step(star_edge(stitch, 8.0, 0.92, 0.42), 0.0);
		float heart = step(abs(stitch.x) + abs(stitch.y), 0.3);
		float gaps = 1.0 - 0.35 * step(0.86, max(fract(at.x * 9.5), fract(at.y * 9.5)));
		return vec2(star * (1.0 - heart), heart) * gaps;
	}
	if (kind == 4) {
		vec2 aside = at - vec2(0.18, -0.12);
		float disc = within(length(aside) - 0.46, soft);
		float rim = max(ring_of(radius, 0.9, 0.05, soft), ring_of(radius, 0.72, 0.022, soft));
		float eye = within(length(aside - vec2(0.1, -0.05)) - 0.17, soft);
		return vec2(max(rim * (1.0 - disc), eye), disc * (1.0 - eye));
	}
	vec2 square = abs(at);
	vec2 tilted = abs(turned(at, PI * 0.25));
	float edge = min(max(square.x, square.y), max(tilted.x, tilted.y));
	float outline = within(edge - 0.68, soft) - within(edge - 0.6, soft);
	float inner = within(edge - 0.5, soft) - within(edge - 0.27, soft);
	float rim = ring_of(radius, 0.97, 0.03, soft);
	return vec2(max(max(outline, rim), within(edge - 0.17, soft)), inner);
}

// `run` counts fields along the frieze, `across` goes from 0 to 1.
vec2 frieze(int kind, float run, float across, float soft) {
	float rails = 1.0 - within(abs(across - 0.5) - 0.42, soft);
	float middle = across - 0.5;
	if (kind == 1) {
		float diamond = within(abs(fract(run * 0.5) - 0.5) * 2.0 + abs(middle) - 0.27, soft);
		return vec2(rails, diamond);
	}
	if (kind == 2) {
		vec2 tile = floor(vec2(run * 3.0, across * 3.0));
		float odd = mod(tile.x + tile.y, 2.0);
		return vec2(odd, (1.0 - odd) * step(1.5, mod(tile.x, 4.0)) * step(0.5, tile.y) * step(tile.y, 1.5));
	}
	if (kind == 3) {
		float wave = abs(fract(run * 0.5) - 0.5) * 2.0;
		float stitch = (floor(wave * 6.0) + 0.5) / 6.0;
		float zigzag = step(abs(across - 0.18 - 0.64 * stitch), 0.13);
		return vec2(max(rails, zigzag), step(abs(across - 0.82 + 0.64 * stitch), 0.07) * (1.0 - zigzag));
	}
	if (kind == 4) {
		float strips = max(rails, within(abs(middle + 0.2) - 0.03, soft));
		float dot_at = length(vec2((fract(run * 0.25) - 0.5) * 4.0, middle - 0.08));
		return vec2(max(strips, ring_of(dot_at, 0.26, 0.05, soft)), within(dot_at - 0.14, soft));
	}
	vec2 star = ornament(5, vec2(fract(run * 1.4) - 0.5, middle / 1.0) * 2.1, soft * 2.0);
	return vec2(max(rails, star.x * within(abs(middle) - 0.4, soft)), star.y * within(abs(middle) - 0.4, soft));
}
