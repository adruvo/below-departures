class_name MusicClock
extends RefCounted
## Where the music is, in seconds since the piece began. It counts on over the end of a round, never
## runs backwards, and knows nothing of players: whoever has one says what it shows.

## A reading further away than this from where the clock should be is wrong, unless the next one
## says it too.
const LEAP: float = 0.02

var seconds: float = 0.0
## The last reading was far away from the clock: look again in the next frame.
var is_off: bool = false

var _round_seconds: float = 0.0
var _rounds: int = 0
var _shown: float = 0.0


## A piece begins, one round of which lasts so long.
func start(round_seconds: float) -> void:
	_round_seconds = round_seconds
	_rounds = 0
	_shown = 0.0
	is_off = false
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
	# the sum is a whole piece of sound too high or too low. So a leap has to come twice, and until
	# then the clock runs on by itself. It waits where the sound has really fallen behind.
	var was_off: bool = is_off
	is_off = absf(now - seconds - delta) > LEAP
	seconds = seconds + delta if is_off and not was_off else maxf(seconds, now)


## Rounds that are over.
func rounds() -> int:
	return floori(seconds / _round_seconds) if _round_seconds > 0.0 else 0


## Seconds until the round is over.
func left() -> float:
	return _round_seconds - fposmod(seconds, _round_seconds) if _round_seconds > 0.0 else 0.0
