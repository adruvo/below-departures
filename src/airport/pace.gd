class_name Pace
extends RefCounted
## Turns real time into steps of the simulation. The simulation is asked for a new picture
## BEATS times a second at every speed; faster means more steps per beat. Between two beats the
## shaders glide, `share` says how far.

const BEATS: float = 20.0
const SPEEDS: PackedInt32Array = [1, 2, 4, 8]
## A long hitch is skipped instead of being caught up with.
const MOST_BEATS: int = 4

var paused: bool = false
var level: int = 0
## From 0 (last picture) to 1 (this picture).
var share: float = 1.0

var _waiting: float = 0.0


func speed() -> int:
	return SPEEDS[level]


func change(by: int) -> void:
	level = clampi(level + by, 0, SPEEDS.size() - 1)


## Real seconds in, steps of the simulation out. 0 means the picture stays the same.
func advance(delta: float) -> int:
	if paused:
		return 0
	_waiting += delta * BEATS
	var beats: int = int(_waiting)
	_waiting -= float(beats)
	share = _waiting
	return mini(beats, MOST_BEATS) * speed()


## Seconds that pass in the airport while `delta` passes for the player.
func airport_seconds(delta: float) -> float:
	return 0.0 if paused else delta * float(speed())
