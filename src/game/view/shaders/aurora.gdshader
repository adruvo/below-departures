shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// One curtain of the northern lights. The mesh is a flat strip, the wind of the sun bends it.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "aurora.gdshaderinc"

uniform int curtain = 0;
uniform float aurora = 1.0;
uniform vec3 aurora_low : source_color = vec3(0.2, 1.0, 0.6);
uniform vec3 aurora_high : source_color = vec3(0.6, 0.3, 1.0);
// Height of the lower edge over the ground upstairs, and of the whole curtain.
uniform float foot = 11.0;
uniform float high = 11.0;

varying float along;
varying float up;

void vertex() {
	along = (MODEL_MATRIX * vec4(VERTEX, 1.0)).x;
	up = 1.0 - UV.y;
	// It leans away from the eye, so that a camera from above sees its face.
	VERTEX.z = curtain_course(along, curtain) - up * high * 0.55;
	VERTEX.y = foot + 0.8 * sin(along * 0.13 + view_time * 0.2) + up * high;
}

void fragment() {
	float own = float(curtain) * 11.0;
	float ray = even_noise(vec2(along * 1.5 + own, view_time * 0.35)) * 0.6 + even_noise(vec2(along * 5.5 - own, view_time * 0.8)) * 0.4;
	float reach = 0.45 + 0.55 * even_noise(vec2(along * 0.45 + own, view_time * 0.25));
	float height = up / reach;
	float edge = smoothstep(0.0, 0.07, up);
	float body = edge * exp(-height * 2.6) * (0.35 + 1.1 * ray);
	vec3 color = mix(aurora_low, aurora_high, smoothstep(0.12, 0.75, height));
	color += 0.35 * vec3(1.0) * exp(-abs(up - 0.05) * 26.0) * ray;
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	ALBEDO = color * body * ends * smoothstep(1.0, 0.7, up) * curtain_power(along, curtain) * aurora * night * (1.0 - overlay_share);
}
