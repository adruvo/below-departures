class_name RampTimetable
extends RefCounted
## All trips on the apron for a day, booked one after the other: first the planes that cross the
## road, then the rounds of trains and buses, then for every flight a tractor, fuel and food. A
## flight for which the road has no room goes without. Made off the main thread, only read there.

const SPEED: float = RoadBook.STRIDE / RoadBook.BEAT
const BAY_SPEED: float = 1.8
const BACK_SPEED: float = 1.4
## Radius of the turn off the road into a bay behind a plane, and to the front of it.
const BEND: float = 1.3
const FRONT_BEND: float = 1.15
const QUARTER: float = PI * 0.5
## What a plane needs of the road behind its stand, from its column.
const CROSSING: Vector2 = Vector2(-3.6, 4.0)
const SPARE: float = 0.6
## The garage: out on the front road, in from the road in the west.
## Whoever walks over the road in the west does it between these two, from north to south.
const GEESE: Vector2 = Vector2(-9.2, -7.0)
const GARAGE: float = -9.3
const GARAGE_IN: float = -3.3
const MERGE: float = 3.2
## Of the time at the gate, and at least and at most.
const FUEL_SHARE: float = 0.36
const FOOD_SHARE: float = 0.28
const STAY: Vector2 = Vector2(4.0, 26.0)
## The man with the lights is gone by then.
const TRACTOR_AFTER: float = 3.5
const TRACTOR_EARLY: float = 26.0
## From the end of the push until it is out of the way of the plane, and from there to the road.
const TRACTOR_BACK: float = 2.6
const TRACTOR_ON: float = 1.0
## Trains and buses stop this long in front of a gate.
const STOP: float = 3.0
## Between two of their rounds, and how long one may wait for a free road.
const ROUND_GAP: float = 8.0
const PATIENT: float = 90.0
## A truck may set off so much sooner than on a free road.
const HEAD_START: float = 15.0
## Beyond the last flight.
const AFTER_HOURS: float = 170.0

## In the order in which they set off.
var trips: Array[RampTrip] = []
var book: RoadBook
var _road: RampRoad
var _columns: PackedFloat32Array
var _next_owner: int = 1


## The times of the planes and then of everything that serves them. Takes long, a thread does it.
static func with_planes(
	courses: Array[PlaneCourse],
	columns: PackedFloat32Array,
	road: RampRoad,
	crossings: Array[Vector2],
	fixed: float,
	from: float,
	trips: Array[RampTrip]
) -> RampTimetable:
	var planned: Array[PlaneCourse] = TaxiPlan.of(courses, fixed).courses
	return of(planned, columns, road, from, trips, crossings)


## `kept` are trips that are under way and stay, `from` is when new ones may begin.
static func of(
	courses: Array[PlaneCourse],
	columns: PackedFloat32Array,
	road: RampRoad,
	from: float = 0.0,
	kept: Array[RampTrip] = [],
	crossings: Array[Vector2] = []
) -> RampTimetable:
	var table: RampTimetable = RampTimetable.new()
	table._road = road
	table._columns = columns
	var last: float = from
	for course: PlaneCourse in courses:
		last = maxf(last, course.go)
	table.book = RoadBook.of(road, last + AFTER_HOURS)
	for course: PlaneCourse in courses:
		table._cross(course)
	var west: Vector2 = Vector2(road.down_west(GEESE.x), road.down_west(GEESE.y))
	for crossing: Vector2 in crossings:
		table.book.book(table._owner(), west.x, west.y, crossing.x, crossing.y)
	for trip: RampTrip in kept:
		trip.take_from(table.book, table._owner())
	table.trips.append_array(kept)
	var order: Array[PlaneCourse] = courses.duplicate()
	order.sort_custom(func(a: PlaneCourse, b: PlaneCourse) -> bool: return a.push < b.push)
	order = order.filter(func(course: PlaneCourse) -> bool: return course.push > from + 20.0)
	for course: PlaneCourse in order:
		table._send_tractor(course, from)
	for course: PlaneCourse in order:
		var here: float = course.push - course.parked_from()
		table._send_truck(course, RampTrip.Kind.FUEL, RampPlaces.FUEL, here * FUEL_SHARE, from)
		table._send_truck(course, RampTrip.Kind.FOOD, RampPlaces.FOOD, here * FOOD_SHARE, from)
	table._run_rounds(from, last)
	for trip: RampTrip in table.trips:
		trip.draw_out()
	table.trips.sort_custom(func(a: RampTrip, b: RampTrip) -> bool: return a.starts() < b.starts())
	return table


## How many of a kind are out at once at most.
func most(kind: RampTrip.Kind) -> int:
	var changes: Array[Vector2] = []
	for trip: RampTrip in trips:
		if trip.kind == kind:
			changes.append(Vector2(trip.starts(), 1.0))
			changes.append(Vector2(trip.ends(), -1.0))
	changes.sort()
	var out: float = 0.0
	var highest: float = 0.0
	for change: Vector2 in changes:
		out += change.y
		highest = maxf(highest, out)
	return int(highest)


func _owner() -> int:
	_next_owner += 1
	return _next_owner


## Planes have their numbers below zero, so the tractor of a flight may be where its plane is.
static func _plane(course: PlaneCourse) -> int:
	return -1 - course.flight


func _cross(course: PlaneCourse) -> void:
	var from: float = _road.behind(course.column + CROSSING.y)
	var to: float = _road.behind(course.column + CROSSING.x)
	book.book(_plane(course), from, to, course.turn_in + 0.2, course.turn_in + PlaneCourse.BRAKING)
	book.book(_plane(course), from, to, course.push - 0.2, course.push + PlaneCourse.ROAD_FREE)


## Trains and buses come out of the garage again and again and stop in front of another gate.
func _run_rounds(from: float, until: float) -> void:
	for index: int in ceili(_columns.size() / 10.0) * 2:
		var kind: RampTrip.Kind = RampTrip.Kind.TRAIN if index % 2 == 0 else RampTrip.Kind.BUS
		var gate: int = index * 3
		var time: float = from + index * ROUND_GAP * 0.5
		while time < until:
			gate = (gate + 2) % _columns.size()
			var trip: RampTrip = _round(kind, gate, time)
			time = ROUND_GAP + (time if trip == null else trip.ends())


func _round(kind: RampTrip.Kind, gate: int, from: float) -> RampTrip:
	var trip: RampTrip = RampTrip.create(kind, _road)
	var owner: int = _owner()
	var stop: float = _stop(kind, gate)
	var out: RoadWish = _come(trip, owner, stop, from, from + PATIENT, STOP, from)
	if out == null:
		return null
	var home: RoadWish = _wish(trip, owner, stop, _home())
	home.earliest = trip.ends() + STOP
	home.latest = home.earliest
	if not _go_home(trip, owner, home, func() -> void: trip.add_wait(home.begins)):
		return null
	book.book_way(out, out.steps, owner)
	book.book(owner, stop - out.half, stop + out.half, out_ends(out), home.begins)
	trips.append(trip)
	return trip


static func out_ends(wish: RoadWish) -> float:
	return wish.begins + (wish.steps.size() - 1) * RoadBook.BEAT


func _stop(kind: RampTrip.Kind, gate: int) -> float:
	# The train at the loader, the bus at the way up from the hall.
	return _road.in_front_of(_columns[gate] + (-1.0 if kind == RampTrip.Kind.TRAIN else 1.5))


func _send_truck(
	course: PlaneCourse, kind: RampTrip.Kind, bay: Vector2, stay: float, from: float
) -> void:
	# After a change of the plan the one that is under way does it.
	if _has_come(course, kind):
		return
	var x: float = course.column + bay.x + BEND
	var pieces: Array[Vector2] = [
		Vector2(QUARTER * BEND, BEND), Vector2(bay.y - RampPlaces.REAR_ROAD - BEND, 0.0)
	]
	var way: RampWay = RampWay.from(Vector3(x, RampPlaces.REAR_ROAD, PI), pieces)
	var enter: float = way.length / BAY_SPEED
	var back: float = way.length / BACK_SPEED
	var trip: RampTrip = RampTrip.create(kind, _road, course)
	var owner: int = _owner()
	var time: float = clampf(stay, STAY.x, STAY.y)
	var latest: float = course.push - SPARE - back - STAY.x - enter
	var soonest: float = course.parked_from() + 0.8
	var out: RoadWish = _come(trip, owner, _road.behind(x), soonest, latest, enter, from)
	if out == null:
		return
	trip.add_way(way, trip.ends(), trip.ends() + enter)
	var home: RoadWish = _wish(trip, owner, _road.behind(x), _home())
	home.before = back
	home.latest = course.push - SPARE
	# When the way home is not free after all the work, it is a short visit.
	for work: float in [time, STAY.x]:
		home.earliest = trip.ends() + work + back
		if _go_home(trip, owner, home, func() -> void: _leave_bay(trip, way, home, back)):
			book.book_way(out, out.steps, owner)
			trips.append(trip)
			return


func _has_come(course: PlaneCourse, kind: RampTrip.Kind) -> bool:
	for trip: RampTrip in trips:
		if trip.kind == kind and trip.course != null and trip.course.flight == course.flight:
			return true
	return false


func _leave_bay(trip: RampTrip, way: RampWay, home: RoadWish, back: float) -> void:
	trip.add_stay(home.begins - back)
	trip.add_way(way, home.begins - back, home.begins, true)


## In front of the nose, pushes, and home over the road behind.
func _send_tractor(course: PlaneCourse, from: float) -> void:
	if _has_come(course, RampTrip.Kind.TRACTOR):
		return
	var x: float = course.column - FRONT_BEND
	var stop: float = RampPlaces.PLANE + RampPlaces.TRACTOR
	var pieces: Array[Vector2] = [
		Vector2(QUARTER * FRONT_BEND, FRONT_BEND),
		Vector2(RampPlaces.FRONT_ROAD - FRONT_BEND - stop, 0.0)
	]
	var way: RampWay = RampWay.from(Vector3(x, RampPlaces.FRONT_ROAD, 0.0), pieces)
	var enter: float = way.length / BAY_SPEED
	var trip: RampTrip = RampTrip.create(RampTrip.Kind.TRACTOR, _road, course)
	var owner: int = _plane(course)
	var soonest: float = maxf(course.parked_from() + TRACTOR_AFTER, course.push - TRACTOR_EARLY)
	var latest: float = course.push - enter - 0.4
	var out: RoadWish = _come(trip, owner, _road.in_front_of(x), soonest, latest, enter, from)
	if out == null:
		return
	trip.add_way(way, trip.ends(), trip.ends() + enter)
	trip.add_stay(course.push)
	trip.add_push()
	var pushed: float = course.push + PlaneCourse.PUSH_TIME
	var away: RampWay = _way_from_push(course)
	var clear: Vector3 = away.pose(away.length)
	var over: float = _road.behind(clear.x)
	var across: float = pushed + TRACTOR_BACK
	if not book.is_free(owner, over - trip.half(), over + trip.half(), pushed, across):
		return
	var onto: RampWay = RampWay.from(clear, [Vector2(QUARTER * BEND, BEND)])
	var home: RoadWish = _wish(trip, owner, _road.behind(clear.x - BEND), _home())
	home.before = TRACTOR_ON
	home.behind = BEND
	home.earliest = across + TRACTOR_ON
	var leave: Callable = func() -> void:
		trip.add_way(away, pushed, across)
		trip.add_stay(home.begins - TRACTOR_ON)
		trip.add_way(onto, home.begins - TRACTOR_ON, home.begins)
	# Where it waits the next plane may come by.
	for wait: float in [1.0, 4.0, 12.0]:
		home.latest = home.earliest + wait
		if not book.find(home).is_empty():
			break
	if not book.is_free(owner, over - trip.half(), over + trip.half(), pushed, home.begins):
		return
	if not _go_home(trip, owner, home, leave):
		return
	book.book(owner, over - trip.half(), over + trip.half(), pushed, home.begins)
	book.book_way(out, out.steps, owner)
	trips.append(trip)


## Backwards out of the way of the plane, over the road behind the stand and to a stop beyond it.
func _way_from_push(course: PlaneCourse) -> RampWay:
	var start: Vector3 = RampTrip.tractor_at(course, course.push + PlaneCourse.PUSH_TIME)
	var turn: float = 1.6
	var pieces: Array[Vector2] = [
		Vector2(-QUARTER * turn, -turn),
		Vector2(start.y + turn - (RampPlaces.REAR_ROAD + BEND), 0.0)
	]
	return RampWay.from(start, pieces)


## Out of the garage and along the road. Null when it cannot be there in time.
func _come(
	trip: RampTrip,
	owner: int,
	goal: float,
	soonest: float,
	latest: float,
	enter: float,
	from: float
) -> RoadWish:
	var way: RampWay = RampWay.from(
		Vector3(GARAGE, RampPlaces.FRONT_ROAD, 0.0), [Vector2(MERGE - GARAGE, 0.0)]
	)
	var out: float = way.length / SPEED
	var wish: RoadWish = _wish(trip, owner, _road.in_front_of(MERGE), goal)
	wish.earliest = maxf(soonest - wish.far / SPEED - HEAD_START, from + out)
	wish.latest = latest - wish.far / SPEED
	wish.before = out * 0.7
	wish.patience = 160
	wish.not_before = soonest
	wish.after = enter + 0.5
	if wish.latest < wish.earliest:
		return null
	wish.steps = book.find(wish)
	if wish.steps.is_empty():
		return null
	trip.add_way(way, wish.begins - out, wish.begins)
	trip.add_road(wish.start, wish.far, wish.steps, wish.begins)
	return wish if trip.ends() <= latest else null


## Plans the way home; `leave` adds what comes before it to the trip.
func _go_home(trip: RampTrip, owner: int, wish: RoadWish, leave: Callable) -> bool:
	var way: RampWay = RampWay.from(
		Vector3(RampRoad.WEST, GARAGE_IN - BEND, -QUARTER),
		[Vector2(QUARTER * BEND, -BEND), Vector2(RampRoad.WEST - BEND - GARAGE, 0.0)]
	)
	var into: float = way.length / SPEED
	wish.after = into * 0.6
	wish.patience = 160
	if wish.latest < wish.earliest:
		return false
	wish.steps = book.find(wish)
	if wish.steps.is_empty():
		return false
	leave.call()
	book.book_way(wish, wish.steps, owner)
	trip.add_road(wish.start, wish.far, wish.steps, wish.begins)
	trip.add_way(way, trip.ends(), trip.ends() + into)
	return true


## Where one leaves the road to the garage.
func _home() -> float:
	return _road.down_west(GARAGE_IN - BEND)


func _wish(trip: RampTrip, owner: int, start: float, goal: float) -> RoadWish:
	var wish: RoadWish = RoadWish.new()
	wish.owner = owner
	wish.start = start
	wish.far = _road.ahead(start, goal)
	wish.half = trip.half()
	return wish
