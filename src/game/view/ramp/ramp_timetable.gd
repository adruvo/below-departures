class_name RampTimetable
extends RefCounted
## All trips on the apron for a day, booked one after the other: first the planes that cross the
## road, then the rounds of trains and buses, then for every flight a tractor, fuel and food. A
## flight for which the road has no room goes without. Made off the main thread, only read there.

const SPEED: float = RoadBook.STRIDE / RoadBook.BEAT
const BAY_SPEED: float = 1.5
const BACK_SPEED: float = 1.15
## Radius of the turn off the road into a bay behind a plane, and to the front of it.
const BEND: float = 1.3
const FRONT_BEND: float = 1.15
const QUARTER: float = PI * 0.5
## What a plane needs of the road behind its stand, from its column.
const CROSSING: Vector2 = Vector2(-4.4, 4.6)
const SPARE: float = 0.6
## The garage: out on the front road, in from the road in the west.
const GARAGE: float = -8.6
const GARAGE_IN: float = -3.3
const MERGE: float = 3.2
## Of the time at the gate, and at least and at most.
const FUEL_SHARE: float = 0.36
const FOOD_SHARE: float = 0.28
const STAY: Vector2 = Vector2(5.0, 26.0)
## The man with the lights is gone by then.
const TRACTOR_AFTER: float = 3.5
const TRACTOR_EARLY: float = 26.0
## Trains and buses stop this long in front of a gate.
const STOP: float = 3.0
## Beyond the last flight.
const AFTER_HOURS: float = 170.0

## In the order in which they set off.
var trips: Array[RampTrip] = []
var book: RoadBook
var misses: Dictionary = {}
var _road: RampRoad
var _columns: PackedFloat32Array
var _next_owner: int = 1


## `kept` are trips that are under way and stay, `from` is when new ones may begin.
static func of(
	courses: Array[PlaneCourse],
	columns: PackedFloat32Array,
	road: RampRoad,
	from: float = 0.0,
	kept: Array[RampTrip] = []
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
	table.trips.append_array(kept)
	table._run_rounds(from, last)
	var order: Array[PlaneCourse] = courses.duplicate()
	order.sort_custom(func(a: PlaneCourse, b: PlaneCourse) -> bool: return a.push < b.push)
	for course: PlaneCourse in order:
		if course.push < from + 20.0:
			continue
		table._send_tractor(course, from)
		var here: float = course.push - course.parked_from()
		table._send_truck(course, RampTrip.Kind.FUEL, RampPlaces.FUEL, here * FUEL_SHARE, from)
		table._send_truck(course, RampTrip.Kind.FOOD, RampPlaces.FOOD, here * FOOD_SHARE, from)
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
	book.book(
		_plane(course), from, to, course.turn_in - SPARE, course.turn_in + PlaneCourse.BRAKING
	)
	book.book(_plane(course), from, to, course.push - SPARE, course.push + PlaneCourse.ROAD_FREE)


## Trains and buses go round and round and stop in front of another gate each time.
func _run_rounds(from: float, until: float) -> void:
	var share: int = ceili(_columns.size() / 10.0)
	for index: int in share * 2:
		var kind: RampTrip.Kind = RampTrip.Kind.TRAIN if index % 2 == 0 else RampTrip.Kind.BUS
		var trip: RampTrip = RampTrip.create(kind, _road)
		var owner: int = _owner()
		var gate: int = (index * 3 + 1) % _columns.size()
		var at: float = _stop(kind, gate)
		var time: float = from
		while time < until:
			gate = (gate + 2) % _columns.size()
			var wish: RoadWish = _wish(trip, owner, at, _stop(kind, gate))
			if wish.far < _road.length * 0.6:
				wish.far += _road.length
			wish.earliest = time + STOP
			wish.latest = wish.earliest
			wish.patience = 200
			wish.before = wish.earliest - time
			wish.after = STOP
			var steps: PackedInt32Array = book.find(wish)
			if steps.is_empty():
				break
			book.book_way(wish, steps, owner)
			if trip.has_legs():
				trip.add_wait(wish.begins)
				book.book(owner, at - wish.half, at + wish.half, time, wish.begins)
			trip.add_road(at, wish.far, steps, wish.begins)
			time = trip.ends()
			at = _stop(kind, gate)
		if trip.has_legs():
			trips.append(trip)


func _stop(kind: RampTrip.Kind, gate: int) -> float:
	# The train at the loader, the bus at the way up from the hall.
	return _road.in_front_of(_columns[gate] + (-1.0 if kind == RampTrip.Kind.TRAIN else 1.5))


func _send_truck(
	course: PlaneCourse, kind: RampTrip.Kind, bay: Vector2, stay: float, from: float
) -> void:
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
		misses["come"] = misses.get("come", 0) + 1
		return
	trip.add_way(way, trip.ends(), trip.ends() + enter)
	var home: RoadWish = _wish(trip, owner, _road.behind(x), _home())
	home.before = back
	home.earliest = minf(trip.ends() + time, latest + enter) + back
	home.latest = course.push - SPARE
	if not _go_home(trip, owner, home, func() -> void: _leave_bay(trip, way, home, back)):
		misses["home"] = misses.get("home", 0) + 1
		return
	book.book_way(out, out.steps, owner)
	trips.append(trip)


func _leave_bay(trip: RampTrip, way: RampWay, home: RoadWish, back: float) -> void:
	trip.add_stay(home.begins - back)
	trip.add_way(way, home.begins - back, home.begins, true)


## In front of the nose, pushes, and home over the road behind.
func _send_tractor(course: PlaneCourse, from: float) -> void:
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
	var away: RampWay = _way_from_push(course)
	var joined: Vector3 = away.pose(away.length)
	var home: RoadWish = _wish(trip, owner, _road.behind(joined.x), _home())
	home.before = 2.0
	home.earliest = course.push + PlaneCourse.ROAD_FREE
	home.latest = home.earliest + 8.0
	var pushed: float = course.push + PlaneCourse.PUSH_TIME
	if not _go_home(trip, owner, home, func() -> void: trip.add_way(away, pushed, home.begins)):
		return
	book.book_way(out, out.steps, owner)
	trips.append(trip)


## Backwards out of the way of the plane, then forwards on to the road behind the stand.
func _way_from_push(course: PlaneCourse) -> RampWay:
	var start: Vector3 = RampTrip.tractor_at(course, course.push + PlaneCourse.PUSH_TIME)
	var turn: float = 1.6
	var pieces: Array[Vector2] = [
		Vector2(-QUARTER * turn, -turn),
		Vector2(start.y + turn - (RampPlaces.REAR_ROAD + BEND), 0.0),
		Vector2(QUARTER * BEND, BEND)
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
	wish.earliest = maxf(soonest - wish.far / SPEED - 4.0, from + out)
	wish.latest = latest - wish.far / SPEED
	wish.before = out * 0.7
	wish.not_before = soonest
	wish.after = enter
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
