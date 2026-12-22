// Moves an instance along the way from the last snapshot to this one. `back` leads to where it
// was: x, y, z in the world and a turn.

global uniform float step_share;

void glide(inout vec3 vertex, inout vec3 normal, vec4 back, mat3 model) {
	float left = 1.0 - step_share;
	float s = sin(back.w * left);
	float c = cos(back.w * left);
	// Turning around the bag's own middle keeps the way back in world space simple.
	vertex.xz = vec2(c * vertex.x + s * vertex.z, -s * vertex.x + c * vertex.z);
	normal.xz = vec2(c * normal.x + s * normal.z, -s * normal.x + c * normal.z);
	vertex += transpose(model) * (back.xyz * left);
}
