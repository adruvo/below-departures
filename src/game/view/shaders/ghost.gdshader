shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
// Parts that are planned but not built.

uniform vec3 tint : source_color = vec3(0.3, 0.8, 1.0);

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(tint, COLOR.rgb, 0.25);
	EMISSION = tint * (0.25 + 0.9 * rim);
	ALPHA = 0.5 + 0.4 * rim;
	ROUGHNESS = 0.6;
}
