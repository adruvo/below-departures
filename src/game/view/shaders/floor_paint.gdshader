shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Letters painted on the floor of the pit, worn by wheels.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

uniform vec3 paint : source_color = vec3(1.0);
uniform float ink = 0.6;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float worn = 0.45 + 0.55 * smoothstep(0.3, 0.55, noise(at.xz * 2.6) * 0.6 + noise(at.xz * 12.0) * 0.4);
	vec3 color = paint;
	vec3 glow = vec3(0.0);
	turn_grey(color, glow);
	Surface plain = Surface(color, vec3(0.0), 0.8, 0.0, 0.3);
	EMISSION = hall_shine(plain, at, vec3(0.0, 1.0, 0.0), mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = color * shade_of(at) * daylight(at);
	NORMAL = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	ALPHA = ink * worn;
}
