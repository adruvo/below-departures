class_name JamWatch
extends RefCounted
## A jam is told by a dull knock on every second beat. It begins only when the jam stays, it gets
## fainter, and after a while it leaves the player alone. When all belts run again, a run goes up.

const STARTS_AFTER: float = 1.5
const BEATS: int = 2
## Every knock is this much softer than the last one, down to the lowest.
const FAINTER: float = 0.7
const FAINTEST: float = 9.0
const MOST_KNOCKS: int = 20
## Between two knocks while nobody keeps time.
const PLAIN_SECONDS: float = 1.0

var _since: float = 0.0
var _knocks: int = 0
var _next: float = 0.0
var _is_over: bool = false


## `count` places where bags stand. `beat` is how long a beat of the music lasts.
func advance(delta: float, count: int, beat: float = 0.0) -> bool:
	_is_over = false
	if count == 0:
		_is_over = _knocks > 0
		_since = 0.0
		_knocks = 0
		return false
	_since += delta
	_next -= delta
	if _since < STARTS_AFTER or _knocks >= MOST_KNOCKS or (_knocks > 0 and _next > 0.0):
		return false
	_next = BEATS * beat if beat > 0.0 else PLAIN_SECONDS
	_knocks += 1
	return true


## Whether the band holds its breath.
func is_jammed() -> bool:
	return _knocks > 0


## True once, when the last jam is gone.
func is_over() -> bool:
	return _is_over


## Decibels of the knock that just came.
func level() -> float:
	return -minf(FAINTER * maxi(_knocks - 1, 0), FAINTEST)
