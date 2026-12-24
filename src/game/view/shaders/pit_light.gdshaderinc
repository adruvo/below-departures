// The lamps of the pit. They hang on a regular grid, so every surface can work out what the
// next one does to it. As lights of the engine they would cost more than the whole machine,
// and a big airport has more of them than the engine takes. See LampView.

#include "floors.gdshaderinc"
#include "roof_light.gdshaderinc"

// Color times strength: of the light under a lamp, and of what all lamps leave in the air.
global uniform vec3 lamp_light;
global uniform vec3 pit_light;
// One texel per lamp: how much of it is on.
global uniform sampler2D pit_lamps : filter_linear, repeat_disable;

const float PIT_HEIGHT = 4.9;
const float LAMP_HEIGHT = 3.4;
// Cosines of the angles where the light of a lamp ends and where it is at its best.
const float LAMP_EDGE = 0.5;
const float LAMP_CORE = 0.95;

// Light between the walls. `world`, `facing` and `towards` (to the camera) in world space.
vec3 pit_shine(Surface s, vec3 world, vec3 facing, vec3 towards) {
	vec2 inside = step(vec2(-0.6), world.xz) * step(world.xz, floor_size + 0.6);
	float shade = shade_of(world);
	if (is_upstairs(world)) {
		// Every floor has its own lamps at the same height.
		world.y -= deck;
	}
	float depth = shade * inside.x * inside.y * (1.0 - smoothstep(PIT_HEIGHT - 0.6, PIT_HEIGHT, world.y));
	if (depth <= 0.0) {
		return vec3(0.0);
	}
	vec3 diffuse = s.albedo * (1.0 - 0.7 * s.metallic);
	vec3 shine = diffuse * pit_light * texture(pit_lamps, world.xz / floor_size).r * (0.62 + 0.38 * facing.y);
	vec2 lamps = vec2(textureSize(pit_lamps, 0));
	vec2 field = clamp(floor(world.xz / floor_size * lamps), vec2(0.0), lamps - 1.0);
	vec2 above = (field + 0.5) / lamps * floor_size;
	vec3 way = vec3(above.x, LAMP_HEIGHT, above.y) - world;
	float reach = length(way);
	way /= reach;
	float cone = smoothstep(LAMP_EDGE, LAMP_CORE, way.y) * step(world.y, LAMP_HEIGHT);
	vec3 light = lamp_light * cone * texelFetch(pit_lamps, ivec2(field), 0).r / (0.6 + 0.12 * reach * reach);
	// A lamp is a small lampshade, not a point: even polished steel shows a soft spot.
	float gloss = exp2(8.0 - 7.0 * max(s.roughness, 0.3));
	float along = clamp(dot(normalize(facing), normalize(way + towards)), 0.0, 1.0);
	float glint = pow(along, gloss) * gloss * 0.014 * s.specular;
	vec3 mirror = mix(vec3(1.0), s.albedo * 3.0, s.metallic);
	return depth * (shine + light * max(dot(facing, way), 0.0) * (diffuse + mirror * glint));
}

// The same for everything but bags.
vec3 hall_shine(Surface s, vec3 world, vec3 facing, vec3 towards) {
	return below_lamps * pit_shine(s, world, facing, towards);
}
