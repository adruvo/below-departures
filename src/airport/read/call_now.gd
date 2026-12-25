class_name CallNow
extends RefCounted
## Somebody waits for an answer: on the telephone in the middle of a day, or with a page at night.

var id: String = ""
var words: String = ""
## Whoever it is, null for a stranger.
var face: Texture2D
var answers: Array[AnswerNow] = []
## Second of the day at which nobody waits any more, INF for a page, which waits until the morning.
var until: float = INF
## Seconds it waits in all, for the bar that runs out.
var patience: float = 0.0


func is_page() -> bool:
	return is_inf(until)
