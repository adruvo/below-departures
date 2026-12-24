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
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef TWO_FLOORS
	if (is_veiled(world, FRAGCOORD.xy)) {
		discard;
	}
#endif
	Surface s = surface_of(kind, COLOR.rgb, model_at, model_facing, 0.0);
	s.albedo = step_back_white(s.albedo);
	turn_grey(s.albedo, s.emission);
	s.emission = s.emission * shade_of(world) + hall_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * shade_of(world) * modest_daylight(world, s.albedo);
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
}
