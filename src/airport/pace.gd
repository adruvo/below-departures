class_name Pace
extends RefCounted
## Turns real time into steps of the simulation. The simulation is asked for a new picture
## BEATS times a second at every speed; faster means more steps per beat. Between two beats the
## shaders glide, `share` says how far.
##
## The steps of a beat are due half a beat early. In a big airport they and the new picture take
## some milliseconds, and to send that picture to the graphics card takes more: that way the two
## fall into different frames.

const BEATS: float = 20.0
const SPEEDS: PackedInt32Array = [1, 2, 4, 8, 16]
## As fast as time runs while bags are stuck somewhere.
const MOST_WHEN_STUCK: int = 8
## A long hitch is skipped instead of being caught up with.
const MOST_BEATS: int = 4
## So far into a beat the steps of the next one are due.
const EARLY: float = 0.5
## Steps a frame while time runs ahead to the next thing that needs somebody. A day of nine minutes
## in which nothing happens is over in a quarter of a minute.
const AHEAD_STEPS: int = 12

var paused: bool = false
var level: int = 0
## Time in the airport beside time outside, 1 but for the last evening.
var tempo: float = 1.0
## Bags stand still somewhere. The highest speed waits until they go on.
var is_stuck: bool = false
## Time runs ahead until something happens. The speed comes back afterwards.
var is_running_ahead: bool = false
## From 0 (last picture) to 1 (this picture).
var share: float = 1.0
## Whether the picture after the last steps is to be shown in this frame.
var is_beat: bool = false
## Whether the steps of the next beat are done and wait to be shown.
var is_ahead: bool = false

var _waiting: float = 0.0


func speed() -> int:
	return mini(SPEEDS[level], MOST_WHEN_STUCK) if is_stuck else SPEEDS[level]


func change(by: int) -> void:
	is_running_ahead = false
	level = clampi(level + by, 0, SPEEDS.size() - 1)


## Another speed, chosen by the player.
func choose(wanted: int) -> void:
	level = wanted
	paused = false
	is_running_ahead = false


## Real seconds in, steps of the simulation out.
func advance(delta: float) -> int:
	is_beat = false
	if paused:
		return 0
	if is_running_ahead:
		is_beat = true
		is_ahead = false
		share = 1.0
		return AHEAD_STEPS
	_waiting += delta * BEATS * tempo
	var beats: int = int(_waiting)
	_waiting -= float(beats)
	share = _waiting
	is_beat = beats > 0
	var due: int = mini(beats, MOST_BEATS)
	if is_beat:
		due -= int(is_ahead)
		is_ahead = false
	elif share >= EARLY and not is_ahead:
		due = 1
		is_ahead = true
	return due * speed()


## While time stands still somebody looks elsewhere: the picture whose steps are done already comes
## now, at its beginning.
func show_waiting() -> void:
	is_beat = is_ahead
	if is_ahead:
		is_ahead = false
		share = 0.0
		_waiting = 0.0


## The day is over: its last picture is shown now, and nothing is left for the next morning.
func finish() -> void:
	is_beat = true
	is_ahead = false
	is_running_ahead = false


## Seconds that pass in the airport while `delta` passes for the player.
func airport_seconds(delta: float) -> float:
	if paused:
		return 0.0
	return AHEAD_STEPS / BEATS if is_running_ahead else delta * tempo * float(speed())
