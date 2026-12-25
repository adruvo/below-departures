// Materials shared by everything that art/blender builds. The number comes from UV2 y, the list
// is MAT in art/blender/kit.py.

global uniform float view_time;
global uniform float night;
// 1 for players who want less motion: nothing blinks, pulses or rattles.
global uniform float calm;

// What signals are made of, the same as in palette.gd. Nothing else in the hall has these colors.
const vec3 ALARM = vec3(1.0, 0.033, 0.016);
const vec3 SUSPECT = vec3(0.76, 0.044, 0.645);

// Goes from 0 to 1 and back, `speed` in radians a second.
float pulse_of(float speed) {
	return mix(0.5 + 0.5 * sin(view_time * speed), 0.75, calm);
}

// The colour the player has given the house. Alpha 0: nobody has painted yet.
global uniform vec4 house : source_color;
// What takes it on: the skirts of all belts, deep enough for bags to stay the brightest things down
// here, the cream of rails and machines, softly, and the yellow of vehicles and gear.
const vec3 SKIRT = vec3(0.0343, 0.0343, 0.0369);
const vec3 CREAM = vec3(0.730, 0.701, 0.631);
const vec3 GEAR = vec3(1.0, 0.539, 0.0137);

float likeness(vec3 color, vec3 other, float room) {
	return (1.0 - smoothstep(room, room * 3.0, distance(color, other))) * house.a;
}

vec3 painted(vec3 color) {
	vec3 soft = CREAM * mix(vec3(1.0), house.rgb * 1.6, 0.6);
	vec3 result = mix(color, house.rgb * 0.5, likeness(color, SKIRT, 0.004));
	result = mix(result, soft, likeness(color, CREAM, 0.02));
	return mix(result, house.rgb, likeness(color, GEAR, 0.02));
}

const int PAINT = 0;
const int METAL = 1;
const int RUBBER = 2;
const int BELT = 3;
const int LAMP = 4;
const int GLASS = 5;
const int CLOTH = 6;
const int SHELL = 7;
const int SYMBOL = 8;
const int ARM = 9;
const int SCREEN = 10;
const int HAZARD = 11;
const int STRAP = 12;
const int WINDOW = 13;
const int BRICK = 14;
const int WOOD = 15;
const int CAR = 16;
// Becomes CLOTH or SHELL in `dress`, see walk.gdshaderinc.
const int CLOTHES = 17;
// The pointer of signs that watch the way ahead, and its dark rim.
const int VANE = 18;
const int VANE_BACK = 19;
// The pole of a hold bar, and its dark rings.
const int BOOM = 20;
const int BOOM_BACK = 21;

struct Surface {
	vec3 albedo;
	vec3 emission;
	float roughness;
	float metallic;
	float specular;
};

float hash(vec2 at) {
	vec3 mixed = fract(vec3(at.xyx) * 0.1031);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	float top = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x);
	float bottom = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x);
	return mix(top, bottom, part.y);
}

// Flat position on the side a surface faces, so that patterns lie on walls and floors alike.
vec2 flat_on(vec3 at, vec3 facing) {
	vec3 side = abs(facing);
	if (side.y > side.x && side.y > side.z) {
		return at.xz;
	}
	return side.x > side.z ? at.zy : at.xy;
}

// `at` is a position that moves with the thing, `facing` its normal in the same space.
Surface surface_of(int kind, vec3 color, vec3 at, vec3 facing, float flash) {
	vec2 spot = flat_on(at, facing);
	// From far away the grain of a surface is finer than a pixel.
	vec2 grain = fwidth(spot);
	bool is_near = max(grain.x, grain.y) < 0.12;
	float cloud = is_near ? noise(spot * 3.1) * 0.6 + noise(spot * 11.0) * 0.4 : 0.5;
	Surface s;
	s.albedo = (kind == PAINT ? painted(color) : color) * (0.93 + 0.1 * cloud);
	s.emission = vec3(0.0);
	s.roughness = 0.42 + 0.2 * cloud;
	s.metallic = 0.0;
	s.specular = 0.5;
	if (kind == METAL) {
		float brushed = is_near ? noise(spot * vec2(6.0, 90.0)) : 0.5;
		s.metallic = 0.92;
		s.roughness = 0.28 + 0.22 * brushed;
	} else if (kind == RUBBER || kind == STRAP) {
		s.roughness = 0.82;
		s.specular = 0.3;
	} else if (kind == CLOTH) {
		s.albedo *= 0.92 + 0.12 * (is_near ? noise(spot * 70.0) : 0.5);
		s.roughness = 0.9;
		s.specular = 0.2;
	} else if (kind == SHELL) {
		s.roughness = 0.26 + 0.18 * cloud;
	} else if (kind == LAMP) {
		s.emission = color * (1.6 + 7.0 * flash);
		s.roughness = 0.3;
	} else if (kind == SCREEN) {
		float lines = step(0.35, hash(floor(vec2(spot.y * 26.0, view_time * 0.6))));
		s.albedo = vec3(0.02);
		s.emission = color * (0.9 + 0.7 * lines);
		s.roughness = 0.15;
	} else if (kind == HAZARD) {
		float stripe = step(0.5, fract((spot.x + spot.y) * 5.0));
		s.albedo = mix(vec3(0.018), vec3(0.42, 0.3, 0.09), stripe) * (0.9 + 0.12 * cloud);
	} else if (kind == WINDOW) {
		s.roughness = 0.08;
		s.metallic = 0.4;
		s.emission = vec3(1.0, 0.66, 0.32) * 1.5 * night;
	} else if (kind == BRICK) {
		vec2 at_brick = spot * vec2(2.6, 6.4);
		at_brick.x += 0.5 * mod(floor(at_brick.y), 2.0);
		vec2 rim = abs(fract(at_brick) - 0.5);
		// Single bricks fade into one color before they are as small as a pixel.
		float seen = 1.0 - smoothstep(0.035, 0.09, max(grain.x, grain.y));
		float joint = smoothstep(0.42, 0.47, rim.y) + smoothstep(0.455, 0.48, rim.x);
		float mortar = mix(0.3, joint, seen);
		s.albedo *= 0.72 + 0.5 * mix(0.5, hash(floor(at_brick)), seen);
		s.albedo = mix(s.albedo, vec3(0.34, 0.29, 0.23), min(mortar, 1.0) * 0.75);
		s.roughness = 0.88;
		s.specular = 0.25;
	} else if (kind == WOOD) {
		// The grain runs along whatever is longer in the model, which for planks is up or across.
		float grain_line = is_near ? noise(vec2(spot.x * 24.0, spot.y * 2.2)) : 0.5;
		float ring = is_near ? smoothstep(0.62, 0.9, noise(vec2(spot.x * 9.0 + 4.0, spot.y * 0.9))) : 0.2;
		s.albedo *= (0.78 + 0.36 * grain_line) * (1.0 - 0.25 * ring);
		s.roughness = 0.62 + 0.15 * grain_line;
		s.specular = 0.32;
	} else if (kind == GLASS) {
		s.roughness = 0.05;
	}
	return s;
}

// The rubber of a belt. `run` counts tiles along the way and moves with the belt. The faster its
// kind, the paler is its `paint`, and the more arrows it has.
Surface belt_surface(vec3 paint, float across, float run, float detail) {
	float arrows = 1.0 + step(0.02, paint.r) + step(0.06, paint.r);
	Surface s = surface_of(RUBBER, vec3(0.024, 0.026, 0.031) * (0.4 + arrows * 0.6), vec3(across, 0.0, run), vec3(0.0, 1.0, 0.0), 0.0);
	float rib = smoothstep(0.35, 0.5, abs(fract(run * 10.0) - 0.5));
	s.albedo *= mix(1.0, 0.7 + 0.75 * rib, detail);
	// Pale arrows once a tile show the way and the speed.
	float along = fract(run) - 0.5 + abs(across - 0.5) * 0.36;
	float last = (arrows - 1.0) * 0.5;
	along -= clamp(round(along / 0.17 + last), 0.0, arrows - 1.0) * 0.17 - last * 0.17;
	float arrow = smoothstep(0.05, 0.035, abs(along)) * smoothstep(0.3, 0.27, abs(across - 0.5));
	s.albedo = mix(s.albedo, vec3(0.3, 0.3, 0.28), arrow * (0.5 + arrows * 0.12));
	s.roughness = 0.68;
	return s;
}
