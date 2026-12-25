shader_type spatial;
// The building, vehicles and people: models that stand alone or in a MultiMesh without data.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

// Color of the airline for everything painted with the "shell" material.
instance uniform vec3 livery : source_color = vec3(0.75);

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;

void vertex() {
	kind = int(UV2.y + 0.5);
	model_at = VERTEX;
	model_facing = NORMAL;
}

void fragment() {
	vec3 color = COLOR.rgb;
	if (kind == SHELL && color.r > 0.98 && color.g > 0.98 && color.b > 0.98) {
		color = livery;
	}
	Surface s = surface_of(kind, color, model_at, model_facing, 0.0);
	if (kind == BELT) {
		s = belt_surface(COLOR.rgb, UV.x, UV.y - view_time * 1.4, 1.0);
	}
	if (kind == LAMP) {
		s.emission *= 0.35 + 1.2 * night;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 inside = step(vec2(-0.6), world.xz) * step(world.xz, floor_size + 0.6);
	s.albedo = mix(s.albedo, step_back(s.albedo), inside.x * inside.y);
	turn_grey(s.albedo, s.emission);
	float shade = mix(1.0, shade_of(world), inside.x * inside.y);
	s.emission = s.emission * shade + hall_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * shade * modest_or_sky(world, s.albedo);
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
