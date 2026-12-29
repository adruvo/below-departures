shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// The floor of the hall over the pit: large panes in a brass frame. It comes on around one place, and
// the panes near the last bag shine a little.

#include "overlay.gdshaderinc"

const float PANE = 4.0;
const float FRAME = 0.11;
const vec3 BRASS = vec3(0.95, 0.72, 0.38);
const vec3 SHEEN = vec3(0.55, 0.75, 1.0);

uniform vec2 from;
uniform vec2 bag;
uniform float radius = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float away = distance(at.xz, from);
	float lit = 1.0 - smoothstep(radius - 3.0, radius, away);
	float rim = lit * smoothstep(radius - 6.0, radius - 1.5, away);
	vec2 off = (0.5 - abs(fract(at.xz / PANE) - 0.5)) * PANE;
	vec2 soft = fwidth(at.xz);
	vec2 bars = (1.0 - smoothstep(vec2(FRAME * 0.5) - soft * 0.5, vec2(FRAME * 0.5) + soft * 0.5, off));
	float frame = max(bars.x, bars.y) * mix(1.0, 0.45, smoothstep(0.1, 0.5, soft.x));
	float slant = 1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
	float shine = pow(slant, 3.0);
	float near = exp(-distance(at.xz, bag) * 0.22);
	vec2 pane = floor(at.xz / PANE);
	float each = fract(sin(dot(pane, vec2(12.9898, 78.233))) * 43758.5453);
	// The light runs into every pane from its frame and dies away towards the middle.
	float edge = exp(-min(off.x, off.y) * 2.6);
	float pool = exp(-distance(at.xz, bag) * 0.13);
	ALBEDO = vec3(0.0);
	vec3 glow = mix(SHEEN, BRASS, clamp(pool * 1.4, 0.0, 1.0));
	EMISSION = BRASS * frame * (0.7 + 1.6 * near) + SHEEN * (0.03 + 0.06 * each + 0.25 * shine);
	EMISSION += glow * edge * (0.3 + 0.9 * pool) + BRASS * near * 0.12 + SHEEN * rim * 1.6;
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
	ALPHA = lit * clamp(frame * 0.8 + 0.06 + 0.05 * each + 0.2 * shine + edge * (0.16 + 0.22 * pool) + 0.4 * rim, 0.0, 0.9);
}
