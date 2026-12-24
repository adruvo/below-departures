class_name CrewView
extends ViewLayer
## The people who keep the machine running. They walk around the belts, stop at a machine, look
## at it and go on. What the player builds is never in their way: they find a way around it.

const LOOKS: int = 3
const FIELDS_PER_WORKER: float = 48.0
const MOST: int = 12
const REST_SHORT: float = 3.0
const REST_LONG: float = 9.0
const TRIES: int = 6
## Nobody walks farther in one go. It would look odd, and to find such a way takes long.
const FARTHEST: float = 40.0

var _airport: Airport
var _decor: DecorView
var _grid: AStarGrid2D = AStarGrid2D.new()
var _open: Array[Vector2i] = []
## Free fields next to a machine. Workers like to stand there.
var _posts: Array[Vector2i] = []
var _groups: Array[MultiMesh] = []
var _workers: Array[Walker] = []


func set_up(stage: ViewStage) -> void:
	var airport: Airport = stage.airport
	_airport = airport
	_decor = stage.decor
	_decor.furnished.connect(rebuild)
	_grid.region = Rect2i(Vector2i.ZERO, airport.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.update()
	rebuild()
	var count: int = mini(ceili(_open.size() / FIELDS_PER_WORKER), MOST)
	for look: int in LOOKS:
		var places: Array[Transform3D] = []
		for worker: int in range(look, count, LOOKS):
			var start: Vector2i = _open[(worker * 71 + 13) % _open.size()]
			_workers.append(Walker.create(look, places.size(), _middle(start)))
			places.append(Transform3D.IDENTITY)
		_groups.append(Prop.many(self, "worker_%d" % look, places))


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
	for worker: Walker in _workers:
		worker.way = PackedVector2Array()


func refresh_land() -> void:
	rebuild()


## A motor fails: somebody goes there.
func handle(event: Dictionary) -> void:
	if event["type"] != "incident" or event["stage"] != "begins":
		return
	var effect: Dictionary = event["effect"]
	if effect["do"] != "stop_belt":
		return
	var ticks: float = Fields.number(effect, "until") - Fields.number(effect, "at")
	_call_to(Fields.cell(event), ticks / Airport.TICKS_PER_SECOND)


func move(moment: ViewMoment) -> void:
	for worker: Walker in _workers:
		if worker.follow(moment.seconds):
			worker.rest -= moment.seconds
			if worker.rest <= 0.0:
				_send(worker)
		_groups[worker.look].set_instance_transform(worker.instance, worker.pose(0.0))


## The nearest one goes to a broken belt and stays there for a while.
func _call_to(cell: Vector2i, seconds: float) -> void:
	if _workers.is_empty() or Floors.of(cell) > 0:
		return
	var spot: Vector2 = _middle(cell)
	var by_distance: Callable = func(one: Walker, other: Walker) -> bool:
		return one.at.distance_squared_to(spot) < other.at.distance_squared_to(spot)
	var near: Array[Walker] = _workers.duplicate()
	near.sort_custom(by_distance)
	for side: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		var post: Vector2i = cell + side
		if not _grid.is_in_boundsv(post) or _grid.is_point_solid(post):
			continue
		for worker: Walker in near:
			var way: Array[Vector2i] = _grid.get_id_path(Vector2i(worker.at.floor()), post)
			if not way.is_empty():
				worker.way = PackedVector2Array(way.map(_middle))
				worker.rest = seconds
				return


func _send(worker: Walker) -> void:
	worker.rest = randf_range(REST_SHORT, REST_LONG)
	var from: Vector2i = Vector2i(worker.at.floor())
	var places: Array[Vector2i] = _posts if randf() < 0.7 and not _posts.is_empty() else _open
	for attempt: int in TRIES:
		if places.is_empty():
			return
		var goal: Vector2i = _any_of(places)
		if from.distance_to(goal) > FARTHEST:
			continue
		var way: Array[Vector2i] = _grid.get_id_path(from, goal)
		if way.size() < 2:
			continue
		for cell: Vector2i in way:
			worker.way.append(_middle(cell))
		return
	# Something was built around this one. It steps out where there is room.
	if _grid.is_point_solid(from) and not _open.is_empty():
		worker.at = _middle(_any_of(_open))


static func _middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)


static func _any_of(cells: Array[Vector2i]) -> Vector2i:
	return cells[randi() % cells.size()]
