shader_type spatial;
// The ground upstairs: concrete with stand markings and a taxiway, grass around it, tiles
// inside the terminal. Positions are in the world, the pit begins at z = 0 and x = 0.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "aurora.gdshaderinc"

// Unused ones are zero.
uniform vec4 stands[24];
uniform int stand_count = 0;
uniform float taxiway = -17.3;
// The middle of the road around the stands: west, north, east, south. See RampRoad.
uniform vec4 road = vec4(-1.0, -13.3, 40.0, -1.1);
uniform float road_corner = 2.4;
const float ROAD_HALF = 0.95;
// What a puddle shows of the sky.
const vec3 PUDDLE_SKY = vec3(0.075, 0.095, 0.115);
// West edge of the concrete and south wall of the terminal.
uniform vec2 terminal = vec2(-14.0, 0.0);
uniform float east = 44.0;
uniform vec3 slab_low : source_color;
uniform vec3 slab_high : source_color;
// What grows or lies around the concrete, and how wide it is mown, 0 for not at all.
uniform vec3 land_low : source_color;
uniform vec3 land_high : source_color;
uniform float mown = 0.0;
// Snow blown over the concrete, puddles on it.
uniform float cover = 0.0;
uniform vec3 cover_color : source_color = vec3(1.0);
uniform float wet = 0.0;
// North of this line there is water.
uniform float water_from = -1000.0;
uniform vec3 water_color : source_color = vec3(0.1, 0.3, 0.4);
// Pools and ponds in the land: middle x and z, half their width and depth. 0 wide for none.
uniform vec4 pools[8];
uniform vec3 pool_color : source_color = vec3(0.03, 0.03, 0.025);
// Flowers in drifts over the land, how much of it they cover.
uniform vec3 bloom_color : source_color = vec3(0.4, 0.2, 0.4);
uniform float bloom = 0.0;
// Ripples that the wind leaves in sand.
uniform float ripples = 0.0;
// Middle of a runway that crosses the land from west to east, with lights along both sides.
uniform float runway = -1000.0;
uniform vec3 runway_color : source_color = vec3(0.06, 0.062, 0.066);
uniform vec3 runway_light : source_color = vec3(1.0, 0.72, 0.36);
// Yard at the level of the pit, east of it: its stones and what the lines between them are.
uniform vec3 yard_low : source_color = vec3(0.5);
uniform vec3 yard_high : source_color = vec3(0.6);
// How much of the water is a sheet of ice, and how much snow the wind drives over the ground.
uniform float frozen = 0.0;
uniform float blowing = 0.0;
// How much of a city on the far side glitters on the water at night.
uniform float city = 0.0;
// Northern lights over the land, see AuroraView.
uniform float aurora = 0.0;
uniform vec3 aurora_low : source_color = vec3(0.2, 1.0, 0.6);
uniform vec3 aurora_high : source_color = vec3(0.6, 0.3, 1.0);
// Floor of the terminal, in tiles or in planks.
uniform vec3 hall_low : source_color;
uniform vec3 hall_high : source_color;
uniform float hall_planks = 0.0;
// Rows where lines stand upstairs, the length of the hall, and the color of its band and carpets.
uniform vec4 openings = vec4(-100.0);
uniform float hall_long = 20.0;
uniform vec3 hall_band : source_color = vec3(0.3);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

float line(float distance_to, float half_width) {
	float soft = fwidth(distance_to) + 0.004;
	return 1.0 - smoothstep(half_width - soft, half_width + soft, abs(distance_to));
}

// How deep a spot lies in the nearest pool: 1 in the middle, 0 at the shore, less on land.
float pool_at(vec2 spot) {
	float deep = -1.0;
	float wave = (noise(spot * 0.8) - 0.5) * 0.5 + (noise(spot * 2.6) - 0.5) * 0.2;
	for (int index = 0; index < 8; index++) {
		if (pools[index].z > 0.0) {
			deep = max(deep, 1.0 - length((spot - pools[index].xy) / pools[index].zw) + wave);
		}
	}
	return deep;
}

const float RUNWAY_HALF = 2.7;

// Plates of ice: x is a number for each plate, y the distance to the crack around it.
vec2 plates(vec2 spot) {
	vec2 cell = floor(spot);
	float nearest = 8.0;
	float second = 8.0;
	float plate = 0.0;
	for (int step = 0; step < 9; step++) {
		vec2 other = cell + vec2(float(step % 3 - 1), float(step / 3 - 1));
		float far = length(other + 0.15 + 0.7 * vec2(even_hash(other), even_hash(other + 17.0)) - spot);
		if (far < nearest) {
			second = nearest;
			nearest = far;
			plate = even_hash(other + 5.0);
		} else {
			second = min(second, far);
		}
	}
	return vec2(plate, second - nearest);
}

void fragment() {
	vec2 spot = at.xz;
	vec3 glow = vec3(0.0);
	float cloud = noise(spot * 0.4) * 0.5 + noise(spot * 2.1) * 0.3 + noise(spot * 17.0) * 0.2;
	vec3 color;
	float rough = 0.88;
	bool indoors = spot.x < 0.0 && spot.y > terminal.y && spot.x > terminal.x;
	if (facing.y < 0.5) {
		// The cut through the ground: slab, gravel, clay, stones.
		float depth = 5.0 - at.y + 0.18 * noise(vec2(at.x + at.z, at.y) * 1.6);
		vec2 wall = vec2(at.x + at.z, at.y);
		color = depth < 0.42 ? vec3(0.36, 0.36, 0.35)
				: depth < 0.8 ? vec3(0.2, 0.18, 0.15) * (0.6 + 0.9 * noise(wall * 16.0))
				: depth < 2.7 ? vec3(0.28, 0.15, 0.075) : vec3(0.15, 0.095, 0.065);
		color *= 0.75 + 0.35 * noise(wall * vec2(2.0, 7.0));
		float stone = smoothstep(0.74, 0.8, noise(wall * 2.3 + 3.0)) * step(0.8, depth);
		color = mix(color, vec3(0.3, 0.29, 0.27), stone);
	} else if (at.y < 1.0) {
		vec2 stone = spot * vec2(0.8, 1.6);
		stone.x += 0.5 * mod(floor(stone.y), 2.0);
		vec2 rim = abs(fract(stone) - 0.5);
		float gap = max(smoothstep(0.47, 0.49, rim.x), smoothstep(0.45, 0.475, rim.y));
		color = mix(yard_low, yard_high, 0.5 * cloud + 0.5 * hash(floor(stone))) * (1.0 - 0.35 * gap);
		float sand = smoothstep(0.55, 0.8, noise(spot * 0.35) * 0.7 + noise(spot * 1.9) * 0.3);
		color = mix(color, mix(land_low, land_high, cloud), sand * step(0.01, ripples));
	} else if (indoors) {
		vec2 plank = vec2(spot.x * 0.34 + 0.5 * mod(floor(spot.y * 3.0), 3.0), spot.y * 3.0);
		vec2 field = mix(spot, plank, hall_planks);
		vec2 tile = abs(fract(field) - 0.5);
		float gap = smoothstep(0.485, 0.495, max(tile.x, tile.y));
		float check = mix(mod(floor(spot.x) + floor(spot.y), 2.0), hash(floor(plank)), hall_planks);
		color = mix(hall_high, hall_low, check) * (0.92 + 0.1 * cloud);
		// Slabs that were not cut from the same stone, and a grain in them.
		color *= 0.94 + 0.12 * hash(floor(field * vec2(0.5, 0.5)) + 3.0);
		color *= 1.0 - 0.3 * gap;
		rough = 0.22 + 0.15 * cloud;
		// A band runs around the hall, a carpet leads from every door to the desks.
		vec2 rim = vec2(min(spot.x - terminal.x - 1.0, -spot.x), min(spot.y, hall_long - spot.y));
		float inward = min(rim.x, rim.y);
		float band = line(inward - 0.62, 0.09) + 0.6 * line(inward - 0.84, 0.025);
		color = mix(color, mix(hall_high, hall_band, 0.8), min(band, 1.0) * step(0.0, rim.x));
		vec4 beside = abs(abs(spot.y - openings) - 1.1);
		float way = min(min(beside.x, beside.y), min(beside.z, beside.w));
		float carpet = smoothstep(0.42, 0.4, way) * smoothstep(-12.75, -12.7, spot.x) * smoothstep(-2.3, -2.35, spot.x);
		vec3 wool = mix(mix(hall_low, hall_high, 0.6), hall_band, 0.42) * 0.8 * (0.85 + 0.25 * noise(spot * 30.0));
		wool = mix(wool, hall_band * 0.9, line(way - 0.34, 0.025));
		color = mix(color, wool, carpet);
		rough = mix(rough, 0.95, carpet);
	} else {
		vec2 plate = abs(fract(spot / 3.0) - 0.5) * 3.0;
		vec2 number = floor(spot / 3.0);
		float joint = smoothstep(1.46, 1.49, max(plate.x, plate.y));
		vec3 concrete = mix(slab_low, slab_high, cloud);
		// Plates of different age. Some were poured again, a few in two halves.
		float age = even_hash(number + 41.0);
		float half_joint = step(0.86, age) * line(plate.x * sign(fract(spot.x / 3.0) - 0.5), 0.02);
		concrete *= 0.87 + 0.2 * age + 0.1 * step(0.86, age);
		// The rim of a plate is worn, water ran out of the joints.
		concrete *= 1.0 - 0.13 * smoothstep(1.05, 1.5, max(plate.x, plate.y)) * noise(spot * 1.7);
		concrete *= 1.0 - 0.42 * max(joint, half_joint);
		// The road all vehicles take around the stands, and the yard before their garage.
		vec2 ring_half = (road.zw - road.xy) * 0.5;
		vec2 corner = abs(spot - road.xy - ring_half) - ring_half + road_corner;
		float ring = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - road_corner;
		vec2 yard_off = abs(spot - vec2(-5.2, -2.35)) - vec2(4.3, 2.2);
		float yard_far = max(yard_off.x, yard_off.y);
		float on_road = smoothstep(ROAD_HALF + 0.04, ROAD_HALF - 0.04, abs(ring) + (noise(spot * 5.0) - 0.5) * 0.06);
		on_road = max(on_road, smoothstep(0.04, -0.04, yard_far));
		vec3 asphalt = mix(slab_low, vec3(dot(slab_low, vec3(0.33))), 0.4) * (0.42 + 0.16 * cloud);
		asphalt *= 0.92 + 0.16 * noise(spot * 23.0);
		// It is patched here and there.
		asphalt *= 1.0 - 0.16 * step(0.8, even_hash(floor(spot * vec2(0.45, 0.9)) + 5.0));
		concrete = mix(concrete, asphalt, on_road * 0.86);
		float worn = 0.45 + 0.55 * smoothstep(0.25, 0.6, noise(spot * 3.1) * 0.6 + noise(spot * 11.0) * 0.4);
		// Wheels leave rubber on the taxiway and on the way to every stand.
		float streak = 0.55 + 0.45 * noise(spot * vec2(1.3, 0.5));
		float rubber = line(abs(spot.y - taxiway) - 0.55, 0.13) * step(terminal.x, spot.x) * 0.3 * noise(spot * vec2(0.5, 6.0));
		float paint = 0.0;
		vec3 paint_color = vec3(0.85, 0.5, 0.02);
		for (int index = 0; index < stand_count; index++) {
			vec2 local = spot - stands[index].xy;
			if (abs(local.x) > 6.0 || stands[index].x == 0.0) {
				continue;
			}
			float inside = step(taxiway, spot.y) * step(spot.y, -2.4);
			paint = max(paint, line(local.x, 0.07) * inside);
			paint = max(paint, line(length(local - vec2(0.0, -4.2)) - 0.32, 0.05));
			float main_wheels = line(abs(local.x) - 0.5, 0.12) * smoothstep(-6.8, -8.4, local.y);
			float nose_wheel = line(local.x, 0.1) * smoothstep(-4.4, -5.4, local.y);
			// They come around a bend from the taxiway.
			float bend = line(abs(length(local - vec2(-5.0, taxiway + 5.0)) - 5.0) - 0.5, 0.11);
			bend *= step(-5.0, local.x) * step(local.y, taxiway + 5.0);
			rubber = max(rubber, max(max(main_wheels, nose_wheel) * step(taxiway + 5.0, spot.y), bend) * 0.34 * streak);
			// Red lines keep vehicles away from the wings. Neighbours share one.
			float box = max(abs(local.x) - 3.0, abs(local.y + 7.2) - 4.6);
			float red = line(box, 0.05) * step(0.4, fract((spot.x + spot.y) * 0.8));
			concrete = mix(concrete, vec3(0.62, 0.06, 0.04), red * 0.85 * worn);
			// Oil.
			concrete *= 1.0 - 0.35 * smoothstep(0.75, 0.0, length(local - vec2(0.3, -5.6))) * cloud;
			concrete *= 1.0 - 0.3 * smoothstep(0.5, 0.0, length((local - vec2(-1.5, -4.4)) * vec2(1.0, 1.6)));
		}
		concrete *= 1.0 - rubber * (1.0 - 0.5 * on_road);
		paint = max(paint, line(abs(spot.y - taxiway) - 0.12, 0.05) * step(terminal.x, spot.x));
		concrete = mix(concrete, paint_color, paint * worn * (1.0 - 0.55 * on_road));
		// White at the rim of the road, dashes in its middle, and bars where people cross.
		float white = line(abs(ring) - ROAD_HALF + 0.12, 0.03);
		white = max(white, line(ring, 0.035) * step(0.5, fract((spot.x + spot.y) * 0.5)));
		white *= step(0.0, yard_far);
		concrete = mix(concrete, vec3(0.75), white * worn * 0.8);
		// The wind leaves snow in long drifts, and wheels keep the way to the stands free.
		float drift = noise(spot * vec2(0.22, 0.75)) * 0.65 + noise(spot * vec2(0.9, 2.6)) * 0.35;
		if (blowing > 0.0) {
			drift = even_noise(spot * vec2(0.22, 0.75)) * 0.65 + even_noise(spot * vec2(0.9, 2.6)) * 0.35;
		}
		concrete = mix(concrete, cover_color, smoothstep(1.02 - cover, 1.16 - cover, drift + 0.25 * joint));
		// Rain stands where the plates sank: a sharp shore, the sky in the middle, damp ground around it.
		// Rain stays where a slab has sunk: long and flat along its joints, damp far around, no hard shore.
		float depth = noise(spot * vec2(0.24, 0.62) + 3.0) * 0.78 + noise(spot * vec2(0.9, 2.1)) * 0.22;
		depth += 0.07 * joint + 0.36 * wet - 1.0;
		float puddle = smoothstep(0.02, 0.12, depth) * step(0.01, wet);
		concrete *= 1.0 - 0.15 * wet - 0.34 * smoothstep(-0.16, 0.05, depth) * step(0.01, wet);
		concrete = mix(concrete, PUDDLE_SKY, puddle * 0.7);
		rough = mix(rough - 0.35 * wet, 0.04, puddle);
		vec3 land = mix(land_low, land_high, cloud);
		land *= mix(0.95, 0.65, step(0.01, mown)) + mix(0.1, 0.6, step(0.01, mown)) * noise(spot * 26.0);
		land *= 1.0 - step(0.01, mown) * (0.1 - 0.16 * step(0.5, fract(spot.x * mown)));
		// Drifts of flowers, denser towards their middle.
		float drifts = noise(spot * vec2(0.24, 0.34) + 9.0) * 0.6 + noise(spot * 0.9) * 0.4;
		float flowers = smoothstep(1.0 - bloom, 1.12 - bloom, drifts) * (0.55 + 0.45 * step(0.42, noise(spot * 7.0)));
		land = mix(land, bloom_color * (0.7 + 0.6 * noise(spot * 13.0)), flowers * step(0.01, bloom));
		float ripple_line = sin(spot.y * 7.0 + spot.x * 1.6 + 3.5 * noise(spot * 0.5) + 1.2 * noise(spot * 1.7));
		land *= 1.0 + ripples * ripple_line * (0.4 + 0.6 * noise(spot * 0.3 + 4.0));
		// The shore of a pool is dark and wet, its water lies still.
		float pool = pool_at(spot);
		land = mix(land, pool_color * 1.4 + land * 0.25, smoothstep(-0.3, 0.0, pool) * 0.75);
		land = mix(land, pool_color * (0.8 + 0.3 * noise(spot * 1.2 + view_time * 0.06)), smoothstep(-0.02, 0.05, pool));
		float strip = abs(spot.y - runway);
		float paved = smoothstep(RUNWAY_HALF + 0.05, RUNWAY_HALF - 0.05, strip + (noise(spot * 4.0) - 0.5) * 0.12);
		vec3 tarmac = runway_color * (0.8 + 0.5 * cloud);
		tarmac = mix(tarmac, vec3(0.7), line(spot.y - runway, 0.11) * step(0.42, fract(spot.x / 5.0)) * (0.6 + 0.4 * cloud));
		tarmac = mix(tarmac, vec3(0.7), line(strip - RUNWAY_HALF + 0.35, 0.06) * 0.8);
		tarmac *= 1.0 - 0.3 * smoothstep(1.3, 0.2, abs(strip - 0.7)) * noise(spot * vec2(0.3, 5.0));
		land = mix(land, tarmac, paved);
		vec2 bulb = vec2((fract(spot.x / 3.0) - 0.5) * 3.0, strip - RUNWAY_HALF - 0.2);
		float shine = exp(-dot(bulb, bulb) * 5.0) * 0.5 + smoothstep(0.14, 0.09, length(bulb)) * 3.0;
		float edge = max(taxiway - 2.6 - spot.y, max(spot.x - east + 0.6, terminal.x + 1.0 - spot.x));
		float green = smoothstep(-0.04, 0.04, edge + (noise(spot * 5.0) - 0.5) * 0.12);
		color = mix(concrete, land, green);
		glow = runway_light * shine * green * (0.35 + 1.1 * night) * (1.0 - paved);
		rough = mix(rough, mix(0.9, 0.06, smoothstep(-0.02, 0.05, pool)), green);
		// Water: darker with depth, foam where it meets the land, waves that glitter.
		float shore = water_from - spot.y + 0.35 * sin(spot.x * 0.5 + view_time * 0.35) * step(0.5, water_from - taxiway + 6.0);
		float water = smoothstep(0.0, 0.08, shore);
		float swell = noise(spot * vec2(0.9, 2.4) + vec2(view_time * 0.25, view_time * 0.4));
		float ripple = noise(spot * vec2(3.0, 7.0) - vec2(view_time * 0.5, view_time * 0.2));
		if (city > 0.0) {
			swell = even_noise(spot * vec2(0.9, 2.4) + vec2(view_time * 0.25, view_time * 0.4));
			ripple = even_noise(spot * vec2(3.0, 7.0) - vec2(view_time * 0.5, view_time * 0.2));
		}
		vec3 sea = mix(water_color * 1.35, water_color * 0.8, smoothstep(0.0, 4.0, shore)) * (0.75 + 0.5 * swell);
		sea += (0.2 + water_color) * smoothstep(0.78, 0.95, ripple * 0.6 + swell * 0.5);
		sea = mix(sea, vec3(0.9), smoothstep(0.32, 0.12, shore) * (0.45 + 0.55 * ripple));
		float sea_rough = 0.12 + 0.2 * ripple;
		if (frozen > 0.0 && water > 0.0) {
			vec2 bent = spot * vec2(0.2, 0.3) + 0.35 * even_noise(spot * 0.7);
			vec2 plate = plates(bent);
			float crack = smoothstep(0.05, 0.015, plate.y);
			float ridge = smoothstep(0.17, 0.05, plate.y) * (1.0 - crack);
			float dusting = smoothstep(0.3, 0.75, even_noise(spot * vec2(0.3, 0.9) + 9.0) * 0.6 + plate.x * 0.55);
			vec3 ice = mix(water_color * (0.75 + 0.6 * plate.x), cover_color, max(dusting * 0.85, ridge * 0.8));
			ice = mix(ice, water_color * 0.16, crack);
			sea = mix(sea, ice, frozen);
			sea_rough = mix(sea_rough, mix(0.12, 0.8, dusting), frozen);
		}
		if (city > 0.0 && water > 0.0) {
			// Each lamp over there draws a long line towards the eye, broken up by the waves.
			float bent = spot.x * 1.25 + 0.22 * sin(spot.y * 2.3 + view_time * 0.9) + 0.12 * sin(spot.y * 5.1 - view_time * 1.3);
			float lane = floor(bent);
			float across = (fract(bent) - 0.5) * 2.0;
			float lit = pow(even_hash(vec2(lane, 2.0)), 3.0);
			float broken = smoothstep(0.42, 0.7, even_noise(vec2(bent * 1.3 + lane * 7.0, spot.y * 4.5 - view_time * 0.7)));
			float reach = mix(5.0, 16.0, even_hash(vec2(lane, 6.0)));
			vec3 tint = mix(vec3(1.0, 0.6, 0.2), vec3(0.4, 0.6, 1.0), step(0.78, even_hash(vec2(lane, 9.0))));
			glow += tint * lit * exp(-across * across * 7.0) * (0.12 + 0.88 * broken) * smoothstep(17.0 - reach, 19.0, shore) * 2.2 * city * night * water;
		}
		color = mix(color, sea, water);
		rough = mix(rough, sea_rough, water);
		if (blowing > 0.0) {
			// Long veils of snow run over the ground, close to it.
			vec2 wind = vec2(spot.x * 0.28 - view_time * 0.85, spot.y * 1.5 + 0.8 * sin(spot.x * 0.21 + view_time * 0.13));
			float veil = smoothstep(0.52, 0.86, even_noise(wind) * 0.65 + even_noise(wind * vec2(2.3, 2.1) + 5.0) * 0.35);
			color = mix(color, cover_color, veil * blowing);
		}
		if (aurora > 0.0 && night > 0.0) {
			glow += color * aurora_shine(spot, aurora_low, aurora_high) * aurora * night;
		}
	}
	turn_grey(color, glow);
	ALBEDO = color;
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
