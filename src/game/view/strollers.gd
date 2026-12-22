class_name Strollers
extends RefCounted
## People in a hall who are early: they go from one spot to another, around the furniture, and
## stand there for a while. CrowdView draws them.

const REST_SHORT: float = 2.0
const REST_LONG: float = 14.0

var walkers: Array[Walker] = []

var _grid: AStarGrid2D = AStarGrid2D.new()
var _spots: PackedVector2Array = PackedVector2Array()


## `hall` is the floor they walk on, `taken` what stands on it. They like the `spots` and every
## free field beside something that stands there.
static func create(hall: Rect2i, spots: PackedVector2Array, taken: Array[Rect2]) -> Strollers:
	var people: Strollers = Strollers.new()
	var grid: AStarGrid2D = people._grid
	grid.region = hall
	grid.offset = Vector2.ONE * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var beside: PackedVector2Array = PackedVector2Array()
	for area: Rect2 in taken:
		var from: Vector2i = Vector2i(area.position.floor())
		var fields: Rect2i = Rect2i(from, Vector2i(area.end.ceil()) - from).intersection(hall)
		if fields.has_area():
			grid.fill_solid_region(fields)
			var middle: Vector2 = Rect2(fields).get_center()
			var half: Vector2 = Rect2(fields).size * 0.5 + Vector2.ONE * 0.5
			for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				beside.append(middle + side * half)
	for spot: Vector2 in spots + beside:
		if people._is_free(Vector2i(spot.floor())):
			people._spots.append(spot)
	return people


## Puts a figure on one of the spots.
func add(look: int, instance: int) -> void:
	walkers.append(Walker.create(look, instance, _spots[walkers.size() * 5 % _spots.size()]))


## Something new stands there. Whoever was in its way is somewhere else.
func keep_free(area: Rect2) -> void:
	var from: Vector2i = Vector2i(area.position.floor())
	var fields: Rect2i = Rect2i(from, Vector2i(area.end.ceil()) - from).intersection(_grid.region)
	if not fields.has_area():
		return
	_grid.fill_solid_region(fields)
	var free: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in _spots:
		if _is_free(Vector2i(spot.floor())):
			free.append(spot)
	_spots = free
	for walker: Walker in walkers:
		walker.way.clear()
		if not _is_free(Vector2i(walker.at.floor())):
			walker.at = _spots[randi() % _spots.size()]


## `seconds` that passed in the airport.
func walk(seconds: float) -> void:
	for walker: Walker in walkers:
		if walker.follow(seconds):
			walker.rest -= seconds
			if walker.rest <= 0.0:
				walker.rest = randf_range(REST_SHORT, REST_LONG)
				walker.way = way_between(walker.at, _spots[randi() % _spots.size()])


## Around everything that stands there. Empty when no way leads from one to the other.
func way_between(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start: Vector2i = Vector2i(from.floor())
	var goal: Vector2i = Vector2i(to.floor())
	if not _is_free(start) or not _is_free(goal):
		return PackedVector2Array()
	return _grid.get_point_path(start, goal)


func _is_free(field: Vector2i) -> bool:
	return _grid.is_in_boundsv(field) and not _grid.is_point_solid(field)
