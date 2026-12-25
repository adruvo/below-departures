shader_type spatial;
// The table of the Model Room: long planks of one calm wood, and the pool of light a lamp throws on
// it. What lies in the pool is seen, the rest falls into dusk.

uniform vec3 wood : source_color = vec3(0.41, 0.265, 0.175);
uniform vec3 dark_wood : source_color = vec3(0.32, 0.2, 0.128);
// The middle of the light on the table and how far it reaches.
uniform vec2 pool = vec2(0.0);
uniform float reach = 40.0;

const float PLANK = 9.0;
const float PLANK_LENGTH = 130.0;
const float DUSK = 0.2;

varying vec2 at;

float dots(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	float back = mix(dots(cell), dots(cell + vec2(1.0, 0.0)), part.x);
	float front = mix(dots(cell + vec2(0.0, 1.0)), dots(cell + vec2(1.0)), part.x);
	return mix(back, front, part.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float row = floor(at.y / PLANK);
	float along = at.x + dots(vec2(row, 7.0)) * PLANK_LENGTH;
	float piece = floor(along / PLANK_LENGTH);
	vec2 shift = vec2(dots(vec2(row, piece)), dots(vec2(piece, row + 3.0))) * 60.0;

	// Rings that bend slowly, and fibres that vanish before they would flicker.
	float bend = cloud(vec2(along * 0.03, at.y * 0.16) + shift) * 5.0;
	float rings = 0.5 + 0.5 * sin((at.y * 0.9 + bend) * 3.2);
	float fibre = cloud(vec2(along * 0.45, at.y * 9.0) + shift);
	float fine = 1.0 - smoothstep(0.06, 0.25, fwidth(at.y));
	float grain = rings * 0.4 + mix(0.5, fibre, fine) * 0.35 + cloud(vec2(along * 0.05, at.y * 0.5) + shift) * 0.25;
	vec3 color = mix(wood, dark_wood, grain) * (0.96 + 0.08 * dots(vec2(piece, row)));

	float to_side = min(fract(at.y / PLANK), 1.0 - fract(at.y / PLANK)) * PLANK;
	float to_end = min(fract(along / PLANK_LENGTH), 1.0 - fract(along / PLANK_LENGTH)) * PLANK_LENGTH;
	float seam = 1.0 - smoothstep(0.03, 0.1 + fwidth(at.y), min(to_side, to_end));
	color *= 1.0 - 0.45 * seam;

	float away = length((at - pool) * vec2(0.85, 1.0)) / reach;
	float lit = 1.0 - smoothstep(0.25, 1.35, away);
	ALBEDO = color * mix(vec3(DUSK) * vec3(0.82, 0.88, 1.1), vec3(1.0, 0.96, 0.88), lit);
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
}
