shader_type spatial;
// Floor of the pit: sealed concrete where the player may build, bare ground where the land is
// still for sale. With `grid` on, the fields show.

#include "surface.gdshaderinc"

uniform vec2 size = vec2(44.0, 24.0);
// Per field: 0 solid, 1 for sale, 2 usable.
uniform sampler2D ground : filter_nearest;
uniform float grid = 0.0;
// Per field: how long bags stood there, 0 to 1.
uniform sampler2D heat : filter_linear;
uniform float heat_share = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float use_of(vec2 field) {
	return texture(ground, (clamp(floor(field), vec2(0.0), size - 1.0) + 0.5) / size).r * 255.0;
}

vec3 heat_color(float value) {
	vec3 cold = mix(vec3(0.02, 0.05, 0.22), vec3(0.05, 0.5, 0.62), smoothstep(0.0, 0.35, value));
	vec3 warm = mix(vec3(1.0, 0.62, 0.05), vec3(1.0, 0.08, 0.02), smoothstep(0.6, 1.0, value));
	return mix(cold, warm, smoothstep(0.3, 0.62, value));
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
	vec3 bare = mix(vec3(0.12, 0.085, 0.055), vec3(0.25, 0.18, 0.12), cloud);
	bare *= 0.7 + 0.5 * noise(spot * 21.0);
	vec3 color = mix(bare, sealed, usable);
	float rough = mix(0.96, 0.26 + 0.3 * cloud + 0.3 * joint, usable);
	// A painted line runs along the border of the player's land.
	float border = 0.0;
	for (int side = 0; side < 4; side++) {
		vec2 way = side == 0 ? vec2(0.16, 0.0) : side == 1 ? vec2(-0.16, 0.0) : side == 2 ? vec2(0.0, 0.16) : vec2(0.0, -0.16);
		vec2 near = spot + way;
		if (near.x > 0.0 && near.y > 0.0 && near.x < size.x && near.y < size.y) {
			border = max(border, step(use_of(near), 1.5) * usable);
		}
	}
	color = mix(color, vec3(0.9, 0.5, 0.015) * (0.75 + 0.3 * cloud), border);
	vec2 edge = abs(fract(spot) - 0.5);
	float width = max(fwidth(spot.x), fwidth(spot.y));
	float lines = smoothstep(0.5 - 0.02 - width, 0.5 - 0.005, max(edge.x, edge.y));
	color = mix(color, vec3(0.75, 0.8, 0.85), lines * grid * usable * 0.5);
	float hot = texture(heat, spot / size).r;
	vec3 shown = heat_color(hot);
	color = mix(color, shown * 0.5, heat_share * usable * mix(0.45, 0.95, smoothstep(0.0, 0.2, hot)));
	EMISSION = shown * heat_share * usable * smoothstep(0.02, 0.5, hot) * 0.9;
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
}
