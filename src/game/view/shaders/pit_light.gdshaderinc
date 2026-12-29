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

// Where the crew sits at night: x, z, how far the light reaches, how strong it is.
global uniform vec4 nook_a;
global uniform vec4 nook_b;
// At night the lamps throw islands of light on everything but the bags: this much is left in the air
// between them, and this much stronger is the light right below. `NIGHT_CORE` is where it is at its
// best then, LAMP_CORE by day.
const vec3 NIGHT_FILL = vec3(0.44, 0.5, 0.64);
const vec3 NIGHT_POOL = vec3(1.6, 1.42, 1.12);
const float NIGHT_EDGE = 0.68;

// The light that rides with the last bag of all: x, z, how far it reaches, how strong it is. See GlassView.
global uniform vec4 last_bag;
const vec3 LAST_LIGHT = vec3(1.0, 0.6, 0.25);
// So wide is the hole in everything that stands between the eye and that bag.
const float LAST_HOLE = 1.5;

vec3 last_light(vec3 world) {
	vec2 away = (world.xz - last_bag.xy) / last_bag.z;
	float far = dot(away, away);
	// A bright middle in a wide glow.
	return LAST_LIGHT * last_bag.w * (0.65 * exp(-2.2 * far) + 0.9 * exp(-14.0 * far));
}

// Whether this point lies between the camera and the last bag. `at` is FRAGCOORD.xy.
bool hides_last_bag(vec3 world, vec3 eye, vec2 at) {
	if (last_bag.w <= 0.0 || world.y < 0.75) {
		return false;
	}
	vec3 way = vec3(last_bag.x, 0.35, last_bag.y) - eye;
	float share = dot(world - eye, way) / dot(way, way);
	float off = distance(world, eye + way * share) / max(share, 0.05);
	float grain = fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715))));
	return share < 0.97 && grain > smoothstep(LAST_HOLE * 0.6, LAST_HOLE, off);
}

float nook(vec2 spot, vec4 place) {
	vec2 away = (spot - place.xy) / place.z;
	return place.w * exp(-2.2 * dot(away, away));
}

// Light between the walls. `world`, `facing` and `towards` (to the camera) in world space.
// `dark` is 1 where the night makes islands of the light of the lamps, 0 where it does not.
vec3 lamps_on(Surface s, vec3 world, vec3 facing, vec3 towards, float dark) {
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
	vec3 shine = diffuse * pit_light * texture(pit_lamps, world.xz / floor_size).r * (0.62 + 0.38 * facing.y)
			* mix(vec3(1.0), NIGHT_FILL, dark);
	vec2 lamps = vec2(textureSize(pit_lamps, 0));
	vec2 field = clamp(floor(world.xz / floor_size * lamps), vec2(0.0), lamps - 1.0);
	vec2 above = (field + 0.5) / lamps * floor_size;
	vec3 way = vec3(above.x, LAMP_HEIGHT, above.y) - world;
	float reach = length(way);
	way /= reach;
	float cone = smoothstep(mix(LAMP_EDGE, NIGHT_EDGE, dark), LAMP_CORE, way.y) * step(world.y, LAMP_HEIGHT);
	vec3 light = lamp_light * mix(vec3(1.0), NIGHT_POOL, dark) * cone * texelFetch(pit_lamps, ivec2(field), 0).r / (0.6 + 0.12 * reach * reach);
	// A lamp is a small lampshade, not a point: even polished steel shows a soft spot.
	float gloss = exp2(8.0 - 7.0 * max(s.roughness, 0.3));
	float along = clamp(dot(normalize(facing), normalize(way + towards)), 0.0, 1.0);
	float glint = pow(along, gloss) * gloss * 0.014 * s.specular;
	vec3 mirror = mix(vec3(1.0), s.albedo * 3.0, s.metallic);
	return depth * (shine + light * max(dot(facing, way), 0.0) * (diffuse + mirror * glint));
}

// On a bag, which looks the same wherever it is.
vec3 pit_shine(Surface s, vec3 world, vec3 facing, vec3 towards) {
	vec3 shine = lamps_on(s, world, facing, towards, 0.0);
	return last_bag.w > 0.0 ? shine + last_light(world) * s.albedo * (1.2 + 0.9 * max(facing.y, 0.0)) : shine;
}

// On everything else.
vec3 hall_shine(Surface s, vec3 world, vec3 facing, vec3 towards) {
	vec3 shine = below_lamps * lamps_on(s, world, facing, towards, night);
	if (night > 0.0 && !is_upstairs(world)) {
		float cosy = nook(world.xz, nook_a) + nook(world.xz, nook_b);
		shine += night * cosy * under_roof(world) * lamp_light * s.albedo * (0.5 + 0.5 * facing.y);
	}
	if (last_bag.w > 0.0 && !is_upstairs(world)) {
		shine += last_light(world) * s.albedo * (0.3 + 0.5 * max(facing.y, 0.0));
	}
	return shine;
}
