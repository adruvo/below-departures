shader_type spatial;
render_mode cull_disabled;
// The deck: steel bars with the lower floor in the shade between them.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

// Per field: 0 no deck, 1 for sale, 2 usable, 3 a slide or a lift goes through.
uniform sampler2D ground : filter_nearest;
uniform float grid = 0.0;
uniform vec3 steel : source_color;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How much of a pixel is covered by lines of a width that repeat after a step.
float bars(float spot, float every, float wide) {
	float size = fwidth(spot);
	float off = abs(fract(spot / every + 0.5) - 0.5) * every;
	float sharp = 1.0 - smoothstep(wide * 0.5 - size * 0.5, wide * 0.5 + size * 0.5, off);
	return mix(sharp, wide / every, smoothstep(every * 0.3, every * 0.7, size));
}

void fragment() {
	float use = texelFetch(ground, ivec2(at.xz), 0).r * 255.0;
	if (use < 0.5 || use > 2.5 || shown_floor < 0.02) {
		discard;
	}
	float usable = step(1.5, use);
	float along = bars(at.z, 0.125, 0.05);
	float across = bars(at.x, 0.5, 0.05);
	float frame = max(bars(at.x, 1.0, 0.07), bars(at.z, 1.0, 0.07));
	float solid = max(max(along, across), frame);
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (grain > solid * mix(0.25, 1.0, usable) * shown_floor) {
		discard;
	}
	float cloud = noise(at.xz * 1.3) * 0.6 + noise(at.xz * 9.0) * 0.4;
	vec3 color = mix(vec3(0.11, 0.115, 0.125), steel * 0.6, 0.25) * (0.75 + 0.5 * cloud);
	color = mix(color, vec3(0.75, 0.8, 0.85), frame * grid * usable * 0.6);
	Surface s = Surface(color, vec3(0.0), 0.5 + 0.2 * cloud, 0.35, 0.5);
	turn_grey(s.albedo, s.emission);
	EMISSION = s.emission + hall_shine(s, at, vec3(0.0, 1.0, 0.0), mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * daylight(at);
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
