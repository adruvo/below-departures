shader_type sky;
// A calm studio backdrop that follows the hour. The airport stands in front of it like a model.

uniform float day = 1.0;
uniform float dusk = 0.0;

void sky() {
	float up = EYEDIR.y;
	vec3 high = mix(vec3(0.012, 0.02, 0.05), vec3(0.24, 0.45, 0.72), day);
	vec3 low = mix(vec3(0.03, 0.04, 0.075), vec3(0.62, 0.74, 0.82), day);
	low = mix(low, vec3(0.95, 0.46, 0.2), dusk * 0.8);
	high = mix(high, vec3(0.2, 0.2, 0.42), dusk * 0.7);
	// Below the horizon: the table the model stands on.
	vec3 ground = mix(vec3(0.012, 0.016, 0.03), vec3(0.055, 0.095, 0.13), day);
	ground = mix(ground, vec3(0.13, 0.06, 0.06), dusk * 0.7);
	// A drawing board: fine lines like on the plan of the building.
	vec2 board = EYEDIR.xz / max(-up, 0.05) * 9.0;
	vec2 wide = fwidth(board) + 0.012;
	vec2 near = abs(fract(board) - 0.5);
	float line = max(smoothstep(0.5 - wide.x, 0.5, near.x), smoothstep(0.5 - wide.y, 0.5, near.y));
	ground *= 1.0 + 0.35 * line * smoothstep(0.1, 0.5, -up);
	vec3 color = mix(low, high, smoothstep(0.0, 0.6, up));
	color = mix(color, ground, smoothstep(0.02, -0.5, up));
	COLOR = color;
}
