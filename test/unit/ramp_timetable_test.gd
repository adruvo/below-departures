extends GdUnitTestSuite

## A whole day on every apron, with all flights that the airport ever has: nothing drives through
## anything else, and the work at the planes gets done.

const LOOK_EVERY: float = 0.3
## Gates with less than this between two flights cannot have both planes in time.
const TURNROUND: float = 24.0
const TURN: float = 20.0
## Lower things are painted on the ground.
const PAINT: float = 0.2
const MANY: int = 40
## After the name of an airport: the evening on which planes come that follow the signs of others.
const ALONE: String = ", the evening of the guests"


func test_nothing_ever_touches_on_a_whole_day() -> void:
	for id: String in _days():
		var courses: Array[PlaneCourse] = _day_of(id)
		var table: RampTimetable = _table_of(courses)
		var last: float = 0.0
		for course: PlaneCourse in courses:
			last = maxf(last, course.go + 20.0)
		var met: Dictionary[String, String] = {}
		var now: float = 0.0
		while now < last:
			now += LOOK_EVERY
			_look(courses, table, now, met)
		for pair: String in met:
			print("%s: %s %s" % [id, pair, met[pair]])
		(
			assert_int(met.size())
			. override_failure_message("%s: %d pairs touch" % [id, met.size()])
			. is_equal(0)
		)


func test_nothing_stands_in_the_way() -> void:
	for id: String in Catalog.airports():
		var airport: Airport = Airport.open(id, 1)
		var look: AirportLook = AirportLook.of(id)
		var last: float = 0.0
		for stand: int in airport.stand_count():
			last = maxf(last, RampPlaces.column(airport.chute_cell(stand)))
		var east: float = last + RampRoad.EAST_OF_LAST + 0.6
		var ways: Array[Rect2] = [
			Rect2(-6.0, -1.7, east + 6.0, 1.2),
			Rect2(-6.0, -3.9, 5.0, 1.3),
			Rect2(-1.6, -13.9, 1.2, 12.8),
			Rect2(east - 1.2, -13.9, 1.2, 12.8),
			Rect2(-1.6, -13.9, east + 1.6, 1.2),
			Rect2(-12.7, -4.4, 6.7, 4.4),
			Rect2(5.0, -20.25, airport.size.x + 15.0, 5.9),
		]
		for thing: Dictionary in look.things_outside():
			if ModelLibrary.building(str(thing["model"])).get_aabb().end.y < PAINT:
				continue
			var area: Rect2 = SceneryView.area_of(thing, airport.size.x)
			for way: Rect2 in ways:
				if area.intersects(way):
					print("%s: %s at %s stands in %s" % [id, thing["model"], area, way])
				(
					assert_bool(area.intersects(way))
					. override_failure_message("%s: %s in the way" % [id, thing["model"]])
					. is_false()
				)


func test_planes_are_there_when_their_gate_opens() -> void:
	for id: String in _days():
		var before: Dictionary[int, float] = {}
		var late: int = 0
		var courses: Array[PlaneCourse] = _day_of(id)
		# Guests of one evening stand at the end of the list.
		courses.sort_custom(func(a: PlaneCourse, b: PlaneCourse) -> bool: return a.open < b.open)
		for course: PlaneCourse in courses:
			assert_float(course.push).is_greater_equal(course.close)
			assert_float(course.push - course.close).is_less(30.0)
			var is_tight: bool = course.open - before.get(course.stand, -INF) < TURNROUND
			before[course.stand] = course.close
			if course.parked_from() > course.open:
				late += 1
				# Planes that come at the same time take turns on the way in.
				assert_bool(is_tight or course.parked_from() - course.open < TURN).is_true()
				assert_float(course.parked_from() - course.open).is_less(25.0)
		print("%s: %d planes come after their gate opens" % [id, late])


func test_planes_are_served() -> void:
	for id: String in _days():
		var courses: Array[PlaneCourse] = _day_of(id)
		var table: RampTimetable = _table_of(courses)
		var counts: PackedInt32Array = PackedInt32Array()
		for kind: RampTrip.Kind in RampTrip.Kind.values():
			counts.append(0)
			assert_int(table.most(kind)).is_less_equal(TrafficView.POOL)
		for trip: RampTrip in table.trips:
			counts[trip.kind] += 1
		var services: int = counts[RampTrip.Kind.FUEL] + counts[RampTrip.Kind.FOOD]
		# The road has room for so many trips a minute, and no day is as full as the last one.
		var share: float = 0.5 if courses.size() > MANY else 0.65
		assert_int(counts[RampTrip.Kind.TRACTOR]).is_greater_equal(floori(courses.size() * share))
		assert_int(services).is_greater_equal(floori(courses.size() * 0.5))
		assert_int(counts[RampTrip.Kind.TRAIN]).is_greater(0)
		assert_int(counts[RampTrip.Kind.BUS]).is_greater(0)


func test_a_new_plan_leaves_alone_what_is_under_way() -> void:
	var courses: Array[PlaneCourse] = _day_of("old_harbour")
	var table: RampTimetable = _table_of(courses)
	var now: float = courses[6].open
	var kept: Array[RampTrip] = []
	for trip: RampTrip in table.trips:
		if trip.is_out(now):
			kept.append(trip)
	assert_int(kept.size()).is_greater(1)
	var was: Array[float] = []
	for course: PlaneCourse in courses:
		was.append(course.turn_in)
		if course.open > now + 40.0:
			course.open += 20.0
			course.close += 20.0
	courses = TaxiPlan.of(courses, now).courses
	for index: int in courses.size():
		if courses[index].open < now:
			assert_float(courses[index].turn_in).is_equal(was[index])
	var again: RampTimetable = RampTimetable.of(
		courses, _columns_of(courses), RampRoad.around(_columns_of(courses)[-1]), now + 6.0, kept
	)
	assert_int(again.trips.size()).is_greater(kept.size())
	for trip: RampTrip in kept:
		assert_bool(again.trips.has(trip)).is_true()
	var met: Dictionary[String, String] = {}
	for step: int in 400:
		_look(courses, again, now + step * LOOK_EVERY, met)
	assert_dict(met).is_empty()


## Every airport on a day with all of its flights, and whoever only comes when nobody else flies.
func _days() -> PackedStringArray:
	var days: PackedStringArray = Catalog.airports().duplicate()
	for id: String in Catalog.airports():
		if Airport.open(id, 1).flight_defs.any(_follows):
			days.append(id + ALONE)
	return days


static func _follows(flight: Dictionary) -> bool:
	return flight.has("like")


func _day_of(day: String) -> Array[PlaneCourse]:
	var id: String = day.trim_suffix(ALONE)
	var airport: Airport = Airport.open(id, 1)
	var courses: Array[PlaneCourse] = []
	var states: Array[Dictionary] = []
	var flights: Array[Dictionary] = airport.flight_defs.filter(
		func(flight: Dictionary) -> bool: return _follows(flight) == day.ends_with(ALONE)
	)
	for flight: Dictionary in flights:
		var state: Dictionary = flight.duplicate()
		state["hall"] = flight["source"]
		state["phase"] = "expected"
		for time: String in ["open", "close"]:
			state[time] = Fields.number(flight, time) * Airport.TICKS_PER_SECOND
		states.append(state)
	var gates: PackedInt32Array = Parking.of(airport, states)
	for index: int in flights.size():
		var flight: Dictionary = flights[index]
		var stand: int = gates[index]
		if stand == Parking.NOWHERE:
			continue
		var course: PlaneCourse = PlaneCourse.create(
			RampPlaces.column(airport.chute_cell(stand)), airport.size.x
		)
		course.flight = index
		course.stand = stand
		course.open = Fields.number(flight, "open")
		course.close = Fields.number(flight, "close")
		course.model = PlaneView.model_for(Fields.whole(flight, "bags"))
		courses.append(course)
	courses = TaxiPlan.of(courses).courses
	courses.sort_custom(func(a: PlaneCourse, b: PlaneCourse) -> bool: return a.open < b.open)
	return courses


func _table_of(courses: Array[PlaneCourse]) -> RampTimetable:
	var columns: PackedFloat32Array = _columns_of(courses)
	return RampTimetable.of(courses, columns, RampRoad.around(columns[-1]))


func _columns_of(courses: Array[PlaneCourse]) -> PackedFloat32Array:
	var columns: PackedFloat32Array = PackedFloat32Array()
	for course: PlaneCourse in courses:
		if not columns.has(course.column):
			columns.append(course.column)
	columns.sort()
	return columns


func _look(
	courses: Array[PlaneCourse], table: RampTimetable, now: float, met: Dictionary[String, String]
) -> void:
	var things: Array[Array] = []
	for course: PlaneCourse in courses:
		if course.is_in_sight(now):
			things.append(RampBoxes.of_plane(course, now))
	for trip: RampTrip in table.trips:
		if trip.is_out(now):
			things.append(RampBoxes.of_trip(trip, now))
	for first: int in things.size():
		for second: int in range(first + 1, things.size()):
			var a: Array[RampBoxes.Box] = things[first]
			var b: Array[RampBoxes.Box] = things[second]
			if a[0].middle.distance_to(b[0].middle) > 12.0:
				continue
			for one: RampBoxes.Box in a:
				for other: RampBoxes.Box in b:
					if RampBoxes.touch(one, other):
						var pair: String = "%s - %s" % [one.name, other.name]
						if not met.has(pair):
							met[pair] = "at %.1f, %s" % [now, one.middle]
