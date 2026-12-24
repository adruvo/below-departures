class_name TaxiPlan
extends RefCounted
## Times for all planes of a day, so that no two of them ever meet: they share one taxiway, on which
## all roll west at the same speed. A flight says when it has to stand at its gate and from when it
## may leave; if the way is not free just then, a plane comes a little earlier or leaves later.

## A plane stands this long before its gate opens if the last one is gone by then, and leaves so
## long after the last call.
const EARLY: float = 7.0
const JUST_IN_TIME: float = 0.6
const FAREWELL: float = 4.6
const FAREWELL_IN_A_HURRY: float = 0.8
## So close to the next flight at the same gate nobody waves for long.
const HURRY: float = 24.0
## Nobody is pushed back sooner after it came.
const SHORTEST_STAY: float = 6.0
const STEP: float = 0.5
const MUCH_EARLIER: int = 50
## From middle to middle between two planes on the taxiway.
const APART: float = 10.2
## Two ways are compared this often.
const LOOK: float = 0.35
## They come no closer to each other between two looks than this, twice their speed.
const CLOSER: float = 2.0 * PlaneCourse.SPEED * LOOK


## One plane on the taxiway, on its way in or out.
class Move:
	var course: PlaneCourse
	var leaves: bool
	var from: float
	var until: float


var courses: Array[PlaneCourse] = []
var _moves: Array[Move] = []


## The same for planes that somebody else still plans with.
static func of_copies(flights: Array[PlaneCourse]) -> TaxiPlan:
	var copies: Array[PlaneCourse] = []
	for course: PlaneCourse in flights:
		copies.append(course.copy())
	return of(copies)


## Fills in the times of these flights. Column, stand, `open` and `close` are known. What has begun
## before `now` stays as it is.
static func of(flights: Array[PlaneCourse], now: float = -INF) -> TaxiPlan:
	var plan: TaxiPlan = TaxiPlan.new()
	plan.courses = flights
	var free_from: Dictionary[int, float] = {}
	var waiting: Array[Move] = []
	for row: Array[PlaneCourse] in _by_stand(flights):
		var before: float = -INF
		for index: int in row.size():
			var course: PlaneCourse = row[index]
			# Everything in the order of the stand: nobody comes before the last one has left.
			if course.has_come(now):
				plan._keep(course, false)
			else:
				var wished: float = course.open - EARLY - PlaneCourse.BRAKING
				waiting.append(_move(course, false, maxf(wished, before + 0.001)))
			if course.has_left(now):
				plan._keep(course, true)
				free_from[course.stand] = course.go + PlaneCourse.START_TIME
				continue
			var next: float = row[index + 1].open if index + 1 < row.size() else INF
			var is_hurried: bool = next - course.close < HURRY
			course.farewell = FAREWELL_IN_A_HURRY if is_hurried else FAREWELL
			before = course.close + course.farewell
			waiting.append(_move(course, true, before))
	waiting.sort_custom(func(a: Move, b: Move) -> bool: return a.from < b.from)
	for move: Move in waiting:
		var stand: int = move.course.stand
		if move.leaves:
			plan._send(move.course)
			free_from[stand] = move.course.go + PlaneCourse.START_TIME
		else:
			var free: float = free_from.get(stand, -INF)
			plan._bring(move.course, free)
	return plan


static func _by_stand(flights: Array[PlaneCourse]) -> Array[Array]:
	var rows: Dictionary[int, Array] = {}
	for course: PlaneCourse in flights:
		if not rows.has(course.stand):
			var none: Array[PlaneCourse] = []
			rows[course.stand] = none
		rows[course.stand].append(course)
	for stand: int in rows:
		rows[stand].sort_custom(
			func(a: PlaneCourse, b: PlaneCourse) -> bool: return a.open < b.open
		)
	return rows.values()


static func _move(course: PlaneCourse, leaves: bool, from: float) -> Move:
	var move: Move = Move.new()
	move.course = course
	move.leaves = leaves
	move.from = from
	return move


## What is under way already has its times.
func _keep(course: PlaneCourse, leaves: bool) -> void:
	_moves.append(_timed(course, leaves))


## Best a little before the gate opens, else much earlier, and late only when nothing else is free.
func _bring(course: PlaneCourse, free_from: float) -> void:
	var latest: float = course.open - JUST_IN_TIME - PlaneCourse.BRAKING
	var wished: float = maxf(latest - EARLY, free_from)
	for step: int in ceili(maxf(latest - wished, 0.0) / STEP) + 1:
		if _try_in(course, wished + step * STEP):
			return
	for step: int in MUCH_EARLIER:
		var sooner: float = wished - (step + 1) * STEP
		if sooner < free_from:
			break
		if _try_in(course, sooner):
			return
	var late: float = maxf(latest, wished) + STEP
	while not _try_in(course, late):
		late += STEP


func _try_in(course: PlaneCourse, turn_in: float) -> bool:
	course.turn_in = turn_in
	return _try(_timed(course, false))


func _send(course: PlaneCourse) -> void:
	var at: float = maxf(course.close + course.farewell, course.parked_from() + SHORTEST_STAY)
	course.set_push(at)
	while not _try(_timed(course, true)):
		at += STEP
		course.set_push(at)


## Takes the way when nobody is on it.
func _try(move: Move) -> bool:
	for index: int in range(_moves.size() - 1, -1, -1):
		if _meet(move, _moves[index]):
			return false
	_moves.append(move)
	return true


static func _timed(course: PlaneCourse, leaves: bool) -> Move:
	if leaves:
		return _with_end(_move(course, true, course.push), course.gone_at())
	var move: Move = _move(course, false, course.seen_from())
	return _with_end(move, course.turn_in + PlaneCourse.TURN_CLEAR)


static func _with_end(move: Move, until: float) -> Move:
	move.until = until
	return move


static func _meet(a: Move, b: Move) -> bool:
	var from: float = maxf(a.from, b.from)
	var until: float = minf(a.until, b.until)
	if a.course == b.course:
		return false
	while from < until:
		var apart: float = a.course.along(from) - b.course.along(from)
		# A tractor before the nose needs room too.
		var tractor: float = (b if apart < 0.0 else a).course.tractor_room(from)
		if absf(apart) < APART + tractor:
			return true
		if a.course.is_steady(from, until) and b.course.is_steady(from, until):
			# From here on both roll at the same speed.
			return false
		# Whoever is far away is not asked again before the two can have met.
		var spare: float = absf(apart) - APART - PlaneCourse.TRACTOR_ROOM
		from += LOOK * maxf(1.0, floorf(spare / CLOSER))
	return false
