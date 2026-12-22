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
	vec3 ground = mix(vec3(0.014, 0.017, 0.028), vec3(0.2, 0.25, 0.29), day);
	ground = mix(ground, vec3(0.2, 0.11, 0.09), dusk * 0.7);
	vec3 color = mix(low, high, smoothstep(0.0, 0.6, up));
	color = mix(color, ground, smoothstep(0.02, -0.5, up));
	COLOR = color;
}
