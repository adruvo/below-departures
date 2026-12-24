class_name Turn
extends RefCounted
## Whoever looks at the airport again and again takes turns: all of them ask for one, and each gets
## another moment of the same half second. Together in one frame they would cost more than the
## picture.

## How often there is a turn, for everybody.
const EVERY: float = 0.5
## Steps of the golden section never meet again.
const APART: float = 0.618034

static var _given: int = 0

## Seconds until the next one. The first is at once.
var _left: float = 0.0
var _delay: float = 0.0


static func take() -> Turn:
	var turn: Turn = Turn.new()
	turn._delay = EVERY * fposmod(_given * APART, 1.0)
	_given += 1
	return turn


func is_due(seconds: float) -> bool:
	_left -= seconds
	if _left > 0.0:
		return false
	_left = maxf(_left + EVERY, 0.0) + _delay
	_delay = 0.0
	return true
