shader_type spatial;
// The hall along the south edge of the pit: the stone of the house with a border around it, a kerb,
// and the road where the taxis stop. See ConcourseView.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "floor_pattern.gdshaderinc"

uniform int pattern = 0;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 strip_color : source_color = vec3(0.6, 0.45, 0.2);
uniform vec3 band_color : source_color = vec3(0.1, 0.12, 0.25);
uniform float gloss = 0.7;
// Where the hall begins, and how deep it is.
uniform float edge = 44.0;
uniform float hall = 9.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

float between(float value, float from, float to, float soft) {
	return smoothstep(from - soft, from + soft, value) * smoothstep(to + soft, to - soft, value);
}

void fragment() {
	vec2 spot = at.xz;
	float into = spot.y - edge;
	float cloud = noise(spot * 0.55) * 0.6 + noise(spot * 2.7) * 0.4;
	float soft = fwidth(spot.x) + fwidth(spot.y) + 0.004;
	vec3 color;
	float rough = 0.85;
	if (facing.y < 0.5) {
		color = band_color * (0.8 + 0.3 * cloud);
	} else if (into < hall) {
		vec2 stone = floor_pattern(pattern, spot);
		color = mix(low, high, clamp(cloud * 0.5 + stone.y * 0.5, 0.0, 1.0)) * 1.06;
		// A border of dark stone between two lines of brass runs along both sides.
		float rim = min(into - 0.24, hall - into);
		color = mix(color, band_color, between(rim, 0.3, 0.86, soft * 0.5) * 0.92);
		float line_of = max(between(rim, 0.2, 0.26, soft * 0.5), between(rim, 0.9, 0.96, soft * 0.5));
		vec2 tile = vec2(abs(fract(spot.x) - 0.5), abs(rim - 0.58));
		line_of = max(line_of, smoothstep(0.2 + soft, 0.2 - soft, tile.x + tile.y));
		// A field of stars where nobody queues, one for every eight steps.
		vec2 off = vec2(abs(fract(spot.x / 8.0) - 0.5) * 8.0, abs(into - hall * 0.55));
		line_of = max(line_of, between(off.x + off.y, 1.5, 1.6, soft) + between(off.x + off.y, 0.0, 0.5, soft));
		color = mix(color, strip_color, line_of * 0.9);
		color *= 1.0 - 0.45 * stone.x * (1.0 - line_of);
		rough = 1.0 - gloss + 0.3 * cloud;
	} else if (into < hall + 0.4) {
		color = vec3(0.55, 0.54, 0.5) * (0.85 + 0.2 * cloud);
	} else {
		float across = into - hall - 0.4;
		color = vec3(0.055, 0.058, 0.065) * (0.8 + 0.5 * cloud);
		color *= 0.9 + 0.2 * noise(spot * 19.0);
		float stops = between(across, 0.16, 0.24, soft) * step(0.18, fract(spot.x * 0.5));
		float lane = between(across, 2.5, 2.6, soft) * step(0.5, fract(spot.x * 0.25));
		color = mix(color, vec3(0.75, 0.73, 0.66), max(stops, lane) * (0.6 + 0.4 * cloud));
	}
	vec3 glow = vec3(0.0);
	turn_grey(color, glow);
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
}
