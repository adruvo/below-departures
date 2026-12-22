// Airports with a deck above the floor show one floor at a time. The other one stays in the
// picture: what is above is a thin veil, what is below lies in the shade. See FloorView.

#ifndef FLOORS_INCLUDED
#define FLOORS_INCLUDED

// Height of the deck, far up where there is none.
global uniform float deck;
// 0 while the lower floor is on show, 1 for the upper one.
global uniform float shown_floor;

// What is left of the upper floor while the player looks at the lower one, and the light on the
// lower one while the player looks at the deck.
const float VEIL = 0.1;
const float SHADE = 0.3;

bool is_upstairs(vec3 world) {
	return world.y > deck - 0.12;
}

// How bright a thing between the walls is.
float shade_of(vec3 world) {
	return deck > 100.0 || is_upstairs(world) ? 1.0 : mix(1.0, SHADE, shown_floor);
}

// Takes pixels out of what stands above. `at` is the place on the screen.
bool is_veiled(vec3 world, vec2 at) {
	float grain = fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715))));
	return is_upstairs(world) && grain > mix(VEIL, 1.0, shown_floor);
}

// The same for a high thing that stands on the lower floor. It goes up through the deck, so it is
// whole while its own floor is on show and ends at the deck while the other one is.
bool is_cut_off(vec3 world, vec2 at) {
	float grain = fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715))));
	return is_upstairs(world) && grain < shown_floor;
}

// How bright such a thing is, all the way up.
float shade_below() {
	return mix(1.0, SHADE, shown_floor);
}

#endif
