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
		vec2 tile = abs(fract(spot) - 0.5);
		float gap = smoothstep(0.485, 0.495, max(tile.x, tile.y));
		float check = mod(floor(spot.x) + floor(spot.y), 2.0);
		color = mix(vec3(0.6, 0.57, 0.51), vec3(0.5, 0.48, 0.44), check) * (0.92 + 0.1 * cloud);
		color *= 1.0 - 0.3 * gap;
		rough = 0.22 + 0.15 * cloud;
	} else {
		vec2 plate = abs(fract(spot / 3.0) - 0.5) * 3.0;
		float joint = smoothstep(1.46, 1.49, max(plate.x, plate.y));
		vec3 concrete = mix(vec3(0.27, 0.275, 0.28), vec3(0.37, 0.37, 0.36), cloud);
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
		vec3 grass = mix(vec3(0.075, 0.17, 0.035), vec3(0.17, 0.29, 0.06), cloud);
		grass *= 0.65 + 0.6 * noise(spot * 26.0);
		// Mown in stripes.
		grass *= 0.9 + 0.16 * step(0.5, fract(spot.x * 0.16));
		float edge = max(taxiway - 2.6 - spot.y, max(spot.x - east + 0.6, terminal.x + 1.0 - spot.x));
		float green = smoothstep(-0.04, 0.04, edge + (noise(spot * 5.0) - 0.5) * 0.12);
		color = mix(concrete, grass, green);
	}
	vec3 glow = vec3(0.0);
	turn_grey(color, glow);
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
