extends GdUnitTestSuite
## Everybody in the halls: they sit on seats, walk around what stands there and never through each
## other.

const SEED: int = 7
const LOOK_EVERY: float = 0.25
## Seconds of a morning, long enough for lines, for some to get up and others to sit down.
const LONG: float = 150.0
## Two people whose middles are nearer than this would touch.
const NEAREST: float = 0.3


func test_people_walk_around_the_furniture() -> void:
	var stove: Rect2 = Rect2(3.0, 2.0, 2.0, 2.0)
	var hall: HallPeople = HallPeople.create(null, null, Rect2i(0, 0, 8, 6), [stove], 0.0)
	var way: PackedVector2Array = hall.way_between(Vector2i(1, 2), Vector2i(6, 2))
	assert_int(way.size()).is_greater(3)
	for index: int in way.size() - 1:
		for step: int in 21:
			var at: Vector2 = way[index].lerp(way[index + 1], step / 20.0)
			assert_bool(stove.has_point(at)).is_false()
	assert_array(hall.way_between(Vector2i(1, 2), Vector2i(4, 3))).is_empty()


func test_a_crowd_leaves_nobody_behind_when_the_picture_closes() -> void:
	var figures: Figures = Figures.inside(AABB(Vector3.ZERO, Vector3.ONE * 9.0))
	figures.add_model("worker_0", 3)
	var known: Array[WeakRef] = _walkers(figures)
	figures.pass_time(1.0)
	figures.free()
	for one: WeakRef in known:
		assert_object(one.get_ref()).is_null()


func test_two_never_take_the_same_floor_at_the_same_time() -> void:
	var book: FloorBook = FloorBook.new()
	var way: PackedVector2Array = PackedVector2Array([Vector2(6.0, 0.5)])
	assert_bool(book.take(1, Vector2(0.5, 0.5), way, 0.0)).is_true()
	var back: PackedVector2Array = PackedVector2Array([Vector2(0.5, 0.5)])
	assert_bool(book.take(2, Vector2(6.0, 0.5), back, 0.0)).is_false()
	var beside: PackedVector2Array = PackedVector2Array([Vector2(0.5, 1.6)])
	assert_bool(book.take(3, Vector2(6.0, 1.6), beside, 0.0)).is_true()
	assert_bool(book.take(2, Vector2(6.0, 0.5), back, 6.0)).is_true()


func test_halls_are_full_of_life_and_nobody_stands_in_anybody() -> void:
	for id: String in Catalog.airports():
		var airport: Airport = Airport.open(id, SEED)
		BotPlayer.prepare(airport)
		airport.order({"do": "open_day"})
		var crowd: CrowdView = _crowd_of(airport)
		var moment: ViewMoment = ViewMoment.new()
		moment.seconds = 0.05
		var met: Dictionary[String, String] = {}
		var walked: Dictionary[Figure, bool] = {}
		var steps: int = int(LONG / moment.seconds)
		for step: int in steps:
			airport.run(1)
			var motions: PackedInt32Array = airport.sim.motions()
			crowd.beat(motions)
			crowd.move(moment)
			if step % int(LOOK_EVERY / moment.seconds) == 0:
				_look(id, crowd, met, walked)
		for hall: HallPeople in crowd.halls:
			assert_float(hall.share_of_seats_taken()).is_greater(2.0 / 3.0)
		assert_int(walked.size()).is_greater(4)
		assert_dict(met).is_empty()


func test_nobody_is_in_a_thing() -> void:
	for id: String in Catalog.airports():
		var crowd: CrowdView = _crowd_of(Airport.open(id, SEED))
		var stage: ViewStage = crowd.stage
		for index: int in mini(crowd.halls.size(), 2):
			var things: Array[Rect2] = stage.taken_upstairs if index == 0 else stage.taken_south
			if index == 1 and things.is_empty():
				continue
			for place: HallPlace in crowd.halls[index].places:
				if place.is_seat:
					continue
				for thing: Rect2 in things:
					assert_bool(thing.has_point(place.at)).is_false()


func test_the_crew_stays_off_the_machine_and_apart() -> void:
	for id: String in Catalog.airports():
		var airport: Airport = Airport.open(id, SEED)
		BotPlayer.prepare(airport)
		var decor: DecorView = auto_free(DecorView.new())
		add_child(decor)
		decor.set_up(airport, AirportLook.of(id))
		decor.furnish()
		var crew: CrewView = auto_free(CrewView.new())
		add_child(crew)
		crew.set_up(ViewStage.of(airport, decor))
		var free: PackedByteArray = airport.sim.free_ground()
		var did: Dictionary[Figure.Pose, bool] = {}
		var moment: ViewMoment = ViewMoment.new()
		moment.seconds = LOOK_EVERY
		for step: int in int(LONG / LOOK_EVERY):
			crew.move(moment)
			for index: int in crew.workers.size():
				var worker: Figure = crew.workers[index]
				var at: Vector2 = worker.at(crew.figures.clock)
				var field: Vector2i = Vector2i(at.floor())
				did[worker.pose] = true
				assert_int(free[field.y * airport.size.x + field.x]).is_equal(1)
				for other: Figure in crew.workers.slice(index + 1):
					var apart: float = at.distance_to(other.at(crew.figures.clock))
					assert_float(apart).is_greater(NEAREST)
		assert_int(did.size()).is_greater(1)


func _crowd_of(airport: Airport) -> CrowdView:
	var stage: ViewStage = ViewStage.of(airport)
	for layer: ViewLayer in [TerminalView.new(), ConcourseView.new()]:
		add_child(layer)
		auto_free(layer)
		layer.set_up(stage)
	var crowd: CrowdView = auto_free(CrowdView.new())
	add_child(crowd)
	crowd.set_up(stage)
	return crowd


## Notes everybody who touches somebody else, and everybody who is on the way.
func _look(
	id: String, crowd: CrowdView, met: Dictionary[String, String], walked: Dictionary[Figure, bool]
) -> void:
	var now: float = crowd.figures.clock
	var fields: Dictionary[Vector2i, Array] = {}
	var everybody: Array[Figure] = []
	for hall: HallPeople in crowd.halls:
		everybody.append_array(hall.guests)
		for guest: Figure in hall.guests:
			if not guest.way.is_empty():
				walked[guest] = true
	for line: DeskLine in crowd.lines:
		everybody.append_array(line.people)
	for one: Figure in everybody:
		var at: Vector2 = one.at(now)
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				for other: Figure in fields.get(Vector2i(at.floor()) + Vector2i(x, y), []):
					if other.at(now).distance_to(at) < NEAREST:
						var words: String = "%s: at %.1f somebody touches somebody at %s"
						met["%s %s" % [id, at.round()]] = words % [id, now, at]
		var field: Vector2i = Vector2i(at.floor())
		if not fields.has(field):
			fields[field] = []
		fields[field].append(one)


## Nothing but the crowd itself holds them afterwards.
func _walkers(figures: Figures) -> Array[WeakRef]:
	var known: Array[WeakRef] = []
	for number: int in 3:
		var figure: Figure = figures.take("worker_0")
		known.append(weakref(figure))
		var way: PackedVector2Array = [Vector2(4.0, number), Vector2(8.0, number)]
		figures.walk(figure, way, 0.0, figures.show_figure.bind(figure))
	return known
