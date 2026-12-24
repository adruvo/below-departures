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
const FAREWELL_IN_A_HURRY: float = 1.0
## So close to the next flight at the same gate nobody waves for long.
const HURRY: float = 18.0
## Nobody is pushed back sooner after it came.
const SHORTEST_STAY: float = 6.0
const STEP: float = 0.5
const MUCH_EARLIER: int = 50
const MOST_STEPS: int = 120
## A turning plane is out of the way of the others after this.
const TURN_CLEAR: float = 2.7
const EAST: float = 1000.0


## A stretch of the taxiway that a plane holds from one time to another.
class Hold:
	var reach: Vector2
	var time: Vector2

	static func of(from_x: float, to_x: float, from: float, to: float) -> Hold:
		var hold: Hold = Hold.new()
		hold.reach = Vector2(from_x, to_x)
		hold.time = Vector2(from, to)
		return hold


## A plane that rolls west over a stretch. `phase` is where it would be at time 0.
class Roll:
	var phase: float
	var reach: Vector2


class Move:
	var hold: Hold
	var roll: Roll


var courses: Array[PlaneCourse] = []
var _moves: Array[Move] = []


## Fills in the times of these flights. Column, stand, `open` and `close` are known. What has begun
## before `now` stays as it is.
static func of(flights: Array[PlaneCourse], now: float = -INF) -> TaxiPlan:
	var plan: TaxiPlan = TaxiPlan.new()
	plan.courses = flights
	var waiting: Array[Dictionary] = []
	var by_stand: Dictionary[int, Array] = {}
	var free_from: Dictionary[int, float] = {}
	for course: PlaneCourse in flights:
		if not by_stand.has(course.stand):
			var none: Array[PlaneCourse] = []
			by_stand[course.stand] = none
		by_stand[course.stand].append(course)
	for stand: int in by_stand:
		var row: Array[PlaneCourse] = by_stand[stand]
		row.sort_custom(func(a: PlaneCourse, b: PlaneCourse) -> bool: return a.open < b.open)
		var before: float = -INF
		for index: int in row.size():
			var course: PlaneCourse = row[index]
			var is_hurried: bool = (
				index + 1 < row.size() and row[index + 1].open - course.close < HURRY
			)
			var leave: float = course.close + (FAREWELL_IN_A_HURRY if is_hurried else FAREWELL)
			# In the order of a stand: nobody comes before the last one has left.
			if course.has_left(now):
				plan._keep(course, true)
				before = course.push
				free_from[stand] = course.go + PlaneCourse.START_TIME
				continue
			var arrive: float = maxf(
				course.open - JUST_IN_TIME - PlaneCourse.BRAKING - EARLY, before + 0.001
			)
			if course.has_come(now):
				arrive = course.turn_in
				plan._keep(course, false)
			leave = maxf(leave, arrive + 0.001)
			course.push = leave
			if not course.has_come(now):
				waiting.append({"at": arrive, "course": course, "leaves": false})
			waiting.append({"at": leave, "course": course, "leaves": true})
			before = leave
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] < b["at"])
	for entry: Dictionary in waiting:
		var course: PlaneCourse = entry["course"]
		if entry["leaves"]:
			plan._send(course)
			free_from[course.stand] = course.go + PlaneCourse.START_TIME
		else:
			var free: float = free_from.get(course.stand, -INF)
			plan._bring(course, free)
	return plan


## What is under way already has its times.
func _keep(course: PlaneCourse, leaves: bool) -> void:
	_moves.append(_way_in(course, course.turn_in))
	if leaves:
		_moves.append(_way_out(course, course.push))


## Best a little before the gate opens, else much earlier, and late only when nothing else is free.
func _bring(course: PlaneCourse, free_from: float) -> void:
	var latest: float = course.open - JUST_IN_TIME - PlaneCourse.BRAKING
	var wished: float = maxf(latest - EARLY, free_from)
	var move: Move = null
	for step: int in ceili(maxf(latest - wished, 0.0) / STEP) + 1:
		move = _try_in(course, wished + step * STEP)
		if move != null:
			return
	for step: int in MUCH_EARLIER:
		var sooner: float = wished - (step + 1) * STEP
		if sooner < free_from:
			break
		move = _try_in(course, sooner)
		if move != null:
			return
	var late: float = maxf(latest, wished)
	while move == null:
		late += STEP
		move = _try_in(course, late)


func _try_in(course: PlaneCourse, turn_in: float) -> Move:
	var move: Move = _way_in(course, turn_in)
	if not _is_free(move):
		return null
	course.turn_in = turn_in
	_moves.append(move)
	return move


func _send(course: PlaneCourse) -> void:
	var at: float = maxf(course.push, course.parked_from() + SHORTEST_STAY)
	for step: int in MOST_STEPS:
		var move: Move = _way_out(course, at + step * STEP)
		if _is_free(move) or step == MOST_STEPS - 1:
			course.set_push(at + step * STEP)
			_moves.append(move)
			return


func _way_in(course: PlaneCourse, turn_in: float) -> Move:
	var move: Move = Move.new()
	var corner: float = course.column + RampPlaces.TURN
	move.roll = Roll.new()
	move.roll.phase = corner + PlaneCourse.SPEED * turn_in
	move.roll.reach = Vector2(corner, EAST)
	move.hold = Hold.of(
		course.column - 3.0, corner + PlaneCourse.HALF, turn_in, turn_in + TURN_CLEAR
	)
	return move


func _way_out(course: PlaneCourse, push: float) -> Move:
	var move: Move = Move.new()
	var corner: float = course.column + RampPlaces.TURN
	var rolls_from: float = (
		push + PlaneCourse.PUSH_TIME + PlaneCourse.RELEASE + PlaneCourse.START_TIME
	)
	move.roll = Roll.new()
	move.roll.phase = corner - PlaneCourse.START_WAY + PlaneCourse.SPEED * rolls_from
	move.roll.reach = Vector2(-EAST, corner - PlaneCourse.START_WAY)
	move.hold = Hold.of(
		corner - PlaneCourse.START_WAY - PlaneCourse.HALF,
		corner + PlaneCourse.HALF,
		push + 1.0,
		rolls_from
	)
	return move


func _is_free(move: Move) -> bool:
	for index: int in range(_moves.size() - 1, -1, -1):
		var other: Move = _moves[index]
		if _hold_together(move.hold, other.hold) or _roll_together(move.roll, other.roll):
			return false
		if _runs_into(move.roll, other.hold) or _runs_into(other.roll, move.hold):
			return false
	return true


static func _hold_together(a: Hold, b: Hold) -> bool:
	return (
		minf(a.reach.y, b.reach.y) > maxf(a.reach.x, b.reach.x)
		and minf(a.time.y, b.time.y) > maxf(a.time.x, b.time.x)
	)


static func _roll_together(a: Roll, b: Roll) -> bool:
	var shared: float = minf(a.reach.y, b.reach.y) - maxf(a.reach.x, b.reach.x)
	return shared > -PlaneCourse.ROOM and absf(a.phase - b.phase) < PlaneCourse.ROOM


static func _runs_into(roll: Roll, hold: Hold) -> bool:
	var west: float = maxf(roll.phase - PlaneCourse.SPEED * hold.time.y, roll.reach.x)
	var east: float = minf(roll.phase - PlaneCourse.SPEED * hold.time.x, roll.reach.y)
	return (
		east >= west
		and east > hold.reach.x - PlaneCourse.HALF
		and west < hold.reach.y + PlaneCourse.HALF
	)
