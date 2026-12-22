shader_type spatial;
// Parts of the machine, drawn as a MultiMesh. INSTANCE_CUSTOM holds the lines whose belts run
// here. See sim::models for which is which.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

// Two values per line: how far its belt ran at the last snapshot and now.
global uniform sampler2D belt_travel : filter_nearest;
global uniform float step_share;

uniform sampler2D symbols : source_color, filter_linear_mipmap;

varying vec3 model_at;
varying vec3 model_facing;
varying vec3 world_at;
varying flat int kind;
varying float flash;

const float ARM_ANGLE = 0.82;

void vertex() {
	kind = int(UV2.y + 0.5);
	float since = max(view_time - INSTANCE_CUSTOM.z, 0.0);
	flash = 0.0;
	if (kind == BELT) {
		int line = int(INSTANCE_CUSTOM[int(UV2.x + 0.5)]);
		if (line >= 0) {
			vec2 ran = texelFetch(belt_travel, ivec2(line % 256, line / 256), 0).rg;
			UV.y -= mix(ran.x, ran.y, step_share);
		}
	} else if (kind == LAMP) {
		flash = exp(-since * 5.0);
	} else if (kind == ARM) {
		// Swings over the belt around its hinge and back.
		float swing = smoothstep(0.0, 0.09, since) * (1.0 - smoothstep(0.32, 0.6, since));
		float angle = -sign(UV.y) * swing * ARM_ANGLE;
		vec2 arm = VERTEX.xz - UV;
		float s = sin(angle);
		float c = cos(angle);
		VERTEX.xz = UV + vec2(c * arm.x - s * arm.y, s * arm.x + c * arm.y);
		NORMAL.xz = vec2(c * NORMAL.x - s * NORMAL.z, s * NORMAL.x + c * NORMAL.z);
	}
	model_at = VERTEX;
	model_facing = NORMAL;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	Surface s;
	if (kind == BELT) {
		float detail = 1.0 - smoothstep(0.02, 0.07, fwidth(UV.y));
		s = belt_surface(UV.x, UV.y, detail);
	} else {
		s = surface_of(kind, COLOR.rgb, model_at, model_facing, flash);
	}
	if (kind == SYMBOL) {
		// The question mark of lost and found, the last picture of the atlas.
		float ink = texture(symbols, (vec2(7.0, 3.0) + UV) / vec2(8.0, 4.0)).a;
		s.albedo = mix(COLOR.rgb, vec3(0.02), ink);
	}
	turn_grey(s.albedo, s.emission);
	if (kind == BELT) {
		show_heat(s.albedo, s.emission, world_at);
	}
	s.emission += pit_shine(s, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo;
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
