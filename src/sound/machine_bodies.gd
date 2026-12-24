class_name MachineBodies
extends RefCounted
## Which movements of the machine are heard. A big hall has hundreds a minute; two at a time are
## enough to tell what goes on. What is rare and heavy goes first, what comes all the time gets
## quieter, and the belts tell the rest.

## At most MOST bodies in WINDOW seconds. A movement waits that long for its turn, then it is gone.
const WINDOW: float = 0.1
const MOST: int = 2
## Seconds between two of a kind, in an empty hall and what a full one adds.
const PAUSE: float = 0.2
const PAUSE_WHEN_FULL: float = 0.45
## Decibels for every doubling of how many move at once, and the most of it.
const CROWD: Vector2 = Vector2(3.0, 6.0)
## Decibels a doubling takes away once a kind was heard so often in the last seconds.
const TIRED: Vector2 = Vector2(1.5, 9.0)
const TIRED_COUNT: float = 12.0
const MEMORY: float = 20.0
## How much weight something has that was not heard for so long.
const NEWS: float = 9.0
const FAR_AWAY: float = -7.0
const SPREAD: float = 1.2
## Nothing in a hall begins on the same millisecond.
const LOOSE: float = 0.028


## Movements of one kind that nobody has heard yet.
class Waiting:
	extends RefCounted
	var rule: SoundRule
	var count: int = 0
	var side: float = 0.0
	var since: float


var _chance: RandomNumberGenerator
var _waiting: Dictionary[StringName, Waiting] = {}
var _heard: Dictionary[StringName, PackedFloat64Array] = {}
var _last: PackedFloat64Array = PackedFloat64Array()


func _init(chance: RandomNumberGenerator) -> void:
	_chance = chance


func report(rule: SoundRule, count: int, side: float, now: float) -> void:
	var waiting: Waiting = _waiting.get(rule.name)
	if waiting == null:
		waiting = Waiting.new()
		waiting.rule = rule
		waiting.since = now
		_waiting[rule.name] = waiting
	waiting.count += count
	waiting.side = side


## `share` says how full the airport is, `closeness` how near the camera, both 0 to 1.
func advance(now: float, share: float, closeness: float) -> Array[SoundCue]:
	var cues: Array[SoundCue] = []
	if _waiting.is_empty():
		return cues
	while not _last.is_empty() and _last[0] <= now - WINDOW:
		_last.remove_at(0)
	for waiting: Waiting in _by_weight(now):
		if now - waiting.since > WINDOW:
			_waiting.erase(waiting.rule.name)
		elif _last.size() < MOST and not _pauses(waiting.rule.name, now, share):
			_waiting.erase(waiting.rule.name)
			cues.append(_cue(waiting, now, closeness))
	return cues


func forget() -> void:
	_waiting.clear()


func _by_weight(now: float) -> Array[Waiting]:
	var order: Array[Waiting] = _waiting.values()
	for waiting: Waiting in order:
		_prune(waiting.rule.name, now)
	order.sort_custom(func(a: Waiting, b: Waiting) -> bool: return _wish(a) > _wish(b))
	return order


func _wish(waiting: Waiting) -> float:
	var times: int = _times(waiting.rule.name).size()
	return waiting.rule.weight * (NEWS if times == 0 else 1.0 + 0.3 / times)


func _pauses(sound: StringName, now: float, share: float) -> bool:
	var times: PackedFloat64Array = _times(sound)
	return not times.is_empty() and now - times[-1] < PAUSE + PAUSE_WHEN_FULL * share


func _cue(waiting: Waiting, now: float, closeness: float) -> SoundCue:
	var sound: StringName = waiting.rule.name
	var crowd: float = minf(CROWD.x * _doublings(waiting.count), CROWD.y)
	var volume: float = crowd - tiredness(_times(sound).size()) + FAR_AWAY * (1.0 - closeness)
	volume += waiting.rule.level + _chance.randfn(0.0, SPREAD)
	if not _heard.has(sound):
		_heard[sound] = PackedFloat64Array()
	_heard[sound].append(now)
	_last.append(now)
	var at: float = now + _chance.randf_range(0.0, LOOSE)
	return SoundCue.create(sound, SoundRule.Rank.MACHINE, at).with(volume, waiting.side)


## Decibels that a sound loses which was heard so many times lately.
static func tiredness(times: int) -> float:
	return minf(TIRED.x * _doublings(1.0 + times / TIRED_COUNT), TIRED.y)


static func _doublings(of: float) -> float:
	return log(of) / log(2.0)


func _times(sound: StringName) -> PackedFloat64Array:
	return _heard.get(sound, PackedFloat64Array())


func _prune(sound: StringName, now: float) -> void:
	if not _heard.has(sound):
		return
	while not _heard[sound].is_empty() and _heard[sound][0] <= now - MEMORY:
		_heard[sound].remove_at(0)
