shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Hot air over the ground: what lies behind it trembles. Only while the sun is high.

#include "surface.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float heat = 1.0;
uniform vec2 field_size = vec2(60.0, 30.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 spot = at.xz;
	float wave = noise(spot * vec2(1.1, 2.4) + vec2(0.0, view_time * 1.5));
	float other = noise(spot * vec2(2.3, 1.7) + vec2(view_time * 0.9, view_time * 1.1) + 7.0);
	vec2 rim = min(UV, 1.0 - UV) * field_size;
	float inside = smoothstep(0.0, 5.0, min(rim.x, rim.y)) * heat;
	vec2 bend = (vec2(wave, other) - 0.5) * inside * 0.06 / max(-VERTEX.z, 1.0);
	ALBEDO = textureLod(screen, SCREEN_UV + bend, 0.0).rgb;
	ALPHA = step(0.01, inside);
}
