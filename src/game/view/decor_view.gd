class_name DecorView
extends Node3D
## Things that stand around in the player's own hall while there is room: along the walls, and in
## the open where no machine is near. They mean nothing to the rules and make way for every part.

## Of the fields along a wall, and of the open ones, one in so many has something on it.
const ALONG_WALL: int = 3
const IN_THE_OPEN: int = 29
## Things in the open keep this far from a machine.
const ELBOW_ROOM: int = 2
## Fields around a gate or a check-in belt that stay empty: the first belt goes there.
const DOORSTEP: int = 3

var _airport: Airport
var _look: AirportLook
## Fields with something on them.
var _taken: Dictionary[Vector2i, bool] = {}


func set_up(airport: Airport, look: AirportLook) -> void:
	_airport = airport
	_look = look


## The machine or the land changed.
func refresh() -> void:
	for child: Node in get_children():
		child.queue_free()
	_taken.clear()
	var free: PackedByteArray = _airport.sim.free_ground()
	var places: Dictionary[String, Array] = {}
	for model: String in _look.decor:
		var none: Array[Transform3D] = []
		places[model] = none
	for index: int in _airport.size.x * _airport.size.y:
		var cell: Vector2i = Vector2i(index % _airport.size.x, int(index / float(_airport.size.x)))
		var roll: int = absi(hash(cell))
		if free[index] == 0 or not _is_place(cell, roll, free):
			continue
		_taken[cell] = true
		var turn: float = 90.0 if cell.y == 0 else 0.0
		if cell.x > 0 and cell.y > 0:
			turn = float(roll / 97 % 360)
		var at: Vector3 = Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		places[_look.decor[roll / 13 % _look.decor.size()]].append(Prop.turned(at, turn, 0.8))
	for model: String in places:
		var list: Array[Transform3D] = places[model]
		if not list.is_empty():
			Prop.many(self, model, list)


func stands_on(cell: Vector2i) -> bool:
	return _taken.has(cell)


func _is_place(cell: Vector2i, roll: int, free: PackedByteArray) -> bool:
	if _is_doorstep(cell) or _taken.has(cell + Vector2i.LEFT) or _taken.has(cell + Vector2i.UP):
		return false
	if cell.x == 0 or cell.y == 0:
		return roll % ALONG_WALL == 0
	return roll % IN_THE_OPEN == 0 and _has_room(cell, free)


func _is_doorstep(cell: Vector2i) -> bool:
	for stand: int in _airport.stand_count():
		var way: Vector2i = (cell - _airport.chute_cell(stand)).abs()
		if way.x < DOORSTEP and way.y < DOORSTEP:
			return true
	for source: int in _airport.source_count():
		var way: Vector2i = (cell - _airport.source_cell(source)).abs()
		if way.x < DOORSTEP and way.y < DOORSTEP:
			return true
	return false


func _has_room(cell: Vector2i, free: PackedByteArray) -> bool:
	var hall: Rect2i = Rect2i(Vector2i.ZERO, _airport.size)
	for y: int in range(cell.y - ELBOW_ROOM, cell.y + ELBOW_ROOM + 1):
		for x: int in range(cell.x - ELBOW_ROOM, cell.x + ELBOW_ROOM + 1):
			if not hall.has_point(Vector2i(x, y)) or free[y * _airport.size.x + x] == 0:
				return false
	return true
