shader_type spatial;
// People on the way between the hall and a plane. Each knows its stand and its place in the line
// (INSTANCE_CUSTOM); how far the line has come is told per stand. Their legs go with the way they
// make, so no foot ever slides.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"
#include "walk.gdshaderinc"

const int STANDS = 24;
// Column, how far the line has come, how many they are, 1 while they come from the plane.
uniform vec4 queues[STANDS];
// x and z of the foot of the stairs and of their upper end.
uniform vec4 stair_ends[STANDS];
// x and z of the door of the plane, its height, how much the line walks.
uniform vec4 plane_doors[STANDS];
uniform vec2 hall_door;
uniform vec2 bend;
uniform float gap;
uniform float places;
// The apron, see RampPlaces.LEVEL.
uniform float level;

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;

// How far a point `along` a straight piece is on it, and what is left behind it.
bool on_piece(vec2 from, vec2 to, inout float along, out vec2 at, out vec2 way) {
	float long = distance(from, to);
	way = (to - from) / long;
	at = from + way * min(along, long);
	if (along <= long) {
		return true;
	}
	along -= long;
	return false;
}

void vertex() {
	kind = int(UV2.y + 0.5);
	dress(kind, COLOR.rgb, int(UV2.x + 0.5), INSTANCE_ID);
	model_at = VERTEX;
	model_facing = NORMAL;
	int stand = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 line = queues[stand];
	vec4 step = stair_ends[stand];
	vec4 door = plane_doors[stand];
	vec2 foot = step.xy;
	float whole = distance(hall_door, bend) + distance(bend, foot) + distance(foot, door.xy);
	// Whoever has gone in comes out again as somebody further back in the line.
	float place = INSTANCE_CUSTOM.y;
	float gone_in = max(floor((line.y - whole) / gap), -1.0) + 1.0;
	place += ceil((gone_in - place) / places) * places;
	float along = line.y - place * gap;
	bool is_there = along > 0.0 && along < whole && place < line.z - 0.5;
	bool comes = line.w > 0.5;
	float walked = along;
	if (comes) {
		along = whole - along;
	}
	vec2 at;
	vec2 way;
	float height = 0.0;
	float climbs = 0.0;
	if (!on_piece(hall_door, bend, along, at, way) && !on_piece(bend, foot, along, at, way)) {
		on_piece(foot, door.xy, along, at, way);
		float steep = distance(foot, step.zw);
		height = door.z * clamp(distance(foot, at) / steep, 0.0, 1.0);
		climbs = 1.0;
	}
	// Two abreast looks like people, one behind the other like an army.
	float aside = (fract(INSTANCE_CUSTOM.z * 7.31) - 0.5) * 0.2 * (1.0 - climbs);
	at += vec2(-way.y, way.x) * aside * smoothstep(0.0, 0.5, min(walked, whole - walked));
	way *= comes ? -1.0 : 1.0;
	VERTEX = walk(VERTEX, int(UV2.x + 0.5), walked + INSTANCE_CUSTOM.z * 3.0, door.w);
	VERTEX *= 0.94 + 0.12 * fract(INSTANCE_CUSTOM.z * 3.7);
	mat3 turn = mat3(vec3(way.x, 0.0, way.y), vec3(0.0, 1.0, 0.0), vec3(-way.y, 0.0, way.x));
	VERTEX = turn * VERTEX + vec3(line.x + at.x, level + height, at.y);
	NORMAL = turn * NORMAL;
	if (!is_there) {
		VERTEX = vec3(0.0, -50.0, 0.0);
	}
}

void fragment() {
	Surface s = surface_of(kind, COLOR.rgb, model_at, model_facing, 0.0);
	turn_grey(s.albedo, s.emission);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	s.emission += hall_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * daylight_or_sky(world);
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
