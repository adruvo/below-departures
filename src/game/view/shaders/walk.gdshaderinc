// Walking, for every figure of person() in art/blender/machines.py: legs and arms swing with the way
// it has made. A foot on the ground goes back exactly as fast as the figure goes forward.

// Two steps, in fields. A foot is on the ground for half of it.
const float STRIDE = 0.72;
const float HIP = 0.32;
const float SHOULDER = 0.54;

// Where a leg is in its step: from 1 (in front) to -1 (behind) on the ground, then back in the air.
// y is how high it is lifted.
vec2 swing(float phase) {
	phase = fract(phase);
	if (phase < 0.5) {
		return vec2(1.0 - 4.0 * phase, 0.0);
	}
	float air = (phase - 0.5) * 2.0;
	return vec2(-cos(air * 3.14159), sin(air * 3.14159));
}

// `at` is a point of the model, +x is ahead. `gone` is the way in fields, `stir` 0 standing still.
vec3 walk(vec3 at, float gone, float stir) {
	float side = at.z > 0.0 ? 0.5 : 0.0;
	float reach = STRIDE * 0.25;
	if (at.y < HIP && abs(at.z) < 0.12) {
		vec2 leg = swing(gone / STRIDE + side) * stir;
		float down = (HIP - at.y) / HIP;
		at.x += leg.x * reach * down;
		at.y += leg.y * 0.05 * down;
	} else if (at.y < SHOULDER + 0.03 && abs(at.z) > 0.115 && abs(at.z) < 0.21) {
		vec2 arm = swing(gone / STRIDE + 0.5 - side) * stir;
		at.x += arm.x * 0.12 * clamp((SHOULDER - at.y) / 0.22, 0.0, 1.0);
	} else if (at.y >= HIP) {
		at.y += abs(sin(gone / STRIDE * 6.28318)) * 0.012 * stir;
	}
	return at;
}
