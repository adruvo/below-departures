shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
// A hand of water on the floor of the pit: thin enough to see the paint below it, with slow rings of
// light. Belts stand above it on their feet. See EveningFloorView.

#include "surface.gdshaderinc"
#include "floors.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.10, 0.27, 0.33);
uniform vec3 glint : source_color = vec3(0.86, 0.95, 0.92);
// Half the size of this pool, in fields.
instance uniform vec2 half_size = vec2(1.0);

const float COVER = 0.46;
const float SHORE = 0.35;

varying vec3 at;
varying vec2 local;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX.xz;
}

void fragment() {
	if (is_veiled(at, FRAGCOORD.xy)) {
		discard;
	}
	vec2 flow = at.xz * 0.55 + vec2(TIME * 0.06, -TIME * 0.04);
	float wave = noise(flow) + noise(flow * 2.3 - TIME * 0.09) * 0.5;
	// Where two waves meet, a thin bright line.
	float line = smoothstep(0.055, 0.0, abs(wave - 0.75));
	vec2 from_rim = half_size - abs(local);
	float edge = smoothstep(0.0, SHORE, min(from_rim.x, from_rim.y));
	ALBEDO = mix(deep, glint, line * 0.26) * shade_of(at);
	ALPHA = edge * (COVER + line * 0.08);
}
