// Overlays turn the airport grey, so that only what they show has a color. See FlowOverlay.

#include "floors.gdshaderinc"

global uniform float overlay_share;
global uniform float heat_share;
// Per field, the upper floor below the lower one: the share of the day that a bag stood there, 0 to 1.
global uniform sampler2D heat_map : filter_nearest, repeat_disable;
global uniform vec2 floor_size;
// 0 beside the machine, 1 with the whole hall in sight.
global uniform float overview;

// How much of its light a machine or a floor keeps in the overview. Bags keep all of theirs.
const float BACKGROUND = 0.6;

vec3 step_back(vec3 albedo) {
	return albedo * mix(1.0, BACKGROUND, overview);
}

// White rails, frames and lines on the floor keep still less of it: seen from afar white belongs to
// signs and to the tags on bags.
const float WHITE_LEFT = 0.6;

vec3 step_back_white(vec3 albedo) {
	float white = smoothstep(0.35, 0.65, min(albedo.r, min(albedo.g, albedo.b)));
	return step_back(albedo) * mix(1.0, WHITE_LEFT, white * overview);
}

vec3 heat_color(float value) {
	vec3 cold = mix(vec3(0.03, 0.16, 0.42), vec3(0.03, 0.55, 0.5), smoothstep(0.0, 0.3, value));
	vec3 warm = mix(vec3(1.0, 0.55, 0.03), vec3(1.0, 0.05, 0.02), smoothstep(0.55, 0.9, value));
	return mix(cold, warm, smoothstep(0.25, 0.55, value));
}

void turn_grey(inout vec3 albedo, inout vec3 emission) {
	float light = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	albedo = mix(albedo, vec3(0.01, 0.012, 0.016) + light * 0.13, overlay_share * 0.94);
	emission *= 1.0 - 0.85 * overlay_share;
}

// Only the belts glow: that is where bags stand.
void show_heat(inout vec3 albedo, inout vec3 emission, vec3 world) {
	vec2 field = world.xz + vec2(0.0, is_upstairs(world) ? floor_size.y : 0.0);
	float value = texelFetch(heat_map, ivec2(field), 0).r;
	vec3 color = heat_color(value);
	albedo = mix(albedo, color * 0.5, heat_share);
	emission += color * heat_share * (0.25 + 0.6 * value);
}
