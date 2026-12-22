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
	if (pattern == 10) {
		// Sheets of plywood, four by two, each row shifted by half a sheet, screwed down at the corners.
		vec2 sheet = spot / vec2(4.0, 2.0);
		sheet.x += 0.5 * mod(floor(sheet.y), 2.0);
		vec2 part = fract(sheet);
		float own = hash(floor(sheet));
		vec2 rim = (0.5 - abs(part - 0.5)) * vec2(4.0, 2.0);
		float screw = 1.0 - smoothstep(0.03, 0.05, length(rim - 0.16));
		float wave = noise(vec2(spot.x * 0.5 + own * 30.0, spot.y * 2.6 + own * 11.0));
		float grain = noise(vec2(spot.x * 1.4, spot.y * 13.0 + wave * 9.0));
		return vec2(max(joint_of(part, vec2(4.0, 2.0), 0.018), screw), mix(own, grain, 0.45));
	}
	if (pattern == 11) {
		// Slabs of marble, two by two. A vein ends where its slab ends.
		vec2 slab = floor(spot / 2.0);
		float own = hash(slab);
		vec2 lying = own > 0.5 ? spot.yx : spot;
		float bend = noise(lying * 0.55 + own * 40.0) * 3.4 + noise(lying * 2.3 + own * 9.0) * 0.7;
		float wide_vein = pow(1.0 - abs(sin(lying.x * 0.6 + lying.y * 0.35 + bend * 1.7 + own * 6.0)), 7.0);
		float thin_vein = pow(1.0 - abs(sin(lying.y * 1.1 - lying.x * 0.5 + bend * 2.6 + own * 3.0)), 16.0);
		float veins = 0.55 * wide_vein + 0.45 * thin_vein;
		return vec2(max(joint_of(fract(spot / 2.0), vec2(2.0), 0.004) * 0.6, veins), 0.25 + 0.5 * own);
	}
	return vec2(joint_of(fract(spot / 4.0), vec2(4.0), 0.015), 0.5);
}

// How much of a floor is metal or stone of a second color, let into the pattern.
float floor_inlay(int pattern, vec2 spot) {
	if (pattern == 11) {
		// A net of double lines every eight fields with a diamond where they cross.
		vec2 off = 4.0 - abs(fract(spot / 8.0) - 0.5) * 8.0;
		float soft = fwidth(spot.x) + 0.004;
		float rim = min(off.x, off.y);
		float bar = 1.0 - smoothstep(0.02, 0.02 + soft, abs(rim - 0.22) - 0.02);
		float diamond = off.x + off.y;
		float star = 1.0 - smoothstep(0.03, 0.03 + soft, abs(diamond - 0.95) - 0.03);
		star = max(star, 1.0 - smoothstep(0.34, 0.34 + soft, diamond));
		// The meridian itself runs through the middle of the hall, a notch for every field.
		float way = abs(spot.x - floor_size.x * 0.5);
		float notch = step(way, 0.5) * step(abs(fract(spot.y) - 0.5), 0.05);
		float meridian = max(step(way, 0.1), max(step(abs(way - 0.24), 0.03), notch));
		return max(meridian, max(bar * step(0.95, diamond), star));
	}
	return 0.0;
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
