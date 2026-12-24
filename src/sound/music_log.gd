class_name MusicLog
extends RefCounted
## Remembers when each tune was heard, over days, nights and airports, so that none comes back while
## it is still in the ear.

## Real seconds.
const MEMORY: float = 20.0 * 60.0

var _now: float = 0.0
var _heard: Dictionary[StringName, float] = {}


func advance(delta: float) -> void:
	_now += delta


func now() -> float:
	return _now


func hear(tune: StringName) -> void:
	_heard[tune] = _now


func is_fresh(tune: StringName) -> bool:
	return _now - _heard.get(tune, -INF) >= MEMORY


## The place of the tune that was heard longest ago. `chance`, 0 to 1, decides between those that
## nobody has heard yet.
func longest_ago(tunes: Array[StringName], chance: float) -> int:
	var unheard: PackedInt32Array = PackedInt32Array()
	var best: int = 0
	for index: int in tunes.size():
		if not _heard.has(tunes[index]):
			unheard.append(index)
		elif _heard[tunes[index]] < _heard.get(tunes[best], INF):
			best = index
	if unheard.is_empty():
		return best
	return unheard[mini(int(chance * unheard.size()), unheard.size() - 1)]
