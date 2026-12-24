extends GdUnitTestSuite

## Another gate in the middle of a day: the apron is planned anew beside the picture, and nothing
## that is under way jumps.

const SEED: int = 7
const FRAME: float = 1.0 / 60.0
## By then a plane is there and another flight still has a free gate to go to.
const LATEST: float = 150.0
## Fields that a plane rolls in one frame, and a little more.
const A_FRAME: float = PlaneCourse.SPEED * FRAME * 1.5


func test_another_gate_moves_no_plane_that_is_there() -> void:
	var airport: Airport = Airport.open("alpine_halt", SEED)
	BotPlayer.prepare(airport)
	airport.order({"do": "open_day"})
	var ramp: RampView = RampView.new()
	add_child(ramp)
	ramp.set_up(ViewStage.of(airport))
	# A test runs through the morning faster than the plan of the day is made.
	while ramp._maker.is_alive():
		OS.delay_msec(1)
	var moment: ViewMoment = ViewMoment.new()
	moment.seconds = FRAME
	var has_changed: bool = false
	while not has_changed and airport.now() < LATEST:
		airport.run(1)
		for frame: int in 3:
			ramp.move(moment)
		has_changed = not ramp._planes.is_empty() and _move_a_flight(airport)
	assert_bool(has_changed).is_true()
	var places: Dictionary[int, Vector3] = _places(ramp)
	for beat: int in 100:
		airport.run(1)
		for frame: int in 3:
			ramp.move(moment)
			var now: Dictionary[int, Vector3] = _places(ramp)
			for flight: int in now:
				if places.has(flight):
					assert_float(now[flight].distance_to(places[flight])).is_less(A_FRAME)
			places = now
	assert_array(ramp._coming).is_empty()
	for flight: Dictionary in airport.flights():
		for course: PlaneCourse in ramp._courses:
			if course.flight == Fields.whole(flight, "id"):
				assert_int(course.stand).is_equal(Fields.whole(flight, "stand"))
	ramp.free()


## In the middle of a day the picture is there at once, with its planes; the vehicles come later.
func test_nobody_waits_for_the_plan_of_a_day_that_runs() -> void:
	var airport: Airport = Airport.open("alpine_halt", SEED)
	BotPlayer.prepare(airport)
	airport.order({"do": "open_day"})
	while airport.now() < LATEST:
		airport.run(20)
	var ramp: RampView = RampView.new()
	add_child(ramp)
	ramp.set_up(ViewStage.of(airport))
	assert_object(ramp._table).is_null()
	var moment: ViewMoment = ViewMoment.new()
	moment.seconds = FRAME
	ramp.move(moment)
	assert_dict(ramp._planes).is_not_empty()
	var places: Dictionary[int, Vector3] = _places(ramp)
	while ramp._maker.is_alive():
		OS.delay_msec(1)
	ramp.move(moment)
	assert_object(ramp._table).is_not_null()
	var now: Dictionary[int, Vector3] = _places(ramp)
	for flight: int in places:
		assert_float(now[flight].distance_to(places[flight])).is_less(A_FRAME * 2.0)
	ramp.free()


func _places(ramp: RampView) -> Dictionary[int, Vector3]:
	var places: Dictionary[int, Vector3] = {}
	for flight: int in ramp._planes:
		places[flight] = ramp._planes[flight].position
	return places


func _move_a_flight(airport: Airport) -> bool:
	var flights: Array[Dictionary] = airport.flights()
	for number: int in range(flights.size() - 1, -1, -1):
		for stand: int in airport.stand_count():
			var id: int = Fields.whole(flights[number], "id")
			var is_other: bool = Fields.whole(flights[number], "stand") != stand
			if is_other:
				var command: Dictionary = {"do": "move_flight", "flight": id, "stand": stand}
				if airport.order(command).is_empty():
					return true
	return false
