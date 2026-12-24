shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// A sheet of fog or of sand that the wind drives over the ground. Several lie above each other.
// It thins out where something stands in it and at the rim of its own field.

#include "surface.gdshaderinc"
#include "drifts.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 color_day : source_color = vec3(0.9);
uniform vec3 color_dusk : source_color = vec3(0.9, 0.7, 0.5);
uniform vec3 color_night : source_color = vec3(0.3, 0.35, 0.45);
uniform float dusk = 0.0;
// How much of the ground it covers, how dense it is there.
uniform float cover = 0.5;
uniform float dense = 0.5;
// It comes and goes with this, 0 is clear air.
uniform float share = 1.0;
// Size of its patches: along the wind, across it. The wind in fields per second.
uniform vec2 patches = vec2(9.0, 5.0);
uniform vec2 wind = vec2(0.5, 0.1);
uniform float runout = 24.0;
uniform vec2 field_size = vec2(60.0, 30.0);
// Things closer behind the sheet than this shine through.
uniform float soft = 1.2;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 way = wind * view_time;
	float cloud = drift((at.xz + at.y * 5.0 - way) / patches, way / patches * 0.8);
	float body = smoothstep(1.0 - cover - 0.16, 1.0 - cover + 0.3, cloud);
	// It runs out slowly over the country and quickly at the wall of the hall.
	float side = min(UV.x, 1.0 - UV.x) * field_size.x;
	float inside = smoothstep(0.0, runout, side) * smoothstep(0.0, runout, UV.y * field_size.y);
	inside *= smoothstep(0.0, 4.0, (1.0 - UV.y) * field_size.y);
	float behind = texture(depth_texture, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
	float gap = VERTEX.z - view.z / view.w;
	vec3 tint = mix(mix(color_day, color_dusk, min(dusk * 1.8, 1.0)), color_night, night * night);
	ALBEDO = tint * (0.86 + 0.24 * cloud);
	ALPHA = share * dense * body * inside * smoothstep(0.0, soft, gap);
}
