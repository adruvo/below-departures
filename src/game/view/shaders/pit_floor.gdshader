shader_type spatial;
// Floor of the pit: sealed concrete where the player may build, bare ground where the land is
// still for sale. With `grid` on, the fields show.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

// Per field: 0 solid, 1 for sale, 2 usable.
uniform sampler2D ground : filter_nearest;
uniform float grid = 0.0;
// Fields before the gates, at most eight, x and z. Unused ones lie far away.
uniform vec2 gates[8];
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float use_of(vec2 field) {
	return texture(ground, (clamp(floor(field), vec2(0.0), floor_size - 1.0) + 0.5) / floor_size).r * 255.0;
}

void fragment() {
	vec2 spot = at.xz;
	float cloud = noise(spot * 0.55) * 0.55 + noise(spot * 2.7) * 0.3 + noise(spot * 13.0) * 0.15;
	float usable = step(1.5, use_of(spot));
	// Sealed concrete in big plates.
	vec3 sealed = mix(vec3(0.095, 0.098, 0.105), vec3(0.175, 0.172, 0.168), cloud);
	vec2 plate = abs(fract(spot / 4.0) - 0.5) * 4.0;
	float joint = smoothstep(1.965, 1.99, max(plate.x, plate.y));
	sealed *= 1.0 - 0.45 * joint;
	// Tyre marks and scuffs.
	sealed *= 1.0 - 0.12 * smoothstep(0.55, 0.9, noise(spot * vec2(0.4, 5.0) + 7.0));
	vec3 bare = mix(vec3(0.085, 0.075, 0.066), vec3(0.17, 0.15, 0.13), cloud);
	bare *= 0.7 + 0.5 * noise(spot * 21.0);
	vec3 color = mix(bare, sealed, usable);
	float rough = mix(0.96, 0.26 + 0.3 * cloud + 0.3 * joint, usable);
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
	for (int gate = 0; gate < 8; gate++) {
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
	vec3 glow = vec3(0.0);
	turn_grey(color, glow);
	Surface plain = Surface(color, vec3(0.0), rough, 0.0, 0.45);
	EMISSION = pit_shine(plain, at, vec3(0.0, 1.0, 0.0), mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
}
