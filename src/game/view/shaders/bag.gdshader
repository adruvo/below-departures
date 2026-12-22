shader_type spatial;
// Bags. INSTANCE_CUSTOM leads back to where the bag was at the last snapshot, COLOR is the
// color of its flight, COLOR.a the symbol and the flags of sim::snapshot.

#include "surface.gdshaderinc"
#include "bag_paints.gdshaderinc"
#include "glide.gdshaderinc"

uniform sampler2D symbols : source_color, filter_linear_mipmap_anisotropic;

const int READ = 32;
const int PRIORITY = 64;
const int LATE = 128;
const int SUSPICIOUS = 256;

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
	glide(VERTEX, NORMAL, INSTANCE_CUSTOM, mat3(MODEL_MATRIX));
}

void fragment() {
	vec3 color = paint == 0 ? COLOR.rgb : PAINTS[paint];
	Surface s = surface_of(kind, color, model_at, model_facing, 0.0);
	if (kind == SYMBOL) {
		s.roughness = 0.5;
		s.albedo = vec3(0.86);
		if ((flags & READ) != 0) {
			int symbol = flags & 31;
			vec2 cell = vec2(float(symbol % 8), float(symbol / 8));
			float ink = texture(symbols, (cell + clamp(UV * 1.16 - 0.08, 0.0, 1.0)) / vec2(8.0, 4.0)).a;
			s.albedo = mix(s.albedo, vec3(0.012), ink);
		} else {
			// Only a bar code until a reader has seen it.
			float bars = step(0.45, hash(vec2(floor(UV.x * 17.0), 3.0)));
			float inside = step(abs(UV.y - 0.5), 0.3) * step(abs(UV.x - 0.5), 0.4);
			s.albedo = mix(s.albedo, vec3(0.05), bars * inside);
		}
		vec2 rim = abs(UV - 0.5);
		if ((flags & PRIORITY) != 0 && max(rim.x, rim.y) > 0.41) {
			s.albedo = vec3(0.95, 0.5, 0.02);
		}
	}
	if ((flags & (LATE | SUSPICIOUS)) != 0) {
		float pulse = 0.5 + 0.5 * sin(view_time * 7.0);
		s.emission += vec3(1.0, 0.09, 0.03) * (0.25 + 0.9 * pulse);
	}
	ALBEDO = s.albedo;
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
