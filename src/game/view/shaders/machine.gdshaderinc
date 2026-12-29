// Parts of the machine, drawn as a MultiMesh. INSTANCE_CUSTOM holds the lines whose belts run
// here. See picture::models for which is which.

#include "surface.gdshaderinc"
#include "overlay.gdshaderinc"
#include "pit_light.gdshaderinc"

// Three values per line: how far its belt ran at the last snapshot and now, and how badly it is
// jammed.
global uniform sampler2D belt_travel : filter_nearest;
global uniform float step_share;

uniform sampler2D symbols : source_color, filter_linear_mipmap;

varying vec3 model_at;
varying vec3 model_facing;
varying flat int kind;
varying float flash;
varying flat float jam;
#ifdef TALL
// The floor it stands on. Pieces that move up and down are told, all others stand on it.
instance uniform float home = -1.0;
varying flat float ground;
#endif

const float ARM_ANGLE = 0.82;
const float BOOM_ANGLE = 1.4;
// See picture::models.
const float ASIDE = 0.75;

mat2 turn_by(float angle) {
	return mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
}

void vertex() {
	kind = int(UV2.y + 0.5);
	float since = max(view_time - INSTANCE_CUSTOM.z, 0.0);
	flash = 0.0;
	jam = 0.0;
	if (kind == BELT) {
		int line = int(INSTANCE_CUSTOM[int(UV2.x + 0.5)]);
		if (line >= 0) {
			vec3 ran = texelFetch(belt_travel, ivec2(line % 256, line / 256), 0).rgb;
			UV.y -= mix(ran.x, ran.y, step_share);
			jam = ran.z;
		}
	} else if (kind == LAMP) {
		flash = exp(-since * 5.0);
	} else if (kind == ARM) {
		// Swings over the belt around its hinge and back.
		float swing = smoothstep(0.0, 0.09, since) * (1.0 - smoothstep(0.32, 0.6, since));
		float angle = -sign(UV.y) * swing * ARM_ANGLE;
		vec2 arm = VERTEX.xz - UV;
		float s = sin(angle);
		float c = cos(angle);
		VERTEX.xz = UV + vec2(c * arm.x - s * arm.y, s * arm.x + c * arm.y);
		NORMAL.xz = vec2(c * NORMAL.x - s * NORMAL.z, s * NORMAL.x + c * NORMAL.z);
	}
	else if (kind == VANE || kind == VANE_BACK) {
		// The part of the first line number behind the point: how far the pointer has turned to the side.
		float turned = smoothstep(0.0, 1.0, fract(max(INSTANCE_CUSTOM.x, 0.0)) / ASIDE);
		VERTEX.xz = UV + turn_by(-sign(UV.y) * turned * PI * 0.5) * (VERTEX.xz - UV);
		NORMAL.xz = turn_by(-sign(UV.y) * turned * PI * 0.5) * NORMAL.xz;
		flash = turned;
	}
	else if (kind == BOOM || kind == BOOM_BACK) {
		// Lies across the belt, and stands up once the bar is open. UV holds the height and the depth of its hinge.
		float open = smoothstep(0.0, 1.0, fract(max(INSTANCE_CUSTOM.x, 0.0)) / ASIDE);
		mat2 lifted = turn_by(sign(UV.y) * open * BOOM_ANGLE);
		VERTEX.yz = UV + lifted * (VERTEX.yz - UV);
		NORMAL.yz = lifted * NORMAL.yz;
		flash = 1.0 - open;
	}
	else if (kind == CAR) {
		// Up or down with the bag, then back for the next one. UV.y says how far.
		VERTEX.y += UV.y * smoothstep(0.0, 1.2, since) * (1.0 - smoothstep(1.5, 1.95, since));
	}
	model_at = VERTEX;
	model_facing = NORMAL;
#ifdef TALL
	ground = home < 0.0 ? MODEL_MATRIX[3].y : home;
#endif
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float shade = shade_of(world);
#ifdef TALL
	bool is_below = ground < deck - 0.5;
	if (is_below ? is_cut_off(world, FRAGCOORD.xy) : is_veiled(world, FRAGCOORD.xy)) {
		discard;
	}
	shade = is_below ? shade_below() : shade;
#elif defined(TWO_FLOORS)
	if (is_veiled(world, FRAGCOORD.xy)) {
		discard;
	}
#endif
#ifdef TWO_FLOORS
	if (hides_last_bag(world, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy)) {
		discard;
	}
#endif
	Surface s;
	if (kind == BELT) {
		float detail = 1.0 - smoothstep(0.02, 0.07, fwidth(UV.y));
		s = belt_surface(COLOR.rgb, UV.x, UV.y, detail);
		// A belt that stands still is lit red along both sides.
		float side = smoothstep(0.3, 0.44, abs(UV.x - 0.5));
		s.albedo = mix(s.albedo, ALARM * 0.6, side * jam);
		s.emission += ALARM * side * jam * (0.7 + 0.6 * pulse_of(3.0));
	} else {
		s = surface_of(kind, COLOR.rgb, model_at, model_facing, flash);
	}
	if (kind == VANE) {
		s.emission = COLOR.rgb * flash * 1.7;
	}
	if (kind == BOOM) {
		// Shut it is the lit thing on the belt, open it is only a pole.
		s.emission = COLOR.rgb * flash * 0.55;
	}
	if (kind == SYMBOL) {
		// The question mark of lost and found, the last picture of the atlas.
		float ink = texture(symbols, (vec2(7.0, 3.0) + UV) / vec2(8.0, 4.0)).a;
		s.albedo = mix(COLOR.rgb, vec3(0.02), ink);
	}
	s.albedo = step_back_white(s.albedo);
	turn_grey(s.albedo, s.emission);
	if (kind == BELT) {
		show_heat(s.albedo, s.emission, world);
	}
	s.emission = s.emission * shade + hall_shine(s, world, mat3(INV_VIEW_MATRIX) * NORMAL, mat3(INV_VIEW_MATRIX) * VIEW);
	ALBEDO = s.albedo * shade * modest_daylight(world, s.albedo);
	EMISSION = s.emission;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
}
