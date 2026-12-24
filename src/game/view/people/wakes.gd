class_name Wakes
extends RefCounted
## Calls somebody at a time of the clock. A frame in which nobody is due costs nothing, however many
## wait.

const BEAT: float = 0.05

var _due: Dictionary[int, Array] = {}
var _done: int = 0


func call_at(time: float, what: Callable) -> void:
	var beat: int = maxi(ceili(time / BEAT), _done + 1)
	if not _due.has(beat):
		_due[beat] = []
	_due[beat].append(what)


## Calls everybody whose time has come, in order.
func pass_to(now: float) -> void:
	var beat: int = floori(now / BEAT)
	while _done < beat:
		_done += 1
		if _due.has(_done):
			for what: Callable in _due[_done]:
				what.call()
			_due.erase(_done)
