// Open country: grass, moor, sand or snow in two tones, a second growth in drifts, long waves of the wind.
// For the land around the block and for the yard inside of it.

#include "drifts.gdshaderinc"

uniform vec3 low : source_color;
uniform vec3 high : source_color;
// A second growth in drifts, and how much of the land it covers.
uniform vec3 patch_color : source_color = vec3(0.3);
uniform float patches = 0.0;
// Ripples and long waves of sand or snow.
uniform float ripples = 0.0;

vec3 open_country(vec2 spot) {
	vec3 color = mix(low, high, drift(spot * 0.17, vec2(0.0)));
	color *= 0.9 + 0.2 * far_noise(spot * 9.0);
	float drifts = drift(spot * 0.16 + 9.0, vec2(0.0));
	vec3 growth = patch_color * (0.75 + 0.5 * far_noise(spot * 5.0));
	return mix(color, growth, smoothstep(1.0 - patches, 1.14 - patches, drifts) * step(0.01, patches));
}

float wind_waves(vec2 spot) {
	float long_wave = far_noise(spot * vec2(0.035, 0.07) + 3.0);
	float line = sin(spot.y * 2.6 + spot.x * 0.7 + 5.0 * far_noise(spot * 0.2) + 1.5 * far_noise(spot * 0.8));
	return 1.0 + ripples * (line * 0.45 * smoothstep(0.2, 0.7, long_wave) + (long_wave - 0.5) * 1.3);
}
