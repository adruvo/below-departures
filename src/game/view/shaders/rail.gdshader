shader_type spatial;
render_mode depth_draw_always, shadows_disabled;
// Rails of the express carts and the bows that hold them. Seen from afar they step back: thin and
// thin of color, so that the bags below count. Beside the machine they do the same by half. Around
// a cart, and under the pointer, a rail is whole. INSTANCE_CUSTOM: number of the rail, fields from its start, fields a model is long, and 1
// for a rail that stands for all those beside it. See RailView.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

const int MOST = 96;
// Fields from the start of a rail to each of its carts, below 0 where there is none.
uniform vec4 riders[MOST];
uniform vec4 riders_before[MOST];
// 1 for the rail under the pointer.
uniform float sought[MOST];
uniform float rail_height = 3.4;
// What is left of a quiet rail that stands for others, and of one that does not.
uniform float rest = 0.3;
uniform float rest_beside = 0.0;

global uniform float step_share;

// Fields before and behind a cart that are clear, and those over which that ends.
const float CLEAR = 2.5;
const float FADE = 5.0;
const float THIN = 0.5;
// How far a rail steps back beside the machine, and how much of its white it loses.
const float NEARBY = 0.55;
const float DULL = 0.6;

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;
varying float left;
varying float quiet;

void vertex() {
	kind = int(UV2.y + 0.5);
	int rail = min(int(INSTANCE_CUSTOM.x + 0.5), MOST - 1);
	float along = INSTANCE_CUSTOM.y + VERTEX.x * INSTANCE_CUSTOM.z;
	float seen = sought[rail];
	for (int cart = 0; cart < 4; cart++) {
		float now = riders[rail][cart];
		if (now >= 0.0) {
			float at = mix(riders_before[rail][cart], now, step_share);
			seen = max(seen, 1.0 - smoothstep(CLEAR, CLEAR + FADE, abs(along - at)));
		}
	}
	quiet = mix(NEARBY, 1.0, overview) * (1.0 - seen);
	left = mix(1.0, mix(rest_beside, rest, INSTANCE_CUSTOM.w), quiet);
	VERTEX.z *= mix(1.0, THIN, quiet);
	VERTEX.y = mix(VERTEX.y, mix(rail_height, VERTEX.y, THIN), quiet * step(rail_height - 0.2, VERTEX.y));
	model_at = VERTEX;
	model_facing = NORMAL;
}

void fragment() {
	if (left < 0.004) {
		discard;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	Surface s = surface_of(kind, COLOR.rgb, model_at, model_facing, 0.0);
	turn_grey(s.albedo, s.emission);
	EMISSION = s.emission + hall_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	s.albedo *= 1.0 - DULL * quiet;
	ALBEDO = s.albedo * modest_daylight(world, s.albedo);
	ALPHA = left;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
