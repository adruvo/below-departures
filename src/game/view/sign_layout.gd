class_name SignLayout
extends RefCounted
## Finds room for signs on the screen. The ones in front stay where they are, those behind move
## up until they are free. What would drift too far from its machine is not shown at all: the
## player comes closer and there is room again.

## Lift of a sign for which there is no room.
const NO_ROOM: float = INF
## A sign moves up by at most this many times its own height.
const MOST_LIFT: float = 1.7
const GAP: float = 3.0


## How far each of the boxes on the screen has to move up, in pixels.
static func arrange(boxes: Array[Rect2]) -> PackedFloat32Array:
	var order: Array[int] = []
	order.assign(range(boxes.size()))
	order.sort_custom(
		func(a: int, b: int) -> bool:
			if boxes[a].end.y == boxes[b].end.y:
				return a < b
			return boxes[a].end.y > boxes[b].end.y
	)
	var lifts: PackedFloat32Array = PackedFloat32Array()
	lifts.resize(boxes.size())
	var taken: Array[Rect2] = []
	for index: int in order:
		var lift: float = _lift(boxes[index].grow(GAP), taken)
		lifts[index] = lift
		if lift != NO_ROOM:
			var place: Rect2 = boxes[index]
			place.position.y -= lift
			taken.append(place)
	return lifts


static func _lift(box: Rect2, taken: Array[Rect2]) -> float:
	var lift: float = 0.0
	var is_free: bool = false
	while not is_free:
		is_free = true
		for other: Rect2 in taken:
			var place: Rect2 = Rect2(box.position - Vector2(0.0, lift), box.size)
			if place.intersects(other):
				lift = box.end.y - other.position.y + 0.5
				is_free = false
				if lift > box.size.y * MOST_LIFT:
					return NO_ROOM
	return lift
