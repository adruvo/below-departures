shader_type spatial;
// Sorter trays: glide like bags, are painted like machines.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"
#include "glide.gdshaderinc"

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;

void vertex() {
	kind = int(UV2.y + 0.5);
	model_at = VERTEX;
	model_facing = NORMAL;
	glide(VERTEX, NORMAL, INSTANCE_CUSTOM, mat3(MODEL_MATRIX));
}

void fragment() {
	Surface s = surface_of(kind, COLOR.rgb, model_at, model_facing, 0.0);
	turn_grey(s.albedo, s.emission);
	s.emission += pit_shine(s, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo;
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
}
