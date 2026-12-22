shader_type spatial;
// Sorter trays: glide like bags, are painted like machines.

#include "surface.gdshaderinc"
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
	ALBEDO = s.albedo;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
}
