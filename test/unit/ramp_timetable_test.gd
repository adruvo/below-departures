extends GdUnitTestSuite

## A whole day on every apron, with all flights that the airport ever has: nothing drives through
## anything else, and the work at the planes gets done.

const LOOK_EVERY: float = 0.2
## Gates with less than this between two flights cannot have both planes in time.
const TURNROUND: float = 24.0


func test_nothing_ever_touches_on_a_whole_day() -> void:
	for id: String in GameConfig.AIRPORTS:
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


func test_planes_are_there_when_their_gate_opens() -> void:
	for id: String in GameConfig.AIRPORTS:
		var before: Dictionary[int, float] = {}
		var late: int = 0
		for course: PlaneCourse in _day_of(id):
			assert_float(course.push).is_greater_equal(course.close)
			assert_float(course.push - course.close).is_less(20.0)
			var is_tight: bool = course.open - before.get(course.stand, -INF) < TURNROUND
			before[course.stand] = course.close
			if course.parked_from() > course.open:
				late += 1
				if not is_tight:
					print(
						(
							"%s: %d comes %.1f late"
							% [id, course.flight, course.parked_from() - course.open]
						)
					)
				assert_bool(is_tight).is_true()
				assert_float(course.parked_from() - course.open).is_less(20.0)
		print("%s: %d planes come after their gate opens" % [id, late])


func test_most_planes_get_fuel_food_and_a_tractor() -> void:
	for id: String in GameConfig.AIRPORTS:
		var courses: Array[PlaneCourse] = _day_of(id)
		var clock: int = Time.get_ticks_msec()
		var table: RampTimetable = _table_of(courses)
		clock = Time.get_ticks_msec() - clock
		var counts: Dictionary[RampTrip.Kind, int] = {}
		var most: int = 0
		for kind: RampTrip.Kind in RampTrip.Kind.values():
			counts[kind] = 0
			most = maxi(most, table.most(kind))
		for trip: RampTrip in table.trips:
			counts[trip.kind] += 1
		print(
			(
				"%s: %d planes, trips %s, %d of one kind, %d ms"
				% [id, courses.size(), counts, most, clock], table.misses
			)
		)
		assert_int(most).is_less_equal(TrafficView.POOL)
		assert_int(counts[RampTrip.Kind.TRACTOR]).is_greater_equal(floori(courses.size() * 0.9))
		assert_int(counts[RampTrip.Kind.FUEL]).is_greater_equal(floori(courses.size() * 0.75))
		assert_int(counts[RampTrip.Kind.FOOD]).is_greater_equal(floori(courses.size() * 0.75))


func _day_of(id: String) -> Array[PlaneCourse]:
	var airport: Airport = Airport.open(id, 1)
	var courses: Array[PlaneCourse] = []
	for index: int in airport.flight_defs.size():
		var flight: Dictionary = airport.flight_defs[index]
		var stand: int = Fields.whole(flight, "stand")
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
	var columns: PackedFloat32Array = PackedFloat32Array()
	for course: PlaneCourse in courses:
		if not columns.has(course.column):
			columns.append(course.column)
	columns.sort()
	return RampTimetable.of(courses, columns, RampRoad.around(columns[-1]))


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
