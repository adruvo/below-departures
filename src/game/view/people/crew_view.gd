class_name CrewView
extends ViewLayer
## The people who keep the machine running. They walk around the belts, look at a machine, sweep,
## or carry something from one end to the other, and one of them mends what broke. What the player
## builds is never in their way: they find a way around it, and around each other.

const LOOKS: int = 3
const FIELDS_PER_WORKER: float = 48.0
const MOST: int = 12
const REST_SHORT: float = 3.0
const REST_LONG: float = 9.0
const SWEEP_SHORT: float = 9.0
const SWEEP_LONG: float = 20.0
const TRIES: int = 6
## Nobody walks farther in one go. It would look odd, and to find such a way takes long.
const FARTHEST: float = 40.0
## So many of all ways are made with a box in the arms, and so many of all rests with a broom.
const CARRIES: float = 0.3
const SWEEPS: float = 0.35
## When nothing has jammed for so long, some of them have a break together.
const QUIET: float = 120.0
const BREAK: float = 18.0
const PARTY: int = 4
## So soon after the last flight they sit down where it is light.
const UNWIND: float = 6.0
## So long somebody works on a belt that is to run faster, and stands at one to load up.
const RUSH: float = 6.0
const LOAD_UP: float = 1.5
const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]
const COFFEE: String = "people/coffee"
const BOX: String = "people/box"
const BROOM: String = "people/broom"
const SPANNER: String = "people/spanner"

var workers: Array[Figure] = []
var figures: Figures
## One of them is a goose.
var goose: GooseView

var _airport: Airport
var _decor: DecorView
var _grid: AStarGrid2D = AStarGrid2D.new()
var _open: Array[Vector2i] = []
## Free fields next to a machine. Workers like to stand there.
var _posts: Array[Vector2i] = []
var _book: FloorBook = FloorBook.new()
## Every field somebody goes over now.
var _ways: Dictionary[Figure, Array] = {}
var _quiet: float = 0.0
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()


func set_up(stage: ViewStage) -> void:
	var airport: Airport = stage.airport
	_airport = airport
	_decor = stage.decor
	_decor.furnished.connect(rebuild)
	_chance.seed = hash(airport.id)
	_grid.region = Rect2i(Vector2i.ZERO, airport.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.update()
	figures = Figures.inside(AABB(Vector3.ZERO, Vector3(airport.size.x, 1.5, airport.size.y)))
	add_child(figures)
	goose = GooseView.new()
	add_child(goose)
	goose.set_up(stage)
	rebuild()
	var count: int = mini(ceili(_open.size() / FIELDS_PER_WORKER), MOST)
	for look: int in LOOKS:
		figures.add_model("worker_%d" % look, ceili(count / float(LOOKS)))
	for thing: String in [BOX, BROOM, SPANNER, COFFEE]:
		figures.add_model(thing, count)
	for number: int in count:
		var worker: Figure = figures.take("worker_%d" % (number % LOOKS))
		workers.append(worker)
		worker.place(_middle(_open[int(number * _open.size() / float(count))]), 0.0, 0.0)
		_rest(worker)
	if not airport.is_day():
		_quiet = QUIET - UNWIND


## The machine or the land changed: other fields are free now.
func rebuild() -> void:
	_open.clear()
	_posts.clear()
	var free: PackedByteArray = _airport.sim.free_ground()
	var width: int = _airport.size.x
	for index: int in width * _airport.size.y:
		var cell: Vector2i = Vector2i(index % width, int(index / float(width)))
		var is_open: bool = free[index] == 1 and not _decor.stands_on(cell)
		_grid.set_point_solid(cell, not is_open)
		if is_open:
			_open.append(cell)
	for cell: Vector2i in _open:
		for side: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
			var next: Vector2i = cell + side
			if _grid.is_in_boundsv(next) and _grid.is_point_solid(next):
				_posts.append(cell)
	for worker: Figure in workers:
		_step_aside(worker)


func refresh_land() -> void:
	rebuild()


## A motor fails, or somebody on shift was called: one of them goes there.
func handle(event: Dictionary) -> void:
	goose.handle(event)
	if event["type"] == "day_ended":
		_quiet = QUIET - UNWIND
	if event["type"] != "incident" or event["stage"] != "begins":
		return
	var effect: Dictionary = event["effect"]
	if effect["do"] == "carry":
		_carry(Fields.cell(event), Fields.whole(effect, "flight"))
		return
	if effect["do"] == "rush":
		_call_to(Fields.cell(event), RUSH)
	# Harold sits there himself.
	var is_search: bool = (
		effect["do"] == "sit" and not Incidents.is_person(_airport, str(event["incident"]))
	)
	if effect["do"] != "stop_belt" and not is_search:
		return
	var now: float = _airport.now() * Airport.TICKS_PER_SECOND
	var ticks: float = (
		Fields.number(effect, "until") - (now if is_search else Fields.number(effect, "at"))
	)
	_call_to(Fields.cell(event), ticks / Airport.TICKS_PER_SECOND)


func move(moment: ViewMoment) -> void:
	goose.move(moment)
	if moment.seconds > 0.0:
		figures.pass_time(moment.seconds)
		_book.pass_to(figures.clock)
		_wait_for_quiet(moment.seconds)


## Counts the time without a jam. Asked twice a second at most, a break needs no more.
func _wait_for_quiet(seconds: float) -> void:
	_quiet += seconds
	if _quiet < QUIET or workers.size() < PARTY:
		return
	_quiet = 0.0
	if not _airport.is_day() or _airport.sim.jams().is_empty():
		have_a_break()


## Four of them meet around a free field and drink coffee. Returns how many come.
func have_a_break() -> int:
	var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for attempt: int in TRIES:
		if _open.is_empty():
			break
		var middle: Vector2i = _meeting_place(sides)
		if not sides.all(func(side: Vector2i) -> bool: return _is_free(middle + side)):
			continue
		var come: int = 0
		var free: Array[Figure] = workers.duplicate()
		var by_distance: Callable = func(one: Figure, other: Figure) -> bool:
			return (
				one.at(figures.clock).distance_squared_to(_middle(middle))
				< other.at(figures.clock).distance_squared_to(_middle(middle))
			)
		free.sort_custom(by_distance)
		for side: Vector2i in sides:
			var looks: float = -Vector2(-side).angle()
			for worker: Figure in free:
				var sip: Callable = _work.bind(worker, looks, Figure.Pose.DRINK, COFFEE, BREAK)
				if _go(worker, middle + side, "", sip):
					free.erase(worker)
					come += 1
					break
		if come > 1:
			return come
	return 0


## By day anywhere. At night beside the furniture where the light is on, see NookLight.
func _meeting_place(sides: Array[Vector2i]) -> Vector2i:
	var nooks: Array[Rect2i] = _decor.nooks()
	if _airport.is_day() or nooks.is_empty():
		return _any_of(_open)
	var nook: Vector2 = Rect2(nooks[_chance.randi() % nooks.size()]).get_center()
	var best: Vector2i = _open[0]
	var least: float = INF
	for cell: Vector2i in _open:
		var away: float = _middle(cell).distance_squared_to(nook)
		if away < least and sides.all(func(side: Vector2i) -> bool: return _is_free(cell + side)):
			least = away
			best = cell
	return best


## Whoever stands or walks where something was built now steps out where there is room.
func _step_aside(worker: Figure) -> void:
	var is_shut: bool = _grid.is_point_solid(_field_of(worker))
	for goal: Vector2 in worker.way:
		is_shut = is_shut or _grid.is_point_solid(Vector2i(goal.floor()))
	if not is_shut:
		is_shut = _is_shut_between(worker)
	if not is_shut:
		return
	var place: Vector2 = worker.at(figures.clock)
	if _grid.is_point_solid(_field_of(worker)) and not _open.is_empty():
		place = _middle(_any_of(_open))
	worker.way.clear()
	worker.place(place, worker.facing, figures.clock)
	_rest(worker)


## The pieces of a way are straight, and something may stand in the middle of one.
func _is_shut_between(worker: Figure) -> bool:
	var from: Vector2 = worker.at(figures.clock)
	for goal: Vector2 in worker.way:
		for step: int in ceili(from.distance_to(goal)):
			if _grid.is_point_solid(Vector2i(from.move_toward(goal, step).floor())):
				return true
		from = goal
	return false


## The nearest one goes to a belt and works there, then does what `then` says.
func _call_to(cell: Vector2i, seconds: float, then: Callable = _send) -> void:
	if workers.is_empty() or Floors.of(cell) > 0:
		return
	var spot: Vector2 = _middle(cell)
	var by_distance: Callable = func(one: Figure, other: Figure) -> bool:
		var here: Vector2 = one.at(figures.clock)
		return here.distance_squared_to(spot) < other.at(figures.clock).distance_squared_to(spot)
	var near: Array[Figure] = workers.duplicate()
	near.sort_custom(by_distance)
	for side: Vector2i in SIDES:
		var post: Vector2i = cell + side
		if not _is_free(post):
			continue
		var looks: float = -Vector2(-side).angle()
		for worker: Figure in near:
			var work: Callable = _work.bind(worker, looks, Figure.Pose.MEND, SPANNER, seconds, then)
			if _go(worker, post, "", work):
				return


## The nearest one takes bags off a belt and brings them to a gate.
func _carry(cell: Vector2i, flight: int) -> void:
	for state: Dictionary in _airport.flights():
		if Fields.whole(state, "id") == flight:
			_call_to(cell, LOAD_UP, _bring.bind(_airport.chute_cell(Fields.whole(state, "stand"))))


func _bring(worker: Figure, gate: Vector2i) -> void:
	for side: Vector2i in SIDES:
		if _is_free(gate + side) and _go(worker, gate + side, BOX, _rest.bind(worker)):
			return
	_send(worker)


## Stands there and does something. Then it goes on.
func _work(
	worker: Figure,
	looks: float,
	does: Figure.Pose,
	tool_for_it: String,
	seconds: float,
	then: Callable = _send
) -> void:
	worker.way.clear()
	_ways.erase(worker)
	figures.drop(worker)
	if not tool_for_it.is_empty():
		worker.held = figures.take(tool_for_it)
	worker.settle(looks, does, figures.clock)
	figures.show_figure(worker)
	figures.call_later(worker, seconds, then.bind(worker))


func _rest(worker: Figure) -> void:
	var seconds: float = _chance.randf_range(REST_SHORT, REST_LONG)
	var field: Vector2i = _field_of(worker)
	for side: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		var next: Vector2i = field + side
		if _grid.is_in_boundsv(next) and _grid.is_point_solid(next):
			_work(worker, -Vector2(side).angle(), Figure.Pose.STAND, "", seconds)
			return
	if _chance.randf() < SWEEPS:
		seconds = _chance.randf_range(SWEEP_SHORT, SWEEP_LONG)
		_work(worker, worker.facing, Figure.Pose.SWEEP, BROOM, seconds)
	else:
		_work(worker, worker.facing, Figure.Pose.STAND, "", seconds)


func _send(worker: Figure) -> void:
	var from: Vector2i = _field_of(worker)
	var likes_posts: bool = _chance.randf() < 0.6 and not _posts.is_empty()
	var fields: Array[Vector2i] = _posts if likes_posts else _open
	var thing: String = BOX if _chance.randf() < CARRIES else ""
	for attempt: int in TRIES:
		if fields.is_empty():
			break
		var goal: Vector2i = _any_of(fields)
		if from.distance_to(goal) > FARTHEST or from == goal:
			continue
		if _go(worker, goal, thing, _rest.bind(worker)):
			return
	figures.call_later(worker, REST_SHORT, _send.bind(worker))


## Whether there is a way that nobody else is on.
func _go(worker: Figure, goal: Vector2i, thing: String, then: Callable) -> bool:
	var from: Vector2i = _field_of(worker)
	var fields: Array[Vector2i] = _grid.get_id_path(from, goal)
	if fields.is_empty():
		return false
	for other: Figure in workers:
		if other == worker:
			continue
		var others: Array = _ways.get(other, [])
		var is_going_to_rest: bool = not others.is_empty() and fields.has(others[-1])
		if is_going_to_rest or fields.has(_field_of(other)) or others.has(goal):
			return false
	var way: PackedVector2Array = HallPeople.bends_of(PackedVector2Array(fields.map(_middle)))
	var here: Vector2 = worker.at(figures.clock)
	if not _book.take(worker.get_instance_id(), here, way, figures.clock):
		return false
	figures.drop(worker)
	worker.pose = Figure.Pose.STAND
	if not thing.is_empty():
		worker.pose = Figure.Pose.CARRY
		worker.held = figures.take(thing)
	_ways[worker] = fields
	figures.walk(worker, way, figures.clock, then)
	return true


func _field_of(worker: Figure) -> Vector2i:
	return Vector2i(worker.at(figures.clock).floor())


func _is_free(field: Vector2i) -> bool:
	return _grid.is_in_boundsv(field) and not _grid.is_point_solid(field)


func _any_of(cells: Array[Vector2i]) -> Vector2i:
	return cells[_chance.randi() % cells.size()]


static func _middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)
