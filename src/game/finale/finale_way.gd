class_name FinaleWay
extends RefCounted
## The way of the last bag, before it has gone it: a copy of the airport runs ahead, a few steps in
## every frame. So everybody can stand where it will pass, and time can pass so slowly that they all
## have their say. Whoever still builds changes the way: then this is only a good guess.

const STEPS_A_FRAME: int = 24
const STEPS_A_SECOND: float = 20.0
const NOWHERE: float = -1.0

## Its fields one after the other, each of them once in a row, and when the bag comes to each of
## them: 0 is its first, 1 its end.
var fields: PackedVector2Array = []
var times: PackedFloat32Array = []
## Seconds of the airport from the first look until the bag comes, and from there to its end.
var comes_in: float = 0.0
var takes: float = 0.0
var is_known: bool = false

var _sim: SimWorld


func _init(sim: SimWorld) -> void:
	_sim = sim


func look_ahead() -> void:
	if is_known:
		return
	var places: PackedVector2Array = _sim.farewell_ahead(STEPS_A_FRAME)
	for place: Vector2 in places:
		if place.x < 0.0:
			comes_in += float(fields.is_empty()) / STEPS_A_SECOND
			continue
		takes += 1.0 / STEPS_A_SECOND
		_add(place + Vector2(0.5, 0.5))
	if places.size() < STEPS_A_FRAME:
		is_known = true
		_sim.farewell_known()


## Nothing more is looked for. Where nothing is known the way goes straight.
func settle(from: Vector2, to: Vector2) -> void:
	_sim.farewell_known()
	if fields.size() > 1:
		for index: int in times.size():
			times[index] /= maxf(takes, 0.1)
		return
	fields.clear()
	times.clear()
	var count: int = maxi(ceili(from.distance_to(to)), 1)
	for step: int in count + 1:
		fields.append(from.lerp(to, float(step) / count))
		times.append(float(step) / count)


func _add(place: Vector2) -> void:
	if fields.is_empty() or fields[-1] != place:
		fields.append(place)
		times.append(takes)
