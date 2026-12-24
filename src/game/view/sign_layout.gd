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
## What is taken is kept by strips of the picture this wide, so that a sign asks only those near it.
const STRIP: float = 120.0

var _picture: Rect2
var _taken: Dictionary[int, Array] = {}


## No sign leaves `picture` or lies on one of the `panels`.
func _init(picture: Rect2, panels: Array[Rect2]) -> void:
	_picture = picture
	for panel: Rect2 in panels:
		_take(panel)


## How far each of the boxes on the screen has to move, in pixels. They also keep clear of all boxes
## that got a place before.
func place(boxes: Array[Rect2]) -> PackedVector2Array:
	# The lowest edge first, then the number: vectors are sorted by x, then by y.
	var order: PackedVector2Array = PackedVector2Array()
	for index: int in boxes.size():
		order.append(Vector2(-boxes[index].end.y, index))
	order.sort()
	var shifts: PackedVector2Array = PackedVector2Array()
	shifts.resize(boxes.size())
	for entry: Vector2 in order:
		var index: int = int(entry.y)
		shifts[index] = _find(boxes[index])
		if shifts[index] != NO_ROOM:
			_take(Rect2(boxes[index].position + shifts[index], boxes[index].size))
	return shifts


func _take(box: Rect2) -> void:
	for strip: int in _strips(box):
		if not _taken.has(strip):
			_taken[strip] = []
		_taken[strip].append(box)


func _strips(box: Rect2) -> Array:
	var from: Vector2 = box.position.max(_picture.position)
	var to: Vector2 = box.end.min(_picture.end)
	return range(floori(from.x / STRIP), floori(to.x / STRIP) + 1)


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
	var near: Array[Rect2] = []
	for strip: int in _strips(wide):
		if _taken.has(strip):
			near.append_array(_taken[strip])
	var lift: float = 0.0
	var is_free: bool = false
	while not is_free:
		is_free = true
		for other: Rect2 in near:
			if Rect2(wide.position - Vector2(0.0, lift), wide.size).intersects(other):
				lift = wide.end.y - other.position.y + 0.5
				is_free = false
				if lift > box.size.y * MOST_LIFT:
					return INF
	return lift
