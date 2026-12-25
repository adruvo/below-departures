// Bags. INSTANCE_CUSTOM leads back to where the bag was at the last snapshot, COLOR is the
// color of its flight, COLOR.a the symbol and the flags of sim::snapshot.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"
#include "bag_paints.gdshaderinc"
#include "glide.gdshaderinc"

uniform sampler2D symbols : source_color, filter_linear_mipmap_anisotropic;

const int READ = 32;
const int PRIORITY = 64;
const int LATE = 128;
const int SUSPICIOUS = 256;
// Above the flags, see sim::snapshot.
const int COAT = 512;
const int HURRY = 4096;
const int TROUBLE = 8192;
const int SHELF = 16384;
const int FOIL = 32768;

// The tag of a bag that no reader has seen yet: a grey plate, and this place among the symbols.
const vec3 UNREAD = vec3(0.4, 0.41, 0.44);
const int QUESTION = 31;

// The tape around a held bag, in fields along it.
const float TAPE_AT = 0.2;
const float TAPE_WIDE = 0.055;
const float TAPE_CHECKS = 3.2;

// How much larger a bag is drawn in the overview, and how much of the color of its flight shines.
// Hardly longer, or one bag would run into the next.
const vec3 LARGER = vec3(0.06, 0.16, 0.28);
const float SHINE = 0.42;

// What people travel with. Dull enough that the flights stay the brightest thing on a belt.
const vec3 COATS[8] = {
	vec3(0.023, 0.024, 0.026),
	vec3(0.074, 0.080, 0.089),
	vec3(0.068, 0.051, 0.040),
	vec3(0.184, 0.184, 0.195),
	vec3(0.107, 0.109, 0.063),
	vec3(0.323, 0.262, 0.168),
	vec3(0.153, 0.122, 0.100),
	vec3(0.050, 0.054, 0.042)
};

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;
varying flat int paint;
varying flat int flags;

void vertex() {
	kind = int(UV2.y + 0.5);
	paint = int(UV2.x + 0.5);
	flags = int(COLOR.a + 0.5);
	model_at = VERTEX;
	model_facing = NORMAL;
	// The overlay for late bags makes them stick out from far away.
	bool sought = (flags & (LATE | HURRY)) != 0;
	VERTEX *= 1.0 + LARGER * overview;
	VERTEX *= 1.0 + (sought ? 0.35 : 0.0) * overlay_share * (1.0 - heat_share);
	if ((flags & TROUBLE) != 0) {
		// It rattles: something is loose in there, or somebody has had enough.
		float shake = 1.0 - calm;
		VERTEX.y += shake * 0.03 * abs(sin(view_time * 19.0 + INSTANCE_CUSTOM.x * 7.0));
		VERTEX.z += shake * 0.025 * sin(view_time * 31.0 + INSTANCE_CUSTOM.y * 5.0);
	}
	glide(VERTEX, NORMAL, INSTANCE_CUSTOM, mat3(MODEL_MATRIX));
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float shade = shade_of(world);
#ifdef TWO_FLOORS
	bool on_shelf = (flags & SHELF) != 0;
	if (on_shelf ? is_cut_off(world, FRAGCOORD.xy) : is_veiled(world, FRAGCOORD.xy)) {
		discard;
	}
	shade = on_shelf ? shade_below() : shade;
#endif
	vec3 color = PAINTS[paint];
	if (paint == 0) {
		color = COATS[(flags / COAT) % 8];
	} else if (paint == 1) {
		color = COLOR.rgb;
	}
	Surface s = surface_of(kind, color, model_at, model_facing, 0.0);
	if (kind == SYMBOL) {
		s.roughness = 0.5;
		s.albedo = vec3(0.86);
		// Only a question on a grey tag until a reader has seen it.
		bool is_read = (flags & READ) != 0;
		vec3 ground = is_read ? COLOR.rgb : UNREAD;
		int symbol = is_read ? flags & 31 : QUESTION;
		vec2 cell = vec2(float(symbol % 8), float(symbol / 8));
		float ink = texture(symbols, (cell + clamp(UV * 1.16 - 0.08, 0.0, 1.0)) / vec2(8.0, 4.0)).a;
		float bright = dot(ground, vec3(0.2126, 0.7152, 0.0722));
		s.albedo = mix(ground, bright > 0.17 ? vec3(0.012) : vec3(0.92), ink);
		s.emission = is_read ? s.albedo * 0.12 : vec3(0.0);
		vec2 rim = abs(UV - 0.5);
		float edge = max(rim.x, rim.y);
		bool is_priority = (flags & PRIORITY) != 0;
		if (edge > (is_priority ? 0.39 : 0.45 + overview)) {
			// A white rim, for priority a wide one in black and white checks.
			float checks = mod(floor(UV.x * 9.0) + floor(UV.y * 9.0), 2.0);
			s.albedo = is_priority ? mix(vec3(0.012), vec3(0.92), checks) : vec3(0.86);
		}
	}
	if ((flags & FOIL) != 0 && kind != SYMBOL) {
		// Turns of foil around the bag, slanted: bright edges, and what it is still shows through.
		float turn = fract((model_at.x + 0.35 * model_at.y) * 7.0);
		s.albedo = mix(s.albedo, vec3(0.62, 0.7, 0.74), 0.5 + 0.35 * smoothstep(0.8, 1.0, turn));
		s.roughness = 0.22;
	}
	if ((flags & READ) != 0 && (paint == 1 || kind == SYMBOL)) {
		// The flow is the brightest thing in the hall, from however far one looks.
		s.emission += s.albedo * SHINE * overview;
	}
	// Signals light up the bag itself. Strap and tag keep the color of the flight, except from so far
	// away that a bag is little more than its lid.
	vec2 grain = fwidth(model_at.xz);
	float lit = paint != 1 && kind != SYMBOL ? 1.0 : 0.6 * smoothstep(0.05, 0.09, max(grain.x, grain.y));
	if ((flags & (LATE | SUSPICIOUS)) != 0) {
		vec3 light = (flags & SUSPICIOUS) != 0 ? SUSPECT : ALARM;
		s.albedo = mix(s.albedo, light * 0.5, 0.8 * lit);
		s.emission += light * lit * (0.12 + 0.5 * pulse_of(7.0));
		if ((flags & SUSPICIOUS) != 0 && kind != SYMBOL) {
			// Held bags wear a tape in black and white around them: a sign that needs no color.
			float tape = step(abs(abs(model_at.x) - TAPE_AT), TAPE_WIDE * (1.0 + 0.8 * overview));
			float checks = step(0.5, fract((model_at.x + model_at.y + model_at.z) * TAPE_CHECKS));
			s.albedo = mix(s.albedo, mix(vec3(0.012), vec3(0.92), checks), tape);
			s.emission *= 1.0 - 0.9 * tape;
		}
	} else if ((flags & TROUBLE) != 0) {
		s.albedo = mix(s.albedo, vec3(0.8), 0.6 * lit * step(0.5, pulse_of(9.0)));
	}
	if ((flags & (LATE | HURRY)) == 0 || heat_share > 0.5) {
		turn_grey(s.albedo, s.emission);
	} else {
		vec3 alarm = (flags & LATE) != 0 ? ALARM : vec3(0.9, 0.62, 0.4);
		s.albedo = mix(s.albedo, alarm * 0.6, overlay_share);
		s.emission += alarm * overlay_share * 0.7;
	}
	s.emission = s.emission * shade + pit_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * shade * bag_light(world);
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
