// Daylight in the hall: a share of the open sky everywhere, sun where a window of the roof lets it
// in. The roof itself is never drawn. See RoofLight.

// What is left of the light of the day in the shade, and what a window adds to that.
global uniform vec3 below_shade;
global uniform vec3 below_window;
// The same for a bag, which has to keep the color of its flight: never darker, only a little brighter.
global uniform vec2 below_bag;
// By day the lamps are weak beside the windows, on everything but the bags.
global uniform float below_lamps;
// How often the picture of the roof fits into a field, and how far the light of a window moves over
// the floor for every field it falls.
global uniform vec4 roof_way;
global uniform sampler2D roof_windows : filter_linear_mipmap, repeat_enable;
// Per field: x something stands there, y there is a roof.
global uniform sampler2D hall_map : filter_linear_mipmap, repeat_disable;
// How dark the floor is under and beside what stands on it.
global uniform float contact;

const float ROOF_HEIGHT = 6.0;
const float EAVES = 4.6;
const float SILL = 2.4;

// 1 inside of the hall, 0 beside and above it.
float under_roof(vec3 world) {
	vec2 inside = step(vec2(-0.6), world.xz) * step(world.xz, floor_size + 0.6);
	return inside.x * inside.y * (1.0 - smoothstep(SILL, EAVES, is_upstairs(world) ? world.y - deck : world.y));
}

float roof_sun(vec3 world) {
	return texture(roof_windows, (world.xz + roof_way.zw * (ROOF_HEIGHT - world.y)) * roof_way.xy).r;
}

// The share of the light of the day that reaches a thing.
vec3 daylight(vec3 world) {
	return mix(vec3(1.0), below_shade + below_window * roof_sun(world), under_roof(world));
}

// For things that may stand in a yard in the open.
vec3 daylight_or_sky(vec3 world) {
	float roof = textureLod(hall_map, world.xz / floor_size, 0.0).g;
	return mix(vec3(1.0), daylight(world), roof);
}

float bag_light(vec3 world) {
	return mix(1.0, below_bag.x + below_bag.y * roof_sun(world), under_roof(world));
}

// White steel in the sun would outshine the bags on it. What stands around in the hall gets brighter
// only as far as this share of a white tag on a bag, and slower the nearer it comes to that.
const float MODEST = 0.5;

vec3 modest_daylight(vec3 world, vec3 albedo) {
	vec3 light = daylight(world);
	float bright = dot(albedo * light, vec3(0.2126, 0.7152, 0.0722));
	float most = MODEST * below_bag.x;
	float knee = most * 0.45;
	float room = most - knee;
	float over = max(bright - knee, 0.0);
	float kept = min(bright, knee) + room * (1.0 - exp(-over / room));
	return light * mix(1.0, kept / max(bright, 0.001), under_roof(world));
}

vec3 modest_or_sky(vec3 world, vec3 albedo) {
	float roof = textureLod(hall_map, world.xz / floor_size, 0.0).g;
	return mix(vec3(1.0), modest_daylight(world, albedo), roof);
}

// Dark rims around machines and along the walls, on the floor only.
float contact_shade(vec2 spot) {
	vec2 at = spot / floor_size;
	float near = 0.62 * textureLod(hall_map, at, 0.0).r + 0.38 * textureLod(hall_map, at, 1.7).r;
	float wall = exp(-min(spot.x, spot.y) * 0.6);
	return (1.0 - contact * near) * (1.0 - 0.8 * contact * wall);
}
