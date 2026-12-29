shader_type spatial;
// People in the halls and at the machine, see people.gdshaderinc.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"
#include "people.gdshaderinc"

// Seconds that this crowd has lived, Figures.clock.
uniform float crowd_clock = 0.0;
// What everybody turns their head to now and then: the board in the hall. Nothing far in the north.
uniform vec2 board = vec2(0.0, -1000.0);
// 1 for a crowd that never looks away from it, and stands on glass: it comes on around a place, x and z,
// as far as z says.
uniform float is_held = 0.0;
uniform vec3 shown = vec3(0.0, 0.0, 100000.0);

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;

void vertex() {
	kind = int(UV2.y + 0.5);
	dress(kind, COLOR.rgb, int(UV2.x + 0.5), INSTANCE_ID);
	model_at = VERTEX;
	model_facing = NORMAL;
	vec3 ahead = MODEL_MATRIX[0].xyz;
	float size = length(ahead);
	float glance = 0.0;
	if (board.y > -999.0) {
		vec2 there = board - MODEL_MATRIX[3].xz;
		glance = atan(ahead.x * there.y - ahead.z * there.x, dot(ahead.xz, there));
		glance = abs(glance) < 1.7 ? -clamp(glance, -1.2, 1.2) : 0.0;
	}
	figure(VERTEX, NORMAL, int(UV2.x + 0.5), INSTANCE_CUSTOM, max(size, 0.01), vec2(glance, is_held), crowd_clock);
}

void fragment() {
	Surface s = surface_of(kind, COLOR.rgb, model_at, model_facing, 0.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (distance(world.xz, shown.xy) > shown.z - 1.5) {
		discard;
	}
	if (is_held > 0.0 && hides_last_bag(world, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy)) {
		discard;
	}
	vec2 inside = (1.0 - is_held) * step(vec2(-0.6), world.xz) * step(world.xz, floor_size + 0.6);
	s.albedo = mix(s.albedo, step_back(s.albedo), inside.x * inside.y);
	turn_grey(s.albedo, s.emission);
	float shade = mix(1.0, shade_of(world), inside.x * inside.y);
	s.emission = s.emission * shade + hall_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * shade * daylight_or_sky(world);
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	// The light of the last bag comes up through the glass: warm on faces near it, and the others only
	// stand there in the dark.
	vec2 lit = (world.xz - board) / 5.0;
	EMISSION += is_held * ALBEDO * (vec3(0.03, 0.036, 0.055) + LAST_LIGHT * 0.95 * exp(-dot(lit, lit)));
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
