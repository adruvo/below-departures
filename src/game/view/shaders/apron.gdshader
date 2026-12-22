shader_type spatial;
// The ground upstairs: concrete with stand markings and a taxiway, grass around it, tiles
// inside the terminal. Positions are in the world, the pit begins at z = 0 and x = 0.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"

uniform vec4 stands[8];
uniform int stand_count = 0;
uniform float taxiway = -17.0;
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
// Floor of the terminal, in tiles or in planks.
uniform vec3 hall_low : source_color;
uniform vec3 hall_high : source_color;
uniform float hall_planks = 0.0;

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

void fragment() {
	vec2 spot = at.xz;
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
	} else if (indoors) {
		vec2 plank = vec2(spot.x * 0.34 + 0.5 * mod(floor(spot.y * 3.0), 3.0), spot.y * 3.0);
		vec2 field = mix(spot, plank, hall_planks);
		vec2 tile = abs(fract(field) - 0.5);
		float gap = smoothstep(0.485, 0.495, max(tile.x, tile.y));
		float check = mix(mod(floor(spot.x) + floor(spot.y), 2.0), hash(floor(plank)), hall_planks);
		color = mix(hall_high, hall_low, check) * (0.92 + 0.1 * cloud);
		color *= 1.0 - 0.3 * gap;
		rough = 0.22 + 0.15 * cloud;
	} else {
		vec2 plate = abs(fract(spot / 3.0) - 0.5) * 3.0;
		float joint = smoothstep(1.46, 1.49, max(plate.x, plate.y));
		vec3 concrete = mix(slab_low, slab_high, cloud);
		concrete *= 1.0 - 0.35 * joint;
		concrete *= 0.96 + 0.08 * hash(floor(spot / 3.0));
		float paint = 0.0;
		vec3 paint_color = vec3(0.85, 0.5, 0.02);
		for (int index = 0; index < stand_count; index++) {
			vec2 local = spot - stands[index].xy;
			float inside = step(taxiway, spot.y) * step(spot.y, -2.4);
			paint = max(paint, line(local.x, 0.07) * inside);
			paint = max(paint, line(length(local - vec2(0.0, -4.2)) - 0.32, 0.05));
			// Red lines keep vehicles away from the wings.
			float box = max(abs(local.x) - 3.75, abs(local.y + 6.0) - 4.6);
			float red = line(box, 0.05) * step(0.4, fract((spot.x + spot.y) * 0.8));
			concrete = mix(concrete, vec3(0.62, 0.06, 0.04), red * 0.85);
			// Oil.
			concrete *= 1.0 - 0.3 * smoothstep(0.7, 0.0, length(local - vec2(0.3, -5.6))) * cloud;
		}
		paint = max(paint, line(abs(spot.y - taxiway) - 0.12, 0.05) * step(terminal.x, spot.x));
		concrete = mix(concrete, paint_color, paint * (0.7 + 0.3 * cloud));
		float road = line(spot.y + 1.75, 0.04) * step(0.5, fract(spot.x * 0.5));
		concrete = mix(concrete, vec3(0.75), road * step(0.0, spot.x));
		// The wind leaves snow in long drifts, and wheels keep the way to the stands free.
		float drift = noise(spot * vec2(0.22, 0.75)) * 0.65 + noise(spot * vec2(0.9, 2.6)) * 0.35;
		concrete = mix(concrete, cover_color, smoothstep(1.02 - cover, 1.16 - cover, drift + 0.25 * joint));
		float puddle = smoothstep(1.0 - 0.5 * wet, 1.2 - 0.5 * wet, noise(spot * 0.6 + 3.0)) * step(0.01, wet);
		concrete *= 1.0 - 0.45 * puddle - 0.15 * wet;
		rough = mix(rough - 0.35 * wet, 0.04, puddle);
		vec3 land = mix(land_low, land_high, cloud);
		land *= mix(0.95, 0.65, step(0.01, mown)) + mix(0.1, 0.6, step(0.01, mown)) * noise(spot * 26.0);
		land *= 1.0 - step(0.01, mown) * (0.1 - 0.16 * step(0.5, fract(spot.x * mown)));
		float edge = max(taxiway - 2.6 - spot.y, max(spot.x - east + 0.6, terminal.x + 1.0 - spot.x));
		float green = smoothstep(-0.04, 0.04, edge + (noise(spot * 5.0) - 0.5) * 0.12);
		color = mix(concrete, land, green);
		rough = mix(rough, 0.9, green);
		// Water: darker with depth, foam where it meets the land, waves that glitter.
		float shore = water_from - spot.y + 0.35 * sin(spot.x * 0.5 + view_time * 0.35) * step(0.5, water_from - taxiway + 6.0);
		float water = smoothstep(0.0, 0.08, shore);
		float swell = noise(spot * vec2(0.9, 2.4) + vec2(view_time * 0.25, view_time * 0.4));
		float ripple = noise(spot * vec2(3.0, 7.0) - vec2(view_time * 0.5, view_time * 0.2));
		vec3 sea = mix(water_color * 1.35, water_color * 0.8, smoothstep(0.0, 4.0, shore)) * (0.75 + 0.5 * swell);
		sea += (0.2 + water_color) * smoothstep(0.78, 0.95, ripple * 0.6 + swell * 0.5);
		sea = mix(sea, vec3(0.9), smoothstep(0.32, 0.12, shore) * (0.45 + 0.55 * ripple));
		color = mix(color, sea, water);
		rough = mix(rough, 0.12 + 0.2 * ripple, water);
	}
	vec3 glow = vec3(0.0);
	turn_grey(color, glow);
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
