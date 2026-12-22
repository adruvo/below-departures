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

// What people travel with. Dull enough that the flights stay the brightest thing on a belt.
const vec3 COATS[8] = {
	vec3(0.021, 0.024, 0.032),
	vec3(0.045, 0.085, 0.16),
	vec3(0.21, 0.035, 0.045),
	vec3(0.33, 0.33, 0.35),
	vec3(0.055, 0.12, 0.085),
	vec3(0.26, 0.16, 0.085),
	vec3(0.12, 0.05, 0.13),
	vec3(0.05, 0.16, 0.18)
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
	VERTEX *= 1.0 + (sought ? 0.35 : 0.0) * overlay_share * (1.0 - heat_share);
	if ((flags & TROUBLE) != 0) {
		// It rattles: something is loose in there, or somebody has had enough.
		VERTEX.y += 0.03 * abs(sin(view_time * 19.0 + INSTANCE_CUSTOM.x * 7.0));
		VERTEX.z += 0.025 * sin(view_time * 31.0 + INSTANCE_CUSTOM.y * 5.0);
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
		if ((flags & READ) != 0) {
			float bright = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
			vec3 ground = COLOR.rgb;
			int symbol = flags & 31;
			vec2 cell = vec2(float(symbol % 8), float(symbol / 8));
			float ink = texture(symbols, (cell + clamp(UV * 1.16 - 0.08, 0.0, 1.0)) / vec2(8.0, 4.0)).a;
			s.albedo = mix(ground, bright > 0.17 ? vec3(0.012) : vec3(0.92), ink);
			s.emission = s.albedo * 0.12;
		} else {
			// Only a bar code until a reader has seen it.
			float bars = step(0.45, hash(vec2(floor(UV.x * 17.0), 3.0)));
			float inside = step(abs(UV.y - 0.5), 0.3) * step(abs(UV.x - 0.5), 0.4);
			s.albedo = mix(s.albedo, vec3(0.05), bars * inside);
		}
		vec2 rim = abs(UV - 0.5);
		float edge = max(rim.x, rim.y);
		if (edge > 0.45) {
			// A white rim, a golden one for priority.
			s.albedo = (flags & PRIORITY) != 0 ? vec3(0.95, 0.5, 0.02) : vec3(0.86);
		}
	}
	if ((flags & (LATE | SUSPICIOUS)) != 0) {
		float pulse = 0.5 + 0.5 * sin(view_time * 7.0);
		s.emission += vec3(1.0, 0.09, 0.03) * (0.25 + 0.9 * pulse);
	}
	if ((flags & TROUBLE) != 0) {
		s.albedo = mix(s.albedo, vec3(0.9, 0.12, 0.01), 0.45);
		s.emission += vec3(1.0, 0.3, 0.02) * (0.12 + 0.35 * step(0.0, sin(view_time * 9.0)));
	}
	if ((flags & (LATE | HURRY)) == 0 || heat_share > 0.5) {
		turn_grey(s.albedo, s.emission);
	} else {
		vec3 alarm = (flags & LATE) != 0 ? vec3(1.0, 0.05, 0.02) : vec3(1.0, 0.5, 0.02);
		s.albedo = mix(s.albedo, alarm * 0.6, overlay_share);
		s.emission += alarm * overlay_share * 0.7;
	}
	s.emission = s.emission * shade + pit_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * shade;
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
