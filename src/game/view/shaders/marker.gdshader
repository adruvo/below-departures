shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled;
// Frame around fields: the pointer, a selection, an area to copy or clear.

uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.17, 1.0);
uniform vec2 fields = vec2(1.0, 1.0);

void fragment() {
	vec2 at = UV * fields;
	vec2 inner = min(at, fields - at);
	float edge = min(inner.x, inner.y);
	float corner = step(max(inner.x, inner.y), 0.34);
	float frame = smoothstep(0.075, 0.05, edge) * max(corner, step(1.5, max(fields.x, fields.y)));
	ALBEDO = tint.rgb;
	ALPHA = max(frame, 0.16) * tint.a;
}
