shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;
// Light that hangs in the dusty air under a lamp. Strong at night, a hint of it by day.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"

uniform vec3 lamp : source_color = vec3(1.0, 0.8, 0.5);

varying float down;

void vertex() {
	down = UV.y * 2.0;
}

void fragment() {
	float fade = pow(1.0 - clamp(down, 0.0, 1.0), 1.6);
	// Thin at the rim, dense where the eye looks through the middle.
	float middle = pow(abs(dot(NORMAL, VIEW)), 2.2);
	ALBEDO = lamp * fade * middle * mix(0.035, 0.17, night) * (1.0 - overlay_share);
}
