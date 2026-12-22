shader_type spatial;
// The land or the sea around the block that the airport stands on, as far as the eye can see.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "drifts.gdshaderinc"

// The block: x and z of its corner and of the corner across.
uniform vec4 block;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
// A second growth in drifts, and how much of the land it covers.
uniform vec3 patch_color : source_color = vec3(0.3);
uniform float patches = 0.0;
// Fields of farmers with hedges between them, 0 for none.
uniform float farms = 0.0;
// Ripples and long waves of sand or snow.
uniform float ripples = 0.0;
// Fog that lies on the land and grows with the distance.
uniform float mist = 0.0;
uniform vec3 mist_color : source_color = vec3(0.82);
// Water from this far away from the block on. -1 for none.
uniform float shore = -1.0;
uniform vec3 water_color : source_color = vec3(0.1, 0.25, 0.3);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 spot = at.xz;
	vec2 out_of = max(max(block.xy - spot, spot - block.zw), vec2(0.0));
	float away = length(out_of);
	float cloud = drift(spot * 0.17, vec2(0.0));
	vec3 color = mix(low, high, cloud);
	color *= 0.9 + 0.2 * far_noise(spot * 9.0);
	float drifts = drift(spot * 0.16 + 9.0, vec2(0.0));
	color = mix(color, patch_color * (0.75 + 0.5 * far_noise(spot * 5.0)), smoothstep(1.0 - patches, 1.14 - patches, drifts) * step(0.01, patches));
	if (farms > 0.0) {
		vec2 turned = vec2(spot.x * 0.95 + spot.y * 0.31, spot.y * 0.95 - spot.x * 0.31) / vec2(26.0, 17.0);
		turned.x += 0.37 * floor(turned.y);
		vec2 rim = (0.5 - abs(fract(turned) - 0.5)) * vec2(26.0, 17.0);
		float crop = far_hash(floor(turned));
		vec3 field = mix(color, mix(high * vec3(1.18, 1.08, 0.85), low * 0.8, crop), 0.6);
		field *= 0.94 + 0.12 * step(0.5, fract((crop > 0.5 ? rim.x : rim.y) * 0.7));
		float hedge = smoothstep(0.75, 0.45, min(rim.x, rim.y) + far_noise(spot * 1.8) * 0.4);
		color = mix(color, mix(field, low * 0.42, hedge), farms);
	}
	float long_wave = far_noise(spot * vec2(0.035, 0.07) + 3.0);
	float line = sin(spot.y * 2.6 + spot.x * 0.7 + 5.0 * far_noise(spot * 0.2) + 1.5 * far_noise(spot * 0.8));
	color *= 1.0 + ripples * (line * 0.45 * smoothstep(0.2, 0.7, long_wave) + (long_wave - 0.5) * 1.3);
	float rough = 0.95;
	if (shore >= 0.0) {
		float wash = away - shore + 0.5 * sin(spot.x * 0.3 + spot.y * 0.24 + view_time * 0.35) + 1.6 * (far_noise(spot * 0.22) - 0.5) * step(0.5, shore);
		float water = smoothstep(0.0, 0.12, wash + step(shore, 0.01));
		float swell = drift(spot * vec2(0.26, 0.5) + vec2(view_time * 0.1, view_time * 0.16), vec2(0.0));
		float ripple = drift(spot * vec2(0.8, 1.7) - vec2(view_time * 0.25, view_time * 0.1), vec2(0.0));
		vec3 sea = mix(water_color * 1.5, water_color * 0.72, smoothstep(0.0, 14.0, wash)) * (0.8 + 0.4 * swell);
		sea += (0.12 + water_color * 0.6) * smoothstep(0.62, 0.8, ripple * 0.6 + swell * 0.5);
		sea = mix(sea, vec3(0.85), smoothstep(0.7, 0.1, abs(wash - 0.35)) * (0.3 + 0.5 * ripple));
		color = mix(color, sea, water);
		rough = mix(rough, 0.18 + 0.25 * ripple, water);
	}
	if (mist > 0.0) {
		float bank = drift(spot * vec2(0.05, 0.09) - vec2(view_time * 0.03, 0.0), vec2(0.0));
		float veil = clamp(away / 60.0, 0.0, 1.0) * 0.7 + smoothstep(0.38, 0.75, bank) * 0.65;
		color = mix(color, mist_color, mist * clamp(veil, 0.0, 1.0));
	}
	// The block stands on the ground: a dark line where they meet.
	color *= 0.55 + 0.45 * smoothstep(0.0, 1.6, away);
	// Moonlight, so that the country does not sink into black.
	vec3 glow = color * vec3(0.05, 0.085, 0.16) * night * (1.0 + 0.7 * mist);
	turn_grey(color, glow);
	ALBEDO = color;
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
