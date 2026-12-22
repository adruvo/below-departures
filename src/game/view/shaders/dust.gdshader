shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
// Specks in the light of the lamps.

#include "surface.gdshaderinc"

varying float shine;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	shine = 0.5 + 0.5 * sin(view_time * 0.7 + float(INSTANCE_ID) * 2.4);
}

void fragment() {
	float dot_shape = smoothstep(0.5, 0.0, length(UV - 0.5));
	ALBEDO = vec3(1.0, 0.8, 0.55) * dot_shape * shine * mix(0.12, 0.5, night);
}
