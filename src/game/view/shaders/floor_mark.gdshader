shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled;
// What years and light left on the floor of the pit: worn ways, zones painted for machines that
// will stand there, daylight from the hall above. It only makes the floor below it darker or
// brighter, so lamps and shadows need no work here. See FloorMarksView.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"

// How the paint changes the stone under it.
uniform vec3 ink : source_color = vec3(1.0, 0.96, 0.88);
uniform float gain = 1.5;
// Daylight on the floor, and the lamps of the hall at night.
uniform vec3 daylight : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 nightlight : source_color = vec3(1.0, 0.8, 0.5);

const int WORN_WAY = 0;
const int ZONE = 1;
const int SKYLIGHT = 2;
const int WORDS = 3;
// A letter mesh has no instance data: everything in it is paint.
uniform bool is_words = false;

const float FRAME = 0.075;
const float CORNER = 1.5;
const float BAR = 1.4;

varying flat int kind;
varying flat vec2 size;
varying flat float skew;
varying vec2 local;
varying vec3 at;

void vertex() {
	kind = is_words ? WORDS : int(INSTANCE_CUSTOM.x + 0.5);
	size = INSTANCE_CUSTOM.yz;
	skew = INSTANCE_CUSTOM.w;
	local = (UV - 0.5) * size;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float inked(float distance_to, float soft) {
	return smoothstep(soft, -soft, distance_to);
}

// A frame with heavy corners and short hazard bars, like a parking lot for something big.
float zone_ink(vec2 half_size, float soft) {
	vec2 from_rim = half_size - abs(local);
	float rim = min(from_rim.x, from_rim.y);
	float dashes = step(fract((from_rim.x > from_rim.y ? local.x : local.y) * 0.5), 0.62);
	float line = inked(abs(rim - 0.2) - FRAME, soft) * dashes;
	float corner = inked(abs(rim - 0.2) - FRAME * 2.0, soft) * step(max(from_rim.x, from_rim.y), CORNER);
	vec2 to_bar = local - vec2(-half_size.x + 0.55, half_size.y - 1.05);
	float bar = step(0.0, to_bar.x) * step(to_bar.x, BAR) * step(0.0, to_bar.y) * step(to_bar.y, 0.5);
	bar *= step(0.5, fract((to_bar.x + to_bar.y) * 2.2));
	return max(max(line, corner), bar) + 0.07 * step(0.2, rim);
}

// Light through a window with bars, bent by the sun, soft where it fell from high up.
float window_light(vec2 half_size) {
	vec2 pane = local;
	pane.y -= pane.x * skew;
	half_size.y -= abs(skew) * half_size.x;
	vec2 share = pane / half_size;
	vec2 fade = smoothstep(vec2(1.0), vec2(0.86), abs(share));
	vec2 bars = abs(fract(share * vec2(1.5, 2.0)) - 0.5);
	float light = smoothstep(0.03, 0.09, min(bars.x * half_size.x / 1.5, bars.y * half_size.y / 2.0));
	return fade.x * fade.y * light * mix(1.0, 0.55, share.x * 0.5 + 0.5);
}

void fragment() {
	float soft = fwidth(at.x) + fwidth(at.z);
	float grain = noise(at.xz * 2.6) * 0.6 + noise(at.xz * 11.0) * 0.4;
	vec3 tint = vec3(1.0);
	if (kind == WORN_WAY) {
		vec2 half_size = size * 0.5;
		float across = abs(local.y) / half_size.y;
		float tip = smoothstep(0.0, 2.4, half_size.x - abs(local.x));
		float edge = noise(at.xz * 0.9) * 0.35;
		// Soles polish the middle and push the dirt aside.
		float trodden = smoothstep(1.0, 0.35, across + edge) * tip;
		float dirt = smoothstep(0.35, 0.75, across + edge) * smoothstep(1.05, 0.75, across + edge * 0.5) * tip;
		float scuffs = smoothstep(0.55, 0.8, noise(vec2(local.x * 1.3, local.y * 7.0) + at.x));
		tint = vec3(1.0 + trodden * (0.16 - 0.16 * scuffs)) * (1.0 - vec3(0.2, 0.21, 0.23) * dirt * (0.5 + grain));
	} else if (kind == SKYLIGHT) {
		vec3 light = mix(daylight * 1.15, nightlight * 0.55, night);
		tint = 1.0 + light * window_light(size * 0.5);
	} else {
		float paint = kind == WORDS ? 0.85 : zone_ink(size * 0.5, soft * 0.5);
		float worn = 0.3 + 0.7 * smoothstep(0.32, 0.55, grain);
		tint = mix(vec3(1.0), ink * gain, paint * worn);
	}
	ALBEDO = mix(tint, vec3(1.0), overlay_share);
}
