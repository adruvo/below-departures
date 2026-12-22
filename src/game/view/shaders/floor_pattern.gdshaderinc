// What the floor of a hall is laid with. Needs surface.gdshaderinc.

float joint_of(vec2 part, vec2 size, float width) {
	vec2 rim = (0.5 - abs(part - 0.5)) * size;
	float soft = max(fwidth(rim.x), fwidth(rim.y));
	return 1.0 - smoothstep(width, width + 0.012 + min(soft, 0.2), min(rim.x, rim.y));
}

// x is how much of a joint there is, y a shade of its own for every stone.
vec2 floor_pattern(int pattern, vec2 spot) {
	if (pattern == 1) {
		// Rows of slabs, each row shifted, each slab as long as it likes.
		float row = floor(spot.y / 1.0);
		float along = spot.x / 1.7 + hash(vec2(row, 3.0)) * 5.0;
		float slab = floor(along);
		float cut = 0.18 * (hash(vec2(slab, row)) - 0.5);
		float part = fract(along);
		float is_next = step(1.0 + cut, part + 0.09);
		return vec2(joint_of(vec2(fract(part - cut), fract(spot.y)), vec2(1.7, 1.0), 0.02), hash(vec2(slab + is_next, row + 7.0)));
	}
	if (pattern == 2) {
		return vec2(joint_of(fract(spot * 2.0), vec2(0.5), 0.012), hash(floor(spot * 2.0)));
	}
	if (pattern == 3) {
		vec2 stones = vec2(spot.x * 2.6, spot.y * 4.2);
		stones.x += 0.5 * mod(floor(stones.y), 2.0);
		return vec2(joint_of(fract(stones), vec2(0.38, 0.24), 0.018), hash(floor(stones)));
	}
	if (pattern == 4) {
		// Terrazzo: chips of every size in big plates between thin strips.
		vec2 plate = spot / 2.0;
		float chips = step(0.62, noise(spot * 9.0)) * 0.5 + step(0.66, noise(spot * 21.0 + 5.0)) * 0.5;
		return vec2(joint_of(fract(plate), vec2(2.0), 0.02) * 0.8, 0.35 * hash(floor(plate)) + 0.65 * chips);
	}
	if (pattern == 5) {
		// Stars of two squares, and the crosses between them.
		vec2 cell = floor(spot);
		vec2 part = fract(spot) - 0.5;
		vec2 tilted = vec2(part.x + part.y, part.x - part.y) * 0.7071;
		float edge = min(max(abs(part.x), abs(part.y)), max(abs(tilted.x), abs(tilted.y)));
		float soft = max(fwidth(spot.x), fwidth(spot.y));
		float seam = 1.0 - smoothstep(0.012, 0.03 + min(soft, 0.2), abs(edge - 0.345));
		float is_star = step(edge, 0.345);
		return vec2(seam, is_star * (0.55 + 0.45 * hash(cell)) + (1.0 - is_star) * 0.25 * hash(floor(spot + 0.5)));
	}
	return vec2(joint_of(fract(spot / 4.0), vec2(4.0), 0.015), 0.5);
}

// Iron bars over a warm duct: x the iron, y the glow between the bars. `rim` is the distance to
// the next field without a grate.
vec2 floor_grate(vec2 spot, float rim) {
	float iron = step(0.06, rim);
	float frame = iron * (1.0 - step(0.15, rim));
	float cross_bar = step(abs(fract(spot.y) - 0.5), 0.05);
	float gap = step(0.5, fract(spot.x * 5.0)) * (1.0 - cross_bar);
	return vec2(iron, iron * (1.0 - frame) * gap);
}
