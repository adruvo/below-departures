extends GdUnitTestSuite

## The stress machine of the frame budget has a day that the ramp can plan. With all flights of a
## gate at the same hour it could not, and tools/bench.cmd never ended.

const BLOCKS: int = 1


func test_the_ramp_can_plan_the_day_of_the_stress_machine() -> void:
	var airport: Airport = Airport.open(Catalog.airports()[0], 1)
	airport.size = SolverBot.begin_stress(airport.sim, BLOCKS)
	var courses: Array[PlaneCourse] = []
	for flight: Dictionary in airport.flights():
		var stand: int = Fields.whole(flight, "stand")
		var column: float = RampPlaces.column(airport.chute_cell(stand))
		var course: PlaneCourse = PlaneCourse.create(column, airport.size.x)
		course.flight = Fields.whole(flight, "id")
		course.stand = stand
		course.open = Fields.number(flight, "open") / Airport.TICKS_PER_SECOND
		course.close = Fields.number(flight, "close") / Airport.TICKS_PER_SECOND
		courses.append(course)
	assert_int(courses.size()).is_greater(0)
	for course: PlaneCourse in TaxiPlan.of(courses).courses:
		assert_bool(is_finite(course.go)).is_true()
		assert_float(course.push).is_greater(course.turn_in)
