shader_type spatial;
// Floor of the pit: sealed concrete where the player may build, bare ground where the land is
// still for sale. With `grid` on, the fields show.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"
#include "floor_pattern.gdshaderinc"
#include "floor_inlay.gdshaderinc"

// Per field: 0 solid, 1 for sale, 2 usable.
uniform sampler2D ground : filter_nearest;
// Per field: 1 where warm air comes up through iron bars.
uniform sampler2D warm : filter_nearest;
uniform float grid = 0.0;
// 0 concrete plates, 1 flagstones, 2 square tiles, 3 cobbles, 4 terrazzo, 5 star tiles.
uniform int pattern = 0;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 bare_low : source_color;
uniform vec3 bare_high : source_color;
// How much of the light the sealed floor throws back.
uniform float gloss = 0.7;
// The sign of the airport, painted on the floor long ago.
uniform sampler2D symbols : source_color, filter_linear_mipmap;
uniform int emblem = 0;
uniform vec3 emblem_color : source_color;
// Lines let into the floor, for the patterns that have some.
uniform vec3 strip_color : source_color = vec3(0.6, 0.45, 0.2);
uniform vec2 emblem_at;
uniform float emblem_size = 7.0;
// Fields before the gates, x and z.
uniform vec2 gates[24];
uniform int gate_count = 0;
// What is laid into the floor, see floor_inlay.gdshaderinc: the kind of ornament, 0 for none,
// its two colors and how much of them is left.
uniform int inlay = 0;
uniform vec3 inlay_color : source_color;
uniform vec3 inlay_second : source_color;
uniform float inlay_ink = 0.6;
// How much every other bay between the lamps is darker.
uniform float bay = 0.0;
// The colored way from every gate and every check-in belt into the hall.
uniform vec3 lane_color : source_color;
uniform float lane_ink = 0.0;
uniform float lane_length = 8.0;
// Check-in belts: x, z and the way they go.
uniform vec4 doors[24];
uniform int door_count = 0;
// Pieces of land: corner and size. Each has a frieze of its own.
uniform vec4 rooms[24];
uniform int room_count = 0;
// Where the ceiling is low: corner and size.
uniform vec4 low_ground[24];
uniform int low_count = 0;
// A yard in the open: there is no floor. Corner and size.
uniform vec4 court = vec4(0.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float use_of(vec2 field) {
	return texture(ground, (clamp(floor(field), vec2(0.0), floor_size - 1.0) + 0.5) / floor_size).r * 255.0;
}

float warmth_of(vec2 field) {
	vec2 inside = step(vec2(0.0), field) * step(field, floor_size - 0.001);
	return texture(warm, (floor(field) + 0.5) / floor_size).r * 255.0 * inside.x * inside.y;
}

// Distance to the next field that is not warm, half a field at most.
float warm_rim(vec2 spot) {
	vec2 part = fract(spot);
	float rim = 0.5;
	rim = min(rim, mix(part.x, 1.0, warmth_of(spot - vec2(1.0, 0.0))));
	rim = min(rim, mix(1.0 - part.x, 1.0, warmth_of(spot + vec2(1.0, 0.0))));
	rim = min(rim, mix(part.y, 1.0, warmth_of(spot - vec2(0.0, 1.0))));
	return min(rim, mix(1.0 - part.y, 1.0, warmth_of(spot + vec2(0.0, 1.0))));
}

// How much paint of a way there is. `local` is measured from its door, y into the hall.
float lane_at(vec2 local) {
	float soft = fwidth(local.x) + fwidth(local.y);
	float tip = lane_length - abs(local.x) * 0.6;
	float body = within(max(abs(local.x) - 1.5, max(-local.y, local.y - tip)), soft);
	float rim = body * (1.0 - within(max(abs(local.x) - 1.34, local.y - tip + 0.2), soft));
	float gap = body * (1.0 - within(max(abs(local.x) - 1.22, local.y - tip + 0.36), soft)) * (1.0 - rim);
	return max(body * 0.75, rim) - 0.6 * gap;
}

// Distance to the border of the piece of land around a spot, and the way along that border.
vec2 room_rim(vec2 spot) {
	for (int index = 0; index < room_count; index++) {
		vec2 from = spot - rooms[index].xy;
		vec2 to = rooms[index].zw - from;
		vec2 rim = min(from, to);
		if (rim.x >= 0.0 && rim.y >= 0.0 && rooms[index].z > 0.0) {
			return rim.x < rim.y ? vec2(rim.x, spot.y) : vec2(rim.y, spot.x);
		}
	}
	return vec2(1000.0, 0.0);
}

const float FRIEZE_FROM = 1.65;
const float FRIEZE_WIDTH = 0.75;
const float ORNAMENT = 1.5;

vec3 lay_inlay(vec3 stone, vec2 spot) {
	vec2 lamps = vec2(textureSize(pit_lamps, 0));
	vec2 bays = spot / floor_size * lamps;
	stone *= 1.0 - bay * mod(floor(bays.x) + floor(bays.y), 2.0);
	if (inlay == 0) {
		return stone;
	}
	float soft = max(fwidth(spot.x), fwidth(spot.y));
	vec2 rim = room_rim(spot);
	vec2 laid = vec2(0.0);
	float across = (rim.x - FRIEZE_FROM) / FRIEZE_WIDTH;
	if (across > 0.0 && across < 1.0) {
		laid = frieze(inlay, rim.y, across, soft / FRIEZE_WIDTH);
	} else {
		vec2 middle = (floor(bays) + 0.5) / lamps * floor_size;
		vec2 local = (spot - middle) / ORNAMENT;
		bool is_free = room_rim(middle).x > FRIEZE_FROM + FRIEZE_WIDTH + ORNAMENT * 0.8;
		bool is_beside = distance(middle, emblem_at) > emblem_size * 0.8 + ORNAMENT;
		if (is_free && is_beside && max(abs(local.x), abs(local.y)) < 1.1) {
			laid = ornament(inlay, local, soft / ORNAMENT);
		}
		// A wreath around the emblem.
		float away = distance(spot, emblem_at) / emblem_size;
		float wreath = ring_of(away, 0.655, 0.022, soft / emblem_size);
		wreath = max(wreath, ring_of(away, 0.59, 0.008, soft / emblem_size));
		vec2 round_it = turned(spot - emblem_at, floor(atan(spot.y - emblem_at.y, spot.x - emblem_at.x) / TAU * 16.0 + 0.5) * -TAU / 16.0);
		float rays = within(star_edge((round_it - vec2(emblem_size * 0.76, 0.0)) / vec2(0.55, 0.3), 4.0, 1.0, 0.5), soft);
		laid = max(laid, vec2(wreath, rays));
	}
	float worn = inlay_ink * (0.75 + 0.25 * smoothstep(0.25, 0.6, noise(spot * 3.3) * 0.6 + noise(spot * 11.0) * 0.4));
	stone = mix(stone, inlay_color, laid.x * worn);
	return mix(stone, inlay_second, laid.y * worn);
}

vec3 lay_lanes(vec3 stone, vec2 spot) {
	float way = 0.0;
	for (int index = 0; index < gate_count; index++) {
		way = max(way, lane_at(spot - gates[index] + vec2(0.0, 0.5)));
	}
	for (int index = 0; index < door_count; index++) {
		vec2 from = spot - doors[index].xy;
		vec2 ahead = doors[index].zw;
		way = max(way, lane_at(vec2(from.x * ahead.y - from.y * ahead.x, dot(from, ahead) + 0.5)));
	}
	return mix(stone, lane_color, way * lane_ink * (0.75 + 0.25 * smoothstep(0.3, 0.6, noise(spot * 5.0))));
}

// Thin white lines across the floor and around it where nothing tall can stand.
float low_mark(vec2 spot) {
	float mark = 0.0;
	for (int index = 0; index < low_count; index++) {
		vec2 from = spot - low_ground[index].xy;
		vec2 rim = min(from, low_ground[index].zw - from);
		float inside = step(0.0, min(rim.x, rim.y));
		float stripe = within(abs(fract((spot.x - spot.y) * 0.5) - 0.5) - 0.045, fwidth(spot.x) * 0.5);
		float frame = step(min(rim.x, rim.y), 0.1);
		mark = max(mark, inside * max(stripe * 0.6, frame)) * mix(1.0, WHITE_LEFT, overview);
	}
	return mark;
}

void fragment() {
	vec2 spot = at.xz;
	vec2 in_court = step(court.xy, spot) * step(spot, court.xy + court.zw);
	if (in_court.x * in_court.y > 0.0) {
		discard;
	}
	float cloud = noise(spot * 0.55) * 0.55 + noise(spot * 2.7) * 0.3 + noise(spot * 13.0) * 0.15;
	float usable = step(1.5, use_of(spot));
	vec2 stone = floor_pattern(pattern, spot);
	float joint = stone.x;
	vec3 sealed = mix(low, high, clamp(cloud * 0.6 + stone.y * 0.4, 0.0, 1.0));
	sealed = lay_inlay(sealed, spot);
	if (lane_ink > 0.0) {
		sealed = lay_lanes(sealed, spot);
	}
	// From far away joints are only a net over the bags.
	sealed *= 1.0 - mix(0.45, 0.18, overview) * joint;
	float inlaid = floor_inlay(pattern, spot);
	sealed = mix(sealed, strip_color * (0.8 + 0.4 * cloud), inlaid);
	vec2 on_emblem = (spot - emblem_at) / emblem_size + 0.5;
	if (on_emblem == clamp(on_emblem, 0.0, 1.0)) {
		vec2 place = vec2(float(emblem % 8), float(emblem / 8));
		float ink = textureLod(symbols, (place + on_emblem) / vec2(8.0, 4.0), 0.0).a;
		float rubbed = 0.35 + 0.65 * smoothstep(0.3, 0.6, noise(spot * 3.0) * 0.6 + noise(spot * 14.0) * 0.4);
		sealed = mix(sealed, emblem_color, ink * rubbed * 0.42 * (1.0 - joint));
	}
	// Tyre marks and scuffs.
	sealed *= 1.0 - 0.12 * smoothstep(0.55, 0.9, noise(spot * vec2(0.4, 5.0) + 7.0));
	vec3 bare = mix(bare_low, bare_high, cloud);
	bare *= 0.7 + 0.5 * noise(spot * 21.0);
	vec3 color = mix(bare, sealed, usable);
	float rough = mix(0.96, 1.0 - gloss + 0.3 * cloud * gloss + 0.3 * joint, usable);
	// A painted line runs along the border of the player's land.
	float border = 0.0;
	for (int side = 0; side < 4; side++) {
		vec2 way = side == 0 ? vec2(0.16, 0.0) : side == 1 ? vec2(-0.16, 0.0) : side == 2 ? vec2(0.0, 0.16) : vec2(0.0, -0.16);
		vec2 near = spot + way;
		if (near.x > 0.0 && near.y > 0.0 && near.x < floor_size.x && near.y < floor_size.y) {
			border = max(border, step(use_of(near), 1.5) * usable);
		}
	}
	color = mix(color, vec3(0.9, 0.5, 0.015) * (0.75 + 0.3 * cloud), border);
	// A walkway along both walls, and a keep-clear box before every gate.
	float worn = 0.55 + 0.45 * smoothstep(0.25, 0.6, noise(spot * 7.0));
	float walk = max(step(abs(spot.x - 1.35), 0.05), step(abs(spot.y - 1.35), 0.05)) * step(1.3, min(spot.x, spot.y));
	color = mix(color, vec3(0.75, 0.73, 0.66), walk * usable * worn * 0.7);
	color = mix(color, vec3(0.8, 0.79, 0.74), low_mark(spot) * usable * worn * 0.75);
	for (int gate = 0; gate < gate_count; gate++) {
		vec2 off = abs(spot - gates[gate] - vec2(0.0, 1.0));
		float inside = step(max(off.x - 0.85, off.y - 0.9), 0.0);
		float stripe = step(0.62, fract((spot.x + spot.y) * 1.6));
		float frame = step(-0.07, max(off.x - 0.85, off.y - 0.9)) * inside;
		color = mix(color, vec3(0.85, 0.5, 0.015), max(stripe * inside * 0.55, frame * 0.9) * usable * worn);
	}
	vec2 edge = abs(fract(spot) - 0.5);
	float width = max(fwidth(spot.x), fwidth(spot.y));
	float lines = smoothstep(0.5 - 0.02 - width, 0.5 - 0.005, max(edge.x, edge.y));
	color = mix(color, vec3(0.75, 0.8, 0.85), lines * grid * usable * 0.5);
	// While somebody builds, a striped rim says that a pillar is in the way.
	if (grid > 0.0 && usable > 0.5) {
		float solid = 0.0;
		for (int side = 0; side < 8; side++) {
			vec2 near = spot + 0.42 * vec2(cos(float(side) * TAU / 8.0), sin(float(side) * TAU / 8.0));
			vec2 inside = step(vec2(0.0), near) * step(near, floor_size - 0.001);
			solid = max(solid, step(use_of(near), 0.5) * inside.x * inside.y);
		}
		float warning = step(0.5, fract((spot.x + spot.y) * 1.3));
		color = mix(color, mix(vec3(0.02), vec3(0.95, 0.55, 0.02), warning), solid * grid);
	}
	vec3 glow = vec3(0.0);
	if (warmth_of(spot) > 0.5 && usable > 0.5) {
		vec2 iron = floor_grate(spot, warm_rim(spot));
		color = mix(color, vec3(0.03, 0.032, 0.036), iron.x);
		rough = mix(rough, 0.45, iron.x);
		glow = vec3(1.0, 0.2, 0.02) * iron.y * (0.95 + 0.15 * sin(view_time * 0.8 + floor(spot.x / 8.0)));
	}
	color = step_back(color) * contact_shade(spot);
	turn_grey(color, glow);
	Surface plain = Surface(color, vec3(0.0), rough, 0.0, 0.45);
	EMISSION = glow + hall_shine(plain, at, vec3(0.0, 1.0, 0.0), mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 light = daylight(at);
	ALBEDO = color * shade_of(at) * light;
	ROUGHNESS = rough;
	// A closed roof is no sky to reflect.
	SPECULAR = 0.45 * min(light.g, 1.0);
}
