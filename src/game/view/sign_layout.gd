class_name SignLayout
extends RefCounted
## Finds room for signs on the screen. The ones in front stay where they are, those behind move
## up until they are free. What would drift too far from its machine is not shown at all: the
## player comes closer and there is room again.

## For a sign without a place.
const NO_ROOM: Vector2 = Vector2.INF
## A sign moves up by at most this many times its own height.
const MOST_LIFT: float = 1.7
const GAP: float = 3.0

var _picture: Rect2
var _taken: Array[Rect2] = []


## No sign leaves `picture` or lies on one of the `panels`.
func _init(picture: Rect2, panels: Array[Rect2]) -> void:
	_picture = picture
	_taken.append_array(panels)


## How far each of the boxes on the screen has to move, in pixels. They also keep clear of all boxes
## that got a place before.
func place(boxes: Array[Rect2]) -> PackedVector2Array:
	var order: Array[int] = []
	order.assign(range(boxes.size()))
	order.sort_custom(
		func(a: int, b: int) -> bool:
			if boxes[a].end.y == boxes[b].end.y:
				return a < b
			return boxes[a].end.y > boxes[b].end.y
	)
	var shifts: PackedVector2Array = PackedVector2Array()
	shifts.resize(boxes.size())
	for index: int in order:
		shifts[index] = _find(boxes[index])
		if shifts[index] != NO_ROOM:
			_taken.append(Rect2(boxes[index].position + shifts[index], boxes[index].size))
	return shifts


func _find(box: Rect2) -> Vector2:
	# What it stands for is not in the picture, or the sign is wider than the picture.
	if not _picture.has_point(box.get_center()) or box.size.x > _picture.size.x:
		return NO_ROOM
	var inside: Vector2 = box.position.clamp(_picture.position, _picture.end - box.size)
	var lift: float = _lift(Rect2(inside, box.size))
	if lift == INF or inside.y - lift < _picture.position.y:
		return NO_ROOM
	return inside - box.position - Vector2(0.0, lift)


func _lift(box: Rect2) -> float:
	var wide: Rect2 = box.grow(GAP)
	var lift: float = 0.0
	var is_free: bool = false
	while not is_free:
		is_free = true
		for other: Rect2 in _taken:
			if Rect2(wide.position - Vector2(0.0, lift), wide.size).intersects(other):
				lift = wide.end.y - other.position.y + 0.5
				is_free = false
				if lift > box.size.y * MOST_LIFT:
					return INF
	return lift
