shader_type spatial;
// The ground of a yard in the open: the country goes on in it, with paths and small squares that somebody
// laid of stone or trod into the snow. See CourtView.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "land.gdshaderinc"

const int MOST = 16;
// Paths from here to there, and squares as middle and radius.
uniform vec4 paths[MOST];
uniform int path_count = 0;
uniform vec3 squares[MOST];
uniform int square_count = 0;
uniform vec3 path_low : source_color = vec3(0.4);
uniform vec3 path_high : source_color = vec3(0.6);
uniform float path_half = 0.8;
// 1 slabs of stone that sand drifts over, 0 trodden snow or earth.
uniform float slabs = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float from_piece(vec2 spot, vec4 piece) {
	vec2 along = piece.zw - piece.xy;
	vec2 off = spot - piece.xy;
	return length(off - along * clamp(dot(off, along) / dot(along, along), 0.0, 1.0));
}

// Below 0 on a path or a square.
float from_paths(vec2 spot) {
	float away = 1000.0;
	for (int index = 0; index < path_count; index++) {
		away = min(away, from_piece(spot, paths[index]) - path_half);
	}
	for (int index = 0; index < square_count; index++) {
		away = min(away, length(spot - squares[index].xy) - squares[index].z);
	}
	return away;
}

vec3 stones(vec2 spot, float wide) {
	vec2 size = vec2(0.95, 0.62);
	vec2 place = spot / size;
	place.x += 0.5 * mod(floor(place.y), 2.0);
	vec2 rim = (0.5 - abs(fract(place) - 0.5)) * size;
	float joint = smoothstep(0.02, 0.02 + wide, min(rim.x, rim.y));
	vec3 stone = mix(path_low, path_high, far_hash(floor(place)));
	return stone * (0.93 + 0.12 * far_noise(spot * 6.0)) * mix(0.74, 1.0, joint);
}

void fragment() {
	vec2 spot = at.xz;
	float wide = fwidth(spot.x) + fwidth(spot.y);
	vec3 color = open_country(spot) * wind_waves(spot);
	float rough = 0.95;
	if (path_count + square_count > 0) {
		float ragged = (far_noise(spot * 1.1) - 0.5) * 0.7 + (far_noise(spot * 4.0) - 0.5) * 0.25;
		float away = from_paths(spot) + ragged;
		if (slabs > 0.5) {
			// Sand lies in the lee of the stones and here and there right over them.
			float cover = smoothstep(0.12, -0.12, away) * smoothstep(0.86, 0.7, drift(spot * 0.5 + 4.0, vec2(0.0)));
			color *= 1.0 - 0.16 * smoothstep(0.7, 0.0, abs(away));
			color = mix(color, stones(spot, wide), cover);
		} else {
			float trodden = smoothstep(0.25, -0.35, away);
			vec3 packed = mix(path_low, path_high, far_noise(spot * vec2(2.2, 2.2)) * 0.6 + far_noise(spot * 7.0) * 0.4);
			color = mix(color, packed, trodden * 0.85);
			// Two runners of a sledge went along here. Too fine for far away, where they fade out.
			float runner = abs(from_piece(spot, paths[0]) - 0.27);
			color *= 1.0 - 0.3 * smoothstep(0.06 + wide, 0.02, runner) * smoothstep(0.16, 0.05, wide);
			// What was pushed aside lies along both sides and catches the light.
			color *= 1.0 + 0.09 * smoothstep(0.35, 0.0, abs(away - 0.35)) - 0.08 * smoothstep(0.2, 0.0, abs(away + 0.05));
		}
	}
	vec3 glow = color * vec3(0.05, 0.085, 0.16) * night;
	turn_grey(color, glow);
	ALBEDO = color;
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
