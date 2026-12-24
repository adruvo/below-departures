class_name GateFinder
extends RefCounted
## Which gate a point of the screen means: the one whose doorway or number is nearest to it.

## How far away it may be, on a canvas of 1080 units.
const REACH: float = 110.0
## The number over a gate hangs so high.
const TOP: float = 3.2


## From 0, -1 when none is near.
static func near(at: Vector2, airport: Airport, rig: CameraRig) -> int:
	var nearest: int = -1
	var least: float = REACH
	for gate: int in airport.stand_count():
		var foot: Vector3 = Floors.spot(airport.chute_cell(gate), 0.0)
		if rig.camera.is_position_behind(foot):
			continue
		var low: Vector2 = rig.camera.unproject_position(foot)
		var high: Vector2 = rig.camera.unproject_position(foot + Vector3.UP * TOP)
		var way: float = Geometry2D.get_closest_point_to_segment(at, low, high).distance_to(at)
		if way < least:
			least = way
			nearest = gate
	return nearest
