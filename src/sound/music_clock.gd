class_name MusicClock
extends RefCounted
## Where the music is, in seconds since the piece began. It counts on over the end of a round, never
## runs backwards, and knows nothing of players: whoever has one says what it shows.

## Further ahead than this after one frame is a wrong reading, unless the next one says it too.
const LEAP: float = 0.02

var seconds: float = 0.0
## The last reading was too far ahead to be believed at once: look again in the next frame.
var is_unsure: bool = false

var _round_seconds: float = 0.0
var _rounds: int = 0
var _shown: float = 0.0


## A piece begins, one round of which lasts so long.
func start(round_seconds: float) -> void:
	_round_seconds = round_seconds
	_rounds = 0
	_shown = 0.0
	seconds = 0.0


## Goes on by itself between two looks at the player.
func run(delta: float) -> void:
	seconds += delta


## `position` is what the player shows, which changes only when the engine has mixed a new piece of
## sound; `since_mix` is how long ago that was, `delta` how long the last call.
func follow(position: float, since_mix: float, delta: float) -> void:
	if position < _shown - _round_seconds * 0.5:
		_rounds += 1
	_shown = position
	var now: float = _rounds * _round_seconds + position + since_mix
	# The two numbers do not change in the same moment. While the engine mixes, one of them is old and
	# the sum is off by a whole piece of sound: a step back is thrown away, a leap has to come twice.
	is_unsure = now > seconds + delta + LEAP and not is_unsure
	seconds = maxf(seconds, seconds + delta if is_unsure else now)


## Rounds that are over.
func rounds() -> int:
	return floori(seconds / _round_seconds) if _round_seconds > 0.0 else 0


## Seconds until the round is over.
func left() -> float:
	return _round_seconds - fposmod(seconds, _round_seconds) if _round_seconds > 0.0 else 0.0
