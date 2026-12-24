extends GdUnitTestSuite
## What a player sees before anything is built: where the first belt will run, the furniture that
## has a place of its own, and people who walk around it.

const SEED: int = 3


func test_the_first_way_joins_an_opening_and_a_gate() -> void:
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, SEED)
		var way: FirstWay = FirstWay.of(airport)
		assert_int(Floors.of(way.opening)).is_equal(0)
		var legs: Array[Rect2i] = way.legs()
		assert_bool(legs[0].has_point(way.opening)).is_true()
		assert_bool(legs[1].has_point(way.gate)).is_true()
		assert_bool(legs[0].intersects(legs[1])).is_true()
		assert_bool(way.area().has_area()).is_true()


func test_a_way_from_the_south_goes_north_first() -> void:
	var way: FirstWay = FirstWay.of(Airport.open("meridian", SEED))
	assert_bool(way.is_from_south).is_true()
	var first: Rect2i = way.legs()[0]
	assert_int(first.size.y).is_greater(first.size.x)


func test_islands_with_a_place_leave_the_first_way_free() -> void:
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, SEED)
		var free: PackedByteArray = airport.sim.free_ground()
		var plots: Array[Rect2i] = []
		for island: Dictionary in AirportLook.of(id).islands():
			if not island.has("at"):
				continue
			var plot: Rect2i = Rect2i(Fields.cell(island, "at"), Fields.cell(island, "size"))
			var where: String = "%s %s" % [id, plot]
			for leg: Rect2i in FirstWay.of(airport).legs():
				assert_bool(leg.intersects(plot)).override_failure_message(where).is_false()
			for zone: Rect2i in AirportLook.of(id).zones():
				assert_bool(zone.intersects(plot)).override_failure_message(where).is_false()
			for other: Rect2i in plots:
				assert_bool(other.intersects(plot)).override_failure_message(where).is_false()
			for y: int in range(plot.position.y, plot.end.y):
				for x: int in range(plot.position.x, plot.end.x):
					(
						assert_int(free[y * airport.size.x + x])
						. override_failure_message(where)
						. is_equal(1)
					)
			plots.append(plot)


func test_every_airport_shows_furniture_on_the_first_day() -> void:
	for id: String in GameConfig.AIRPORTS:
		var airport: Airport = Airport.open(id, SEED)
		var decor: DecorView = auto_free(DecorView.new())
		decor.set_up(airport, AirportLook.of(id))
		decor.furnish()
		assert_int(decor.get_child_count()).is_greater(5)


## Spread over pictures the search finds the same places, and a newer one takes over.
func test_furniture_that_comes_bit_by_bit_stands_where_it_would_at_once() -> void:
	var places: Array[Array] = []
	for is_on_show: bool in [false, true]:
		var decor: DecorView = auto_free(DecorView.new())
		add_child(decor)
		decor.set_up(Airport.open("meridian", SEED), AirportLook.of("meridian"))
		if is_on_show:
			decor.furnish(true)
			decor.furnish(true)
			await decor.furnished
		else:
			decor.furnish()
		places.append(decor._taken.keys())
	assert_array(places[1]).is_equal(places[0])
	assert_array(places[0]).is_not_empty()


func test_furniture_sinks_out_of_the_way_while_somebody_builds() -> void:
	Settings.use_path(create_temp_dir("first_day").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	var decor: DecorView = auto_free(DecorView.new())
	decor.step_aside(true)
	assert_float(decor.position.y).is_equal(DecorView.SUNK)
	decor.step_aside(false)
	assert_float(decor.position.y).is_equal(0.0)
	Settings.set_reduced_motion(false)


func test_leftovers_lie_along_the_rim_of_the_land_for_sale() -> void:
	var rim: Rect2 = Rect2(2.0, 3.0, 10.0, 6.0)
	assert_vector(LandForSaleView.on_rim(rim, 4.0)).is_equal(Vector2(6.0, 3.0))
	assert_vector(LandForSaleView.on_rim(rim, 13.0)).is_equal(Vector2(12.0, 6.0))
	assert_vector(LandForSaleView.on_rim(rim, 20.0)).is_equal(Vector2(8.0, 9.0))


func test_strollers_walk_around_the_furniture() -> void:
	var stove: Rect2 = Rect2(3.0, 2.0, 2.0, 2.0)
	var people: Strollers = Strollers.create(
		Rect2i(0, 0, 8, 6), PackedVector2Array([Vector2(1.5, 2.5), Vector2(6.5, 2.5)]), [stove]
	)
	var way: PackedVector2Array = people.way_between(Vector2(1.5, 2.5), Vector2(6.5, 2.5))
	assert_int(way.size()).is_greater(5)
	for at: Vector2 in way:
		assert_bool(stove.has_point(at)).is_false()
	assert_array(people.way_between(Vector2(1.5, 2.5), Vector2(4.0, 3.0))).is_empty()


func test_strollers_set_out_after_a_rest() -> void:
	var people: Strollers = Strollers.create(
		Rect2i(0, 0, 8, 6), PackedVector2Array([Vector2(1.5, 2.5), Vector2(6.5, 4.5)]), []
	)
	people.add(0, 0)
	var start: Vector2 = people.walkers[0].at
	var farthest: float = 0.0
	for step: int in 600:
		people.walk(0.1)
		farthest = maxf(farthest, start.distance_to(people.walkers[0].at))
	assert_float(farthest).is_greater(1.0)


func test_only_an_airport_with_openings_in_the_south_has_a_concourse() -> void:
	for id: String in GameConfig.AIRPORTS:
		var is_from_south: bool = FirstWay.of(Airport.open(id, SEED)).is_from_south
		var depth: float = ConcourseView.depth_of(AirportLook.of(id))
		assert_bool(depth > 0.0).is_equal(is_from_south)


func test_marks_are_painted_on_land_of_the_player_only() -> void:
	var marks: FloorMarksView = auto_free(FloorMarksView.new())
	marks.set_up(AirportLook.of("meridian"))
	marks.refresh(func(_at: Vector2) -> bool: return false)
	assert_int(_painted(marks)).is_equal(0)
	marks.refresh(func(_at: Vector2) -> bool: return true)
	assert_int(_painted(marks)).is_greater(10)


## How many marks lie on the floor, without those that go away with this frame.
func _painted(marks: FloorMarksView) -> int:
	var count: int = 0
	for child: Node in marks.get_children():
		if child is MultiMeshInstance3D and not child.is_queued_for_deletion():
			var lying: MultiMeshInstance3D = child
			count += lying.multimesh.instance_count
	return count


func test_nothing_stands_on_the_duck() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var decor: DecorView = auto_free(DecorView.new())
	decor.set_up(airport, AirportLook.of("puddleton"))
	decor.furnish()
	var duck: Rect2i = Rect2i(GroundView.emblem_area(airport))
	for x: int in range(duck.position.x, duck.end.x):
		for y: int in range(duck.position.y, duck.end.y):
			assert_bool(decor.stands_on(Vector2i(x, y))).is_false()
