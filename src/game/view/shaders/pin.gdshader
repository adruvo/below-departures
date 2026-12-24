shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled;
// A plate with round corners and a point below that shows the place it speaks about.

uniform vec4 tint : source_color = vec4(0.85, 0.17, 0.11, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Width and height with the point, in the units of the sign.
uniform vec2 extent = vec2(1.4, 1.0);

const float POINT = 0.26;
const float HALF_POINT = 0.2;
const float CORNER = 0.16;
const float EDGE = 0.045;

float plate(vec2 at) {
	vec2 half_size = vec2(extent.x, extent.y - POINT) * 0.5;
	vec2 out_by = abs(at - vec2(0.0, POINT * 0.5)) - half_size + CORNER;
	return length(max(out_by, vec2(0.0))) + min(max(out_by.x, out_by.y), 0.0) - CORNER;
}

float point(vec2 at) {
	// From the tip upwards it gets wider until it is inside the plate.
	float up = at.y + extent.y * 0.5;
	float side = (abs(at.x) * POINT - up * HALF_POINT) / length(vec2(POINT, HALF_POINT));
	return max(side, up - POINT - CORNER);
}

void fragment() {
	vec2 at = vec2(UV.x - 0.5, 0.5 - UV.y) * extent;
	float away = min(plate(at), point(at));
	float soft = fwidth(away);
	ALBEDO = mix(tint.rgb, rim.rgb, smoothstep(-EDGE - soft, -EDGE, away));
	ALPHA = 1.0 - smoothstep(-soft, 0.0, away);
}
