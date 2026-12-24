// How a figure of person() in art/blender/machines.py is made up, and its walk: legs swing with the way
// it has made. A foot on the ground goes back exactly as fast as the figure goes forward.

// LIMBS in art/blender/kit.py, in UV2 x.
const int BODY = 0;
const int LEG_A = 1;
const int LEG_B = 2;
const int ARM_A = 3;
const int ARM_B = 4;
const int HEAD = 5;
const int CASE = 6;
const int HELD = 7;

// Two steps, in fields. A foot is on the ground for half of it.
const float STRIDE = 0.72;
const float HIP = 0.32;
const float SHOULDER = 0.54;
// How far back the arm points that has hold of a case.
const float CASE_ARM = 0.75;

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
vec3 walk(vec3 at, int limb, float gone, float stir) {
	if (limb == LEG_A || limb == LEG_B) {
		vec2 leg = swing(gone / STRIDE + (limb == LEG_A ? 0.5 : 0.0)) * stir;
		float down = max(HIP - at.y, 0.0) / HIP;
		at.x += leg.x * STRIDE * 0.25 * down;
		at.y += leg.y * 0.05 * down;
	} else if (limb == ARM_B) {
		at.x += swing(gone / STRIDE + 0.5).x * stir * 0.12 * clamp((SHOULDER - at.y) / 0.22, 0.0, 1.0);
	} else if (limb == ARM_A) {
		at.x -= 0.165 * clamp((SHOULDER - at.y) / 0.22, 0.0, 1.0);
	} else if (limb == CASE) {
		at.x += (at.y * 0.4 - 0.14) * stir;
	} else {
		at.y += abs(sin(gone / STRIDE * 6.28318)) * 0.012 * stir;
	}
	return at;
}
