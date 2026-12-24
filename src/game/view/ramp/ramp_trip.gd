class_name RampTrip
extends RefCounted
## One vehicle from the garage to a plane and home again, or on a round. It is made of parts, one
## after the other, each with its time, so where it is follows from the clock alone.

enum Kind { TRAIN, BUS, FUEL, FOOD, TRACTOR }
enum Part { WAY, BACK, ROAD, STAY, PUSH }

## Half the length and half the width of each kind. The train is a tractor with three carts.
const HALF: Array[Vector2] = [
	Vector2(2.75, 0.34),
	Vector2(1.76, 0.51),
	Vector2(1.35, 0.5),
	Vector2(1.25, 0.46),
	Vector2(0.66, 0.46)
]
## Starts and stops on the road are drawn out over this many seconds.
const SOFT: float = 1.0
const SOFT_STEPS: int = 5
## Seconds that somebody needs to turn off the road or back on to it.
const TURNING: float = 2.5


class Leg:
	var part: Part
	var from: float
	var until: float
	var way: RampWay
	## On the road: where it begins, how far it goes, and how much of that is done each beat.
	var start: float
	var far: float
	var steps: PackedInt32Array
	## The same drawn out softly, as fields, SOFT_STEPS for each second. See `draw_out`.
	var soft: PackedFloat32Array


var kind: Kind
## The flight it is for, or null.
var course: PlaneCourse
var _legs: Array[Leg] = []
var _road: RampRoad
## The last answer: every part of a train asks for the same moment, and time mostly runs on.
var _asked: float = NAN
var _on: int = 0
var _far: float = 0.0


static func create(what: Kind, road: RampRoad, for_course: PlaneCourse = null) -> RampTrip:
	var trip: RampTrip = RampTrip.new()
	trip.kind = what
	trip.course = for_course
	trip._road = road
	return trip


func half() -> float:
	return HALF[kind].x


func starts() -> float:
	return _legs[0].from


func ends() -> float:
	return _legs[-1].until


func is_out(now: float) -> bool:
	return now >= starts() and now < ends()


## Off the road, forwards or backwards.
func add_way(way: RampWay, from: float, until: float, is_back: bool = false) -> void:
	var leg: Leg = _add(Part.BACK if is_back else Part.WAY, from, until)
	leg.way = way


func add_road(start: float, far: float, steps: PackedInt32Array, from: float) -> void:
	var leg: Leg = _add(Part.ROAD, from, from + (steps.size() - 1) * RoadBook.BEAT)
	leg.start = start
	leg.far = far
	leg.steps = steps


## Stands at the end of the way before.
func add_stay(until: float) -> void:
	var before: Leg = _legs[-1]
	_add(Part.STAY, before.until, until).way = before.way


func add_push() -> void:
	_add(Part.PUSH, course.push, course.push + PlaneCourse.PUSH_TIME)


## Stands on the road, at the end of the way before.
func add_wait(until: float) -> void:
	var before: Leg = _legs[-1]
	if until > before.until:
		add_road(before.start + before.far, 0.0, [0, 0], before.until)
		_legs[-1].until = until


## Works out all soft starts and stops. It takes a while, so the thread that makes the plan does it.
func draw_out() -> void:
	for leg: Leg in _legs:
		if leg.part == Part.ROAD and leg.far != 0.0 and leg.soft.is_empty():
			for index: int in ceili((leg.until - leg.from) * SOFT_STEPS) + 2:
				leg.soft.append(_drawn_out(leg, index / float(SOFT_STEPS)))


func has_legs() -> bool:
	return not _legs.is_empty()


func part(now: float) -> Part:
	return _leg(now).part


## x, z and heading: 0 is east, a quarter is north. `ahead` is for the parts of a train.
func pose(now: float, ahead: float = 0.0, axles: float = -1.0) -> Vector3:
	var leg: Leg = _leg(now)
	var share: float = clampf((now - leg.from) / maxf(leg.until - leg.from, 0.001), 0.0, 1.0)
	match leg.part:
		Part.WAY:
			return leg.way.pose(leg.way.length * smoothstep(0.0, 1.0, share))
		Part.BACK:
			return leg.way.pose(leg.way.length * smoothstep(1.0, 0.0, share))
		Part.STAY:
			return leg.way.pose(leg.way.length)
		Part.PUSH:
			return tractor_at(course, now)
	var wheels: float = half() * 0.6 if axles < 0.0 else axles
	return _road.pose(leg.start + _far + ahead, wheels)


## Books what it still needs of the road in a new book.
func take_from(book: RoadBook, owner: int) -> void:
	var at: float = NAN
	for leg: Leg in _legs:
		if leg.part == Part.ROAD:
			for beat: int in leg.steps.size() - 1:
				var strides: float = maxf(leg.steps[-1], 1.0)
				var from: float = leg.start + leg.far * leg.steps[beat] / strides
				var to: float = leg.start + leg.far * leg.steps[beat + 1] / strides
				var time: float = leg.from + beat * RoadBook.BEAT
				var until: float = maxf(time + RoadBook.BEAT, leg.until if leg.far == 0.0 else 0.0)
				_hold(book, owner, from, to, time, until)
			at = leg.start + leg.far
		elif not is_nan(at):
			# Its tail is on the road while it turns off, and its nose before it is back.
			_hold(book, owner, at, at, leg.from, minf(leg.until, leg.from + TURNING))
			if leg.part != Part.PUSH and leg.part != Part.STAY:
				_hold(book, owner, at, at, leg.until - TURNING, leg.until)


func _hold(book: RoadBook, owner: int, from: float, to: float, since: float, until: float) -> void:
	book.book(owner, from - half() - RoadBook.ROOM, to + half() + RoadBook.ROOM, since, until)


## In front of the nose, on the bar.
static func tractor_at(of_course: PlaneCourse, now: float) -> Vector3:
	var plane: Transform3D = of_course.pose(now)
	var at: Vector3 = plane.origin + plane.basis.x * RampPlaces.TRACTOR
	return Vector3(at.x, at.z, atan2(plane.basis.x.z, -plane.basis.x.x))


func _add(part_of: Part, from: float, until: float) -> Leg:
	_asked = NAN
	var leg: Leg = Leg.new()
	leg.part = part_of
	leg.from = from
	leg.until = until
	_legs.append(leg)
	return leg


func _leg(now: float) -> Leg:
	if now == _asked:
		return _legs[_on]
	if now < _asked or is_nan(_asked):
		_on = 0
	_asked = now
	while _on < _legs.size() - 1 and now >= _legs[_on].until:
		_on += 1
	var leg: Leg = _legs[_on]
	if leg.part == Part.ROAD:
		_far = _gone(leg, now) if leg.far != 0.0 else 0.0
	return leg


## The way on the road, with soft starts and stops: the middle of what is done around `now`.
func _gone(leg: Leg, now: float) -> float:
	var at: float = clampf((now - leg.from) * SOFT_STEPS, 0.0, leg.soft.size() - 1.001)
	var first: int = int(at)
	return lerpf(leg.soft[first], leg.soft[first + 1], at - first)


func _drawn_out(leg: Leg, seconds: float) -> float:
	var sum: float = 0.0
	for index: int in SOFT_STEPS:
		var at: float = seconds + SOFT * ((index + 0.5) / SOFT_STEPS - 0.5)
		var beat: float = clampf(at / RoadBook.BEAT, 0.0, leg.steps.size() - 1.0)
		var first: int = int(beat)
		var next: int = mini(first + 1, leg.steps.size() - 1)
		sum += lerpf(leg.steps[first], leg.steps[next], beat - first)
	return leg.far * sum / SOFT_STEPS / maxf(leg.steps[-1], 1.0)
