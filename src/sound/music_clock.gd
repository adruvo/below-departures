class_name MusicClock
extends RefCounted
## Where the music is, in seconds since the piece began. It counts on over the end of a round, never
## runs backwards, and knows nothing of players: whoever has one says what it shows.

var seconds: float = 0.0

var _round_seconds: float = 0.0
var _rounds: int = 0
var _shown: float = 0.0


## A piece begins, one round of which lasts so long.
func start(round_seconds: float) -> void:
	_round_seconds = round_seconds
	_rounds = 0
	_shown = 0.0
	seconds = 0.0


## `position` is what the player shows, which changes only when the engine has mixed a new piece of
## sound; `since_mix` is how long ago that was.
func follow(position: float, since_mix: float) -> void:
	if position < _shown - _round_seconds * 0.5:
		_rounds += 1
	_shown = position
	# The two numbers are not read in the same moment: a small step back is thrown away.
	seconds = maxf(seconds, _rounds * _round_seconds + position + since_mix)


## Rounds that are over.
func rounds() -> int:
	return floori(seconds / _round_seconds) if _round_seconds > 0.0 else 0


## Seconds until the round is over.
func left() -> float:
	return _round_seconds - fposmod(seconds, _round_seconds) if _round_seconds > 0.0 else 0.0
