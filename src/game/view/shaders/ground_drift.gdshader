shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// A sheet of fog or of sand that the wind drives over the ground. Several lie above each other.
// It thins out where something stands in it and at the rim of its own field.

#include "surface.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 color_day : source_color = vec3(0.9);
uniform vec3 color_dusk : source_color = vec3(0.9, 0.7, 0.5);
uniform vec3 color_night : source_color = vec3(0.3, 0.35, 0.45);
uniform float dusk = 0.0;
// How much of the ground it covers, how dense it is there.
uniform float cover = 0.5;
uniform float dense = 0.5;
// Size of its patches: along the wind, across it. The wind in fields per second.
uniform vec2 patches = vec2(9.0, 5.0);
uniform vec2 wind = vec2(0.5, 0.1);
uniform vec2 field_size = vec2(60.0, 30.0);
// Things closer behind the sheet than this shine through.
uniform float soft = 1.2;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cloud_at(vec2 spot, float time) {
	// Every layer lies at another angle, or the eye would find the grid of the noise.
	vec2 here = (spot - wind * time) / patches;
	float slow = noise(mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * here);
	float quick = noise(mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * (here * 2.3 - 0.8 * wind / patches * time) + 11.0);
	float fine = noise(mat2(vec2(0.95, 0.3), vec2(-0.3, 0.95)) * (here * 5.9 - 1.9 * wind / patches * time) + 23.0);
	return slow * 0.55 + quick * 0.3 + fine * 0.15;
}

void fragment() {
	float cloud = cloud_at(at.xz + at.y * 5.0, view_time);
	float body = smoothstep(1.0 - cover - 0.16, 1.0 - cover + 0.3, cloud);
	vec2 rim = min(UV, 1.0 - UV) * field_size;
	float inside = smoothstep(0.0, 4.0, min(rim.x, rim.y));
	float behind = texture(depth_texture, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
	float gap = VERTEX.z - view.z / view.w;
	vec3 tint = mix(mix(color_day, color_dusk, dusk), color_night, night);
	ALBEDO = tint * (0.86 + 0.24 * cloud);
	ALPHA = dense * body * inside * smoothstep(0.0, soft, gap);
}
