class_name RampView
extends ViewLayer
## Everything that moves on the apron. Planes follow their courses, which are planned for the
## whole day, vehicles have a timetable, people line up as bags go on board. All of it runs by the
## clock of the airport, so it is right at every speed and in a loaded game.

## The clock of the picture may be this far from the clock of the airport before it jumps.
const DRIFT: float = 0.6
## After a change of plan new trips begin this much later, when the new timetable is surely made.
const HEAD_START: float = 6.0
## What a plane begins sooner than this stays as it is, and by then the new plan is taken.
const MAKING: float = 2.0
## Only planes that are seen so soon, or were a moment ago, are asked where they are.
const SOON: float = 4.0

var _airport: Airport
var _clock: float = 0.0
var _courses: Array[PlaneCourse] = []
## Those of them that matter now.
var _near: Array[PlaneCourse] = []
## Those of the next plan, while the maker still works at their times.
var _coming: Array[PlaneCourse] = []
var _planes: Dictionary[int, PlaneView] = {}
var _boardings: Dictionary[int, Boarding] = {}
var _paths: Dictionary[String, GatePath] = {}
## What the plan was made of.
var _planned: int = 0
## When the list of flights is compared: fog and changed gates move them.
var _turn: Turn = Turn.take()
var _is_snowy: bool = false
var _open: PackedByteArray = PackedByteArray()
## 1 where a plane is, comes or has just left.
var _busy: PackedByteArray = PackedByteArray()
var _road: RampRoad
var _columns: PackedFloat32Array = PackedFloat32Array()
var _table: RampTimetable
## When animals have the road.
var _crossings: Array[Vector2] = []
## Kind of bag that a ministry sends back when it is on board, -1 for none, and whether it did so.
var _returned: int = -1
var _has_returned: bool = false
## Makes the courses of the planes and the timetable while the picture goes on.
var _maker: Thread = Thread.new()
## The picture waits for the maker when its clock gets here.
var _due: float = INF
var _vehicles: TrafficView = TrafficView.new()
var _stands: StandsView = StandsView.new()
var _people: RampPeople = RampPeople.new()
var _rides: LoaderRides = LoaderRides.new()
var _life: StandLife = StandLife.new()


func _init() -> void:
	for part: Node3D in [_stands, _vehicles, _people, _rides, _life]:
		add_child(part)


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	var last: float = 0.0
	_open.resize(Doors.gates(_airport))
	for stand: int in _open.size():
		_columns.append(RampPlaces.column(_airport.chute_cell(stand)))
		last = maxf(last, _columns[-1])
	_busy.resize(_open.size())
	_is_snowy = stage.look.number("cover", "land", 0.0) > 0.0
	_stands.set_up(_airport)
	_life.set_up(stage)
	Prop.single(self, "ramp/garage", RampPlaces.GARAGE)
	_road = RampRoad.around(last)
	for find: Dictionary in stage.look.finds():
		match str(find["find"]):
			"goose":
				_crossings = GooseWalk.crossings(_airport)
			"returned":
				_returned = SimWorld.bag_kinds().find(str(find["bag"]))
	_vehicles.set_up()
	_people.set_up(_open.size(), _airport.size.x)
	_rides.set_up()
	refresh_books()
	_start_day()


func refresh_books() -> void:
	var built: PackedByteArray = _airport.sim.built_stands().slice(0, _open.size())
	_stands.show_built(built)
	_life.show_built(built)


func handle(event: Dictionary) -> void:
	var stand: int = event.get("stand", 0)
	match str(event["type"]):
		"chute_opened" when stand < _open.size():
			_open[stand] = 1
		"chute_closed" when stand < _open.size():
			_open[stand] = 0
		"delivered":
			_load(event)
		"day_started":
			_start_day()


func move(moment: ViewMoment) -> void:
	_clock += moment.seconds
	if _airport.is_day():
		var now: float = _airport.now()
		if absf(now - _clock) > DRIFT:
			_clock = now
			_settle()
		else:
			_clock = lerpf(_clock, now, 0.1)
		if _turn.is_due(moment.seconds):
			_plan_again()
			_look_who_is_near()
	_move_planes(moment.seconds)
	_serve(moment.seconds)
	_take_table()
	_vehicles.show_time(_clock)
	_rides.move(moment.seconds)
	_life.pass_time(moment.seconds)


func _start_day() -> void:
	for plane: PlaneView in _planes.values():
		plane.queue_free()
	_planes.clear()
	_courses.clear()
	_near.clear()
	_boardings.clear()
	_rides.clear()
	_stands.clear()
	_open.fill(0)
	_has_returned = false
	_planned = 0
	if _maker.is_started():
		_maker.wait_to_finish()
	_coming = []
	_due = INF
	_table = null
	_clock = _airport.now() if _airport.is_day() else 0.0
	if not _airport.is_day():
		_vehicles.follow(null)
		return
	for flight: Dictionary in _airport.sim.flights():
		var stand: int = Fields.whole(flight, "stand")
		if str(flight["phase"]) == "open" and stand < _open.size():
			_open[stand] = 1
	_plan_again()
	if _clock > DRIFT:
		# The day runs already: its planes are there at once, vehicles when their timetable is made.
		_courses = TaxiPlan.of_copies(_coming).courses
		_get_ready_to_board()
		_settle_people()


## The clock has jumped: everything is at once where it would be, and nothing is still to come.
func _settle() -> void:
	if _maker.is_started():
		_take_plan()
	_settle_people()
	_vehicles.follow(_table)
	_look_who_is_near()


func _settle_people() -> void:
	for boarding: Boarding in _boardings.values():
		boarding.settle(_clock)


func _look_who_is_near() -> void:
	_near = _courses.filter(func(course: PlaneCourse) -> bool: return course.is_near(_clock, SOON))


## Makes the plan of the day, or changes it when flights have other times or gates now.
func _plan_again() -> void:
	var flights: Array[Dictionary] = _airport.flights()
	var kept: Array[PlaneCourse] = []
	var signs: Array[int] = []
	for flight: Dictionary in flights:
		if str(flight["phase"]) == "off":
			continue
		signs.append_array(
			[
				Fields.whole(flight, "id"),
				Fields.whole(flight, "stand"),
				Fields.whole(flight, "open"),
				Fields.whole(flight, "close")
			]
		)
		_note_bags(flight)
	var planned: int = hash(signs)
	if planned == _planned:
		return
	_planned = planned
	# Nobody else reads the courses while they change.
	if _maker.is_started():
		_take_plan()
	var gates: PackedInt32Array = Parking.of(_airport, flights)
	for index: int in flights.size():
		if str(flights[index]["phase"]) != "off" and gates[index] != Parking.NOWHERE:
			kept.append(_course_of(flights[index], gates[index]))
	_coming = kept
	if _table == null:
		_start_maker(-INF, 0.0, [])
		return
	# What is under way goes on, everything else is planned anew.
	var from: float = _clock + HEAD_START
	_due = _clock + MAKING
	var trips: Array[RampTrip] = _table.trips.filter(
		func(trip: RampTrip) -> bool: return trip.starts() < from and trip.ends() > _clock
	)
	_start_maker(_due, from, trips)


## Nobody else touches these courses until they are taken.
func _start_maker(fixed: float, from: float, trips: Array[RampTrip]) -> void:
	var plan: Callable = RampTimetable.with_planes.bind(
		_coming, _columns, _road, _crossings, fixed, from, trips
	)
	_maker.start(plan, Thread.PRIORITY_LOW)


func _take_plan() -> void:
	_table = _maker.wait_to_finish()
	_due = INF
	_courses = _coming
	_coming = []
	# Vehicles that were under way follow the new times of their planes.
	var of_flight: Dictionary[int, PlaneCourse] = {}
	for course: PlaneCourse in _courses:
		of_flight[course.flight] = course
	for trip: RampTrip in _table.trips:
		if trip.course != null:
			trip.course = of_flight.get(trip.course.flight, trip.course)
	_get_ready_to_board()


func _get_ready_to_board() -> void:
	for course: PlaneCourse in _courses:
		if not _boardings.has(course.flight):
			var path: GatePath = _path_to(course.model)
			var bags: int = Fields.whole(_airport.flight_defs[course.flight], "bags")
			_boardings[course.flight] = Boarding.create(course, bags, path.to_foot, path.to_door)
		_boardings[course.flight].course = course
	_look_who_is_near()


func _course_of(flight: Dictionary, stand: int) -> PlaneCourse:
	var id: int = Fields.whole(flight, "id")
	var column: float = RampPlaces.column(_airport.chute_cell(stand))
	var course: PlaneCourse = null
	for known: PlaneCourse in _courses:
		if known.flight == id and known.stand == stand:
			course = known.copy()
	if course == null:
		course = PlaneCourse.create(column, _airport.size.x)
		course.flight = id
		course.stand = stand
		course.model = PlaneView.model_for(Fields.whole(_airport.flight_defs[id], "bags"))
	course.open = Fields.number(flight, "open") / Airport.TICKS_PER_SECOND
	course.close = Fields.number(flight, "close") / Airport.TICKS_PER_SECOND
	return course


## Whoever comes home gets off, and nobody gets on.
func _note_bags(flight: Dictionary) -> void:
	var boarding: Boarding = _boardings.get(Fields.whole(flight, "id"))
	if boarding != null and not Doors.is_family(_airport, Fields.whole(flight, "stand")):
		boarding.share = (
			Fields.number(flight, "loaded") / maxf(Fields.number(flight, "planned"), 1.0)
		)


func _path_to(model: String) -> GatePath:
	if not _paths.has(model):
		_paths[model] = GatePath.to(model)
	return _paths[model]


func _move_planes(seconds: float) -> void:
	for course: PlaneCourse in _near:
		var plane: PlaneView = _planes.get(course.flight)
		if course.is_in_sight(_clock):
			if plane == null:
				plane = PlaneView.create(course.model, _airport.airline_color(course.flight))
				add_child(plane)
				_planes[course.flight] = plane
			plane.follow(course, _clock, seconds)
			if _is_snowy and course.is_rolling(_clock) and _clock > course.push:
				plane.shed_snow()
		elif plane != null:
			plane.queue_free()
			_planes.erase(course.flight)


## Stairs, blocks and people of the flight that each stand is busy with.
func _serve(seconds: float) -> void:
	for stand: int in _open.size():
		_stands.move_door(stand, _open[stand] == 1, seconds)
		_people.hide_line(stand)
		_busy[stand] = 0
	for course: PlaneCourse in _near:
		if (
			_clock < course.parked_from() - StandsView.MARSHAL_FROM - 1.0
			or _clock > course.push + StandLife.LATE
		):
			continue
		_busy[course.stand] = 1
		_life.serve(course, _boardings[course.flight].share >= 1.0, _clock)
		var path: GatePath = _path_to(course.model)
		_stands.serve(course.stand, course, path, _clock)
		if not course.is_parked(_clock):
			continue
		var boarding: Boarding = _boardings[course.flight]
		var before: float = boarding.front
		boarding.step(_clock, seconds)
		if boarding.share >= 1.0 and _returned >= 0 and not _has_returned:
			_has_returned = true
			var door: Vector3 = _planes[course.flight].cargo_door()
			_rides.start(course.column, door, _returned, Color(0.6, 0.6, 0.6, 0.0), true)
		var walks: bool = boarding.is_arriving(_clock) or boarding.front > before + 0.0001
		_people.show_line(course.stand, boarding, path, _clock, walks, seconds)
	_people.send()
	for stand: int in _busy.size():
		if _busy[stand] == 0:
			_life.rest(stand)


func _take_table() -> void:
	if _maker.is_started() and (not _maker.is_alive() or _clock > _due):
		_take_plan()
		_vehicles.follow(_table)


func _exit_tree() -> void:
	if _maker.is_started():
		_maker.wait_to_finish()


func _load(event: Dictionary) -> void:
	var cell: Vector2i = Fields.cell(event)
	var flight: int = Fields.whole(event, "flight")
	for course: PlaneCourse in _courses:
		if course.flight == flight and course.is_parked(_clock) and _planes.has(flight):
			if _airport.chute_cell(course.stand) != cell:
				continue
			var flag: Color = _airport.flight_color(flight).srgb_to_linear()
			flag.a = BagView.flags(_airport.flight_symbol(flight), Fields.whole(event, "serial"))
			var kind: int = SimWorld.bag_kinds().find(str(event["bag"]))
			_rides.start(course.column, _planes[flight].cargo_door(), kind, flag)
