// Everybody made by person() in art/blender/machines.py, the dog, and what they hold in their hands.
// A figure stands or goes straight ahead (figure.gd): INSTANCE_CUSTOM is when it set out, how far it
// goes, how it was turned before, and what it does. The rest happens here, by the clock.

#include "walk.gdshaderinc"

// Fields a second, Figure.SPEED.
const float SPEED = 1.5;

// Figure.Pose
const int SIT = 1;
const int READ = 2;
const int SLEEP = 3;
const int KNIT = 4;
const int SIP = 5;
const int CARRY = 6;
const int SWEEP = 7;
const int MEND = 8;
const int WAVE = 9;
const int TALK = 10;
const int DRINK = 11;
const int DOG = 12;
const int PERCH = 13;
const int DOWN = 14;
const int KNEEL = 15;
const int LIE = 16;
const int WITHOUT_CASE = 32;

// Turns a point around a hinge that lies across the figure. What hangs down goes ahead.
void bend(inout vec3 at, inout vec3 normal, vec2 hinge, float angle) {
	mat2 turn = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	at.xy = hinge + turn * (at.xy - hinge);
	normal.xy = turn * normal.xy;
}

void swivel(inout vec3 at, inout vec3 normal, float angle) {
	mat2 turn = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	at.xz = turn * at.xz;
	normal.xz = turn * normal.xz;
}

// 0 most of the time and 1 now and then, softly.
float now_and_then(float clock, float seed, float rate) {
	return smoothstep(0.55, 0.8, sin(clock * rate + seed * 40.0));
}

// Legs on a seat: the thigh lies, the shin hangs down to the floor. `lift` is how much higher than
// a hip this seat is.
void sit_down(inout vec3 at, inout vec3 normal, float down, float lift, bool hangs) {
	float knee = HIP * 0.5;
	if (at.y > knee) {
		bend(at, normal, vec2(0.0, HIP), 1.5708 * down);
		return;
	}
	float foot = hangs ? HIP - knee : 0.0;
	float low = at.y < 0.05 ? foot + at.y - lift * down : mix(foot + 0.05 - lift * down, HIP, (at.y - 0.05) / (knee - 0.05));
	at = mix(at, vec3(at.x + knee, low, at.z), down);
}

void trot(inout vec3 at, int limb, float gone, float stir, float clock) {
	if (limb == LEG_A || limb == LEG_B) {
		vec2 leg = swing(gone / 0.36 + (limb == LEG_A ? 0.0 : 0.5)) * stir;
		float down = clamp((0.16 - at.y) / 0.16, 0.0, 1.0);
		at.x += leg.x * 0.09 * down;
		at.y += leg.y * 0.03 * down;
	} else if (limb == ARM_A) {
		at.z += sin(clock * 9.0) * 0.07 * clamp((-at.x - 0.13) / 0.13, 0.0, 1.0);
	}
}

// `size` is how big the figure is, `glance` the angle to what is worth a look, 0 for
// nothing, and how long they look: 0 now and then, 1 all the time, and then down.
void figure(inout vec3 at, inout vec3 normal, int limb, vec4 told, float size, vec2 glance, float clock) {
	int what = int(told.w);
	float part = fract(told.w) / 0.99;
	bool has_case = what < WITHOUT_CASE;
	int pose = what % WITHOUT_CASE;
	float since = max(clock - told.x, 0.0);
	float gone = min(since * SPEED, told.y);
	float stir = smoothstep(0.0, 0.1, gone) * smoothstep(0.0, 0.1, told.y - gone);
	float settled = smoothstep(0.15, 0.6, since);
	float seed = fract(told.x * 0.371);
	float walked = gone / size + part * STRIDE;
	bool sits = (pose >= SIT && pose <= SIP) || pose == PERCH;
	float ahead = 0.0;
	float busy = 0.0;
	float nod = 0.0;
	float lean = 0.0;
	float yaw = 0.0;
	if (pose == DOG) {
		trot(at, limb, walked, stir, clock);
		if (limb == HEAD) {
			swivel(at, normal, 0.6 * sin(clock * 0.7 + seed * 9.0) * now_and_then(clock, seed, 0.9));
		}
	} else {
		if (pose == READ) {
			ahead = 0.95;
			nod = -0.25;
		} else if (pose == KNIT) {
			ahead = 0.95;
			busy = 0.12 * sin(clock * 7.0);
			nod = -0.3;
		} else if (pose == SLEEP) {
			ahead = 0.5;
			nod = -0.45 + 0.08 * sin(clock * 1.1 + seed * 6.0);
		} else if (pose == CARRY) {
			ahead = 1.3;
		} else if (pose == SWEEP) {
			ahead = 0.75;
			yaw = 0.4 * sin(clock * 2.6) * settled;
			lean = 0.15;
			nod = -0.25;
		} else if (pose == MEND) {
			ahead = 1.2;
			busy = 0.25 * sin(clock * 5.0);
			lean = 0.4;
		} else if (pose == KNEEL) {
			ahead = 0.55;
			lean = 0.3;
			nod = -0.3;
		} else if (pose == LIE) {
			ahead = 2.4;
			nod = 0.75;
		} else if (sits) {
			ahead = 0.6;
		}
		ahead *= settled;
		float sip = (pose == SIP || pose == DRINK) ? 0.95 + 0.65 * now_and_then(clock, seed, 0.5) : 0.0;
		if (limb == LEG_A || limb == LEG_B) {
			if (sits) {
				sit_down(at, normal, settled, part * 0.5, pose == PERCH);
			} else {
				at = walk(at, limb, walked, stir);
				float knee = HIP * 0.5;
				if (pose == KNEEL && at.y < knee) {
					bend(at, normal, vec2(0.0, knee), -1.5708 * settled);
				} else if (pose == LIE && limb == LEG_A && at.y < knee) {
					// One foot in the air, as children lie.
					bend(at, normal, vec2(0.0, knee), -(1.2 + 0.35 * sin(clock * 1.7 + seed * 9.0)) * settled);
				}
			}
		} else if (limb == ARM_A || limb == ARM_B) {
			float arm = ahead;
			if (pose == CARRY || sits || pose == SWEEP || pose == MEND || pose == KNEEL || pose == LIE) {
				arm += limb == ARM_B ? busy : -busy;
			} else if (limb == ARM_A && has_case) {
				arm = -CASE_ARM;
			} else {
				arm = 0.55 * stir * swing(walked / STRIDE + (limb == ARM_A ? 0.0 : 0.5)).x;
			}
			if (limb == ARM_B) {
				arm = max(arm, sip * settled);
				if (pose == WAVE) {
					arm = settled * (2.7 + 0.25 * sin(clock * 8.0));
				} else if (pose == TALK) {
					arm += settled * now_and_then(clock, seed, 0.8) * (0.9 + 0.25 * sin(clock * 5.0));
				}
			}
			bend(at, normal, vec2(0.0, SHOULDER), arm);
		} else if (limb == HEAD) {
			at.y -= 0.6;
			bend(at, normal, vec2(0.0), nod * settled - 0.4 * glance.y);
			swivel(at, normal, glance.x * max(now_and_then(clock, seed, 0.45), glance.y) * (1.0 - stir));
			at.y += 0.6;
		} else if (limb == CASE) {
			if (!has_case) {
				at = vec3(0.0, 0.3, 0.0);
			} else if (sits) {
				at.xz += vec2(0.44, -0.3);
				at.y -= part * 0.5;
			} else {
				at.x += (at.y * 0.4 - 0.14) * stir;
			}
		} else if (limb == HELD && pose != CARRY) {
			bend(at, normal, vec2(0.0, SHOULDER), limb == HELD && sip > 0.0 ? sip - 0.95 : busy * 0.4);
		}
		if (limb == BODY || limb == HEAD || limb == HELD || limb == ARM_A || limb == ARM_B) {
			at.y += abs(sin(walked / STRIDE * 6.28318)) * 0.012 * stir;
			bend(at, normal, vec2(0.0, HIP), -lean * settled);
			swivel(at, normal, yaw);
		}
		if (pose == KNEEL) {
			at.y -= (HIP * 0.5 - 0.05) * settled;
		} else if (pose == LIE) {
			// On the belly, the nose on the glass.
			bend(at, normal, vec2(0.0, 0.1), -1.5708 * settled);
			at.x -= 0.4 * settled;
		}
		at.y += sits ? part * 0.5 * settled : 0.0;
		at.y -= pose == MEND && limb != LEG_A && limb != LEG_B ? 0.04 * settled : 0.0;
	}
	if (pose == DOWN) {
		at.y -= gone * 1.1 / size;
	}
	swivel(at, normal, told.z * (1.0 - smoothstep(0.0, 0.3, since)));
	at.x += gone / size;
}
