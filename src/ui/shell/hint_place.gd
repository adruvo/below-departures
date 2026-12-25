class_name HintPlace
extends RefCounted
## Finds where a note can lie: near the thing it is about, but not on it, not on a panel, not on the
## machine if there is other room, and all of it in the picture.

const STEP: float = 24.0
## The steps of the search all over the picture, and the way that is left for an arrow.
const STRIDE: float = 60.0
const ARROW_WAY: float = 96.0
## The same up to a panel. The arrow stops right before it, not around the thing.
const PANEL_WAY: float = 60.0
## So many pixels further away a note goes rather than lie on one more part.
const DETOUR: float = 45.0
## The same to keep the arrow from a panel that it is not about.
const AROUND: float = 500.0
const CORNER: float = 70.0

var _picture: Rect2
var _panels: Array[Rect2]


func _init(picture: Rect2, panels: Array[Rect2]) -> void:
	_picture = picture
	_panels = panels


## The upper left corner of the best place for a note about a thing here, `otherwise` where there is
## no room. `parts` are the points of the machine around it.
func beside(
	about: Vector2, size: Vector2, parts: PackedVector2Array, otherwise: Vector2
) -> Vector2:
	var best: Vector2 = otherwise
	var least: float = INF
	var holder: Rect2 = _holder(about)
	var least_way: float = PANEL_WAY if holder.has_area() else ARROW_WAY
	var corner: Vector2 = _picture.position
	while corner.y + size.y <= _picture.end.y:
		corner.x = _picture.position.x
		while corner.x + size.x <= _picture.end.x:
			var place: Rect2 = Rect2(corner, size)
			var from: Vector2 = start(place, about)
			var end: Vector2 = _end(from, about, holder)
			var way: float = from.distance_to(end)
			if way >= least_way and way < least and is_free(place):
				way += DETOUR * _covered(place, parts)
				# An arrow that ends right at the thing says more than one at the edge of its panel.
				way += end.distance_to(about)
				# From a corner an arrow points past the note it belongs to.
				way += CORNER * float(_is_corner(from, place))
				way += AROUND * float(_is_crossed(from, about, holder))
				if way < least:
					least = way
					best = corner
			corner.x += STRIDE
		corner.y += STRIDE
	return best


## Any free place at the edge, low first, and in the middle only where no edge is free. A note that
## speaks about nothing on the floor lies in nobody's way there.
func anywhere(size: Vector2) -> Vector2:
	var most: Vector2 = _picture.end - size
	var middle: float = (_picture.position.x + most.x) * 0.5
	for x: float in [_picture.position.x, most.x, middle]:
		var height: float = most.y
		while height >= _picture.position.y:
			if is_free(Rect2(Vector2(x, height), size)):
				return Vector2(x, height)
			height -= STEP
	return Vector2(middle, most.y)


func is_free(place: Rect2) -> bool:
	if not _picture.encloses(place):
		return false
	for panel: Rect2 in _panels:
		if panel.intersects(place):
			return false
	return true


## Where an arrow from a place to a thing begins.
static func start(place: Rect2, about: Vector2) -> Vector2:
	return about.clamp(place.position, place.end)


static func _is_corner(point: Vector2, place: Rect2) -> bool:
	var is_side: bool = point.x == place.position.x or point.x == place.end.x
	return is_side and (point.y == place.position.y or point.y == place.end.y)


## Where it ends: at the thing, or at the edge of the panel that the thing stands in.
func end_of_arrow(from: Vector2, about: Vector2) -> Vector2:
	return _end(from, about, _holder(about))


## The panel that the thing stands in, an empty one for a thing on the floor.
func _holder(about: Vector2) -> Rect2:
	for panel: Rect2 in _panels:
		if panel.has_point(about):
			return panel
	return Rect2()


## Whether a panel other than that of the thing lies in the way.
func _is_crossed(from: Vector2, to: Vector2, holder: Rect2) -> bool:
	var start_point: Vector3 = Vector3(from.x, from.y, 0.0)
	var end_point: Vector3 = Vector3(to.x, to.y, 0.0)
	for panel: Rect2 in _panels:
		var box: AABB = AABB(
			Vector3(panel.position.x, panel.position.y, -1.0),
			Vector3(panel.size.x, panel.size.y, 2.0)
		)
		if panel != holder and box.intersects_segment(start_point, end_point) != null:
			return true
	return false


static func _end(from: Vector2, about: Vector2, holder: Rect2) -> Vector2:
	if not holder.has_area() or holder.has_point(from):
		return about
	return _entry(from, about, holder)


## Where the way from outside gets into the panel.
static func _entry(from: Vector2, to: Vector2, panel: Rect2) -> Vector2:
	var way: Vector2 = to - from
	var share: float = 0.0
	for axis: int in 2:
		if from[axis] < panel.position[axis]:
			share = maxf(share, (panel.position[axis] - from[axis]) / way[axis])
		elif from[axis] > panel.end[axis]:
			share = maxf(share, (panel.end[axis] - from[axis]) / way[axis])
	return from + way * share


static func _covered(place: Rect2, parts: PackedVector2Array) -> int:
	var covered: int = 0
	for part: Vector2 in parts:
		if place.has_point(part):
			covered += 1
	return covered
