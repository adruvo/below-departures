class_name MusicLayers
extends RefCounted
## How loud each layer of a piece is: the calm one always, bass and drums with the first bags, the
## third with many, the tune when it is its turn. A jam takes the drums away. Nothing jumps.

const CALM: String = "calm"
const RUN: String = "run"
const BUSY: String = "busy"
const TUNE: String = "tune"
## Shares of a full airport between which a layer opens.
const RUN_OPENS: Vector2 = Vector2(0.06, 0.2)
const BUSY_OPENS: Vector2 = Vector2(0.35, 0.6)
const TUNE_LEVEL: float = 0.9
## What a jam leaves of them.
const RUN_IN_JAM: float = 0.3
const REST_IN_JAM: float = 0.08
## Seconds in which most of a change is done.
const LOAD_SECONDS: float = 4.0
const JAM_SECONDS: float = 1.2

var share: float = 0.0
var is_jammed: bool = false
## Only the calm layer, while the clock stands.
var is_calm: bool = false
var has_tune: bool = false

var _levels: Dictionary[String, float] = {CALM: 1.0, RUN: 0.0, BUSY: 0.0, TUNE: 0.0}
var _jam: float = 0.0


func advance(delta: float) -> void:
	_jam = _towards(_jam, float(is_jammed), delta, JAM_SECONDS)
	_lead(RUN, 0.0 if is_calm else _opened(RUN_OPENS), delta)
	_lead(BUSY, 0.0 if is_calm else _opened(BUSY_OPENS), delta)
	_lead(TUNE, TUNE_LEVEL if has_tune and not is_calm else 0.0, delta)


## Linear, 0 to 1.
func level(layer: String) -> float:
	match layer:
		RUN:
			return _levels[RUN] * lerpf(1.0, RUN_IN_JAM, _jam)
		CALM:
			return 1.0
		_:
			return _levels[layer] * lerpf(1.0, REST_IN_JAM, _jam)


func _opened(between: Vector2) -> float:
	return clampf(inverse_lerp(between.x, between.y, share), 0.0, 1.0)


func _lead(layer: String, goal: float, delta: float) -> void:
	_levels[layer] = _towards(_levels[layer], goal, delta, LOAD_SECONDS)


static func _towards(now: float, goal: float, delta: float, seconds: float) -> float:
	return lerpf(now, goal, 1.0 - exp(-delta / seconds))
