class_name GateChoice
extends RefCounted
## One gate as a flight sees it: whether it can leave from there, and why not.

enum State { MINE, FREE, TAKEN, CLOSED }

var gate: int = 0
var state: State = State.FREE
## In words: "free at that time", or who stands there and how long.
var words: String = ""


func can_be_taken() -> bool:
	return state == State.FREE
