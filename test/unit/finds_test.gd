extends GdUnitTestSuite

## Small things to find: every airport has some, and they keep out of the way.


func test_every_airport_has_something_to_find() -> void:
	for id: String in GameConfig.AIRPORTS:
		var look: AirportLook = AirportLook.of(id)
		assert_array(look.finds()).is_not_empty()
		var stage: ViewStage = ViewStage.of(Airport.open(id, 1))
		var finds: FindsView = auto_free(FindsView.new())
		add_child(finds)
		finds.set_up(stage)
		var moment: ViewMoment = ViewMoment.new()
		moment.seconds = 0.5
		moment.delta = 0.5
		finds.handle({"type": "day_started"})
		finds.move(moment)
		finds.rebuild()


func test_no_vehicle_meets_the_goose() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var columns: PackedFloat32Array = PackedFloat32Array()
	for stand: int in airport.stand_count():
		columns.append(RampPlaces.column(airport.chute_cell(stand)))
	columns.sort()
	var road: RampRoad = RampRoad.around(columns[-1])
	var crossings: Array[Vector2] = GooseWalk.crossings(airport)
	var courses: Array[PlaneCourse] = []
	for index: int in airport.flight_defs.size():
		var flight: Dictionary = airport.flight_defs[index]
		var stand: int = Fields.whole(flight, "stand")
		var column: float = RampPlaces.column(airport.chute_cell(stand))
		var course: PlaneCourse = PlaneCourse.create(column, airport.size.x)
		course.flight = index
		course.stand = stand
		course.open = Fields.number(flight, "open")
		course.close = Fields.number(flight, "close")
		course.model = PlaneView.model_for(Fields.whole(flight, "bags"))
		courses.append(course)
	courses = TaxiPlan.of(courses).courses
	var table: RampTimetable = RampTimetable.of(courses, columns, road, 0.0, [], crossings)
	var path: Rect2 = Rect2(-2.0, -8.7, 2.0, 1.4)
	var seen: int = 0
	for crossing: Vector2 in crossings:
		var now: float = crossing.x + 1.0
		while now < crossing.y - 1.0:
			now += 0.25
			for trip: RampTrip in table.trips:
				if trip.is_out(now):
					seen += 1
					for box: RampBoxes.Box in RampBoxes.of_trip(trip, now):
						assert_bool(path.has_point(box.middle)).is_false()
	assert_int(seen).is_greater(0)


func test_the_cat_sleeps_on_a_scanner() -> void:
	var airport: Airport = Airport.open("old_harbour", 1)
	var cat: WarmCat = auto_free(WarmCat.new())
	add_child(cat)
	cat.set_up(ViewStage.of(airport))
	assert_bool(cat.is_there()).is_false()
	airport.let_bot_prepare()
	var moment: ViewMoment = ViewMoment.new()
	moment.floor = 1
	cat.move(moment)
	assert_bool(cat.is_there()).is_true()


func test_a_ring_comes_along_every_seventh_day_and_only_once() -> void:
	var look: AirportLook = AirportLook.of("costa_mirage")
	for day: int in [7, 8]:
		var figures: Figures = auto_free(Figures.inside(AABB(Vector3.ZERO, Vector3.ONE)))
		add_child(figures)
		var companions: Companions = Companions.of(figures, look, day)
		companions.make_room(6)
		figures.add_model("passenger_0", 6)
		var close: int = 0
		for number: int in 6:
			var guest: Figure = figures.take("passenger_0")
			companions.join(guest)
			close += int(guest.friend != null and guest.friend_away == Vector2.ZERO)
		assert_int(close).is_equal(1 if day == 7 else 0)


func test_a_child_waits_on_a_suitcase() -> void:
	var figures: Figures = auto_free(Figures.inside(AABB(Vector3.ZERO, Vector3.ONE)))
	add_child(figures)
	var companions: Companions = Companions.of(figures, AirportLook.of("puddleton"), 1)
	companions.make_room(6)
	figures.add_model("passenger_0", 1)
	var parent: Figure = figures.take("passenger_0")
	companions.wait_with_child(HallPlace.spot(Vector2(3.0, 3.0), 0.0), 5.0, parent)
	assert_float(parent.at(0.0).distance_to(Vector2(3.0, 3.0))).is_less(0.5)
	assert_float(parent.level).is_equal(5.0)


func test_planets_stand_where_the_real_ones_are() -> void:
	# On the 21st of December 2020 the Earth was at about 90 degrees, at every solstice.
	var solstice: float = 1_608_544_800.0
	assert_float(Orrery.longitude(2, solstice)).is_equal_approx(90.0, 3.0)
	assert_float(Orrery.longitude(2, solstice + 365.25 * 86_400.0)).is_equal_approx(90.0, 3.0)


func test_the_way_of_the_sledge_is_free() -> void:
	var airport: Airport = Airport.open("aurora_north", 1)
	var look: AirportLook = AirportLook.of("aurora_north")
	var court: Rect2 = airport.court()
	var way: Rect2 = Rect2(court.position + Vector2(1.0, 0.2), Vector2(court.size.x - 2.0, 0.6))
	var things: Array = look.things_in_court()
	for work: String in look.works():
		things += look.work(work).filter(
			func(thing: Dictionary) -> bool: return str(thing["from"]) == "court"
		)
	for thing: Dictionary in things:
		(
			assert_bool(CourtView.ground_of(thing).intersects(way))
			. override_failure_message("%s stands in its way" % thing)
			. is_false()
		)


func test_the_crew_has_a_break_together() -> void:
	var airport: Airport = Airport.open("meridian", 1)
	var decor: DecorView = auto_free(DecorView.new())
	add_child(decor)
	decor.set_up(airport, AirportLook.of("meridian"))
	var crew: CrewView = auto_free(CrewView.new())
	add_child(crew)
	crew.set_up(ViewStage.of(airport, decor))
	assert_int(crew.have_a_break()).is_greater(1)
