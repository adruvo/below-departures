extends GdUnitTestSuite

## The corner beside every gate: no stand like the next one, and nothing in anybody's way.


func test_neighbors_have_different_corners() -> void:
	for id: String in GameConfig.AIRPORTS:
		for stand: int in Airport.open(id, 1).stand_count() - 1:
			assert_int(StandLife.nook_of(id, stand)).is_not_equal(StandLife.nook_of(id, stand + 1))


func test_things_leave_room_for_loader_and_people() -> void:
	for id: String in GameConfig.AIRPORTS:
		var look: AirportLook = AirportLook.of(id)
		for stand: int in StandLife.Nook.size():
			var last: Rect2 = Rect2()
			for thing: Dictionary in StandLife.things_of(
				StandLife.nook_of(id, stand), look, 0.0, stand
			):
				var place: Transform3D = SceneryView.place_of(thing, 0.0)
				var ground: Rect2 = Prop.footprint(str(thing["model"]), place)
				var name_of_it: String = "%s: %s on %s" % [id, thing["model"], ground]
				# The foot of a loader is east, the stairs of the next gate are west.
				(
					assert_bool(ground.end.x <= -2.2 and ground.position.x >= -3.3)
					. override_failure_message(name_of_it)
					. is_true()
				)
				(
					assert_bool(ground.end.y <= -3.9 and ground.position.y >= -6.6)
					. override_failure_message(name_of_it)
					. is_true()
				)
				assert_bool(last.intersects(ground)).is_false()
				last = ground


func test_loadmaster_goes_to_work_and_waves() -> void:
	var airport: Airport = Airport.open("dune_gate", 1)
	var life: StandLife = auto_free(StandLife.new())
	add_child(life)
	life.set_up(ViewStage.of(airport))
	life.show_built(airport.sim.built_stands())
	var stand: int = airport.sim.built_stands().find(1)
	var column: float = RampPlaces.column(airport.chute_cell(stand))
	var course: PlaneCourse = PlaneCourse.create(column, airport.size.x)
	course.stand = stand
	course.open = 100.0
	course.close = 160.0
	course.turn_in = 90.0
	course.set_push(165.0)
	var post: Vector2 = Vector2(column, 0.0) + StandLife.POST
	assert_bool(life.is_at(stand, post)).is_false()
	life.serve(course, false, course.parked_from() - 1.0)
	life.pass_time(8.0)
	assert_bool(life.is_at(stand, post)).is_true()
	life.serve(course, true, course.push + 1.0)
	life.pass_time(0.5)
	assert_int(life.pose_of(stand)).is_equal(Figure.Pose.WAVE)
	life.rest(stand)
	life.pass_time(8.0)
	assert_bool(life.is_at(stand, post)).is_false()
