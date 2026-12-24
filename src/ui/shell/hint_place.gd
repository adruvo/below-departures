class_name HintPlace
extends RefCounted
## Finds where a note can lie: near the thing it is about, but not on it, not on a panel, and all
## of it in the picture.

const NEAR: Vector2 = Vector2(110.0, 96.0)
const STEP: float = 24.0
const FAR: Vector2 = Vector2(240.0, 190.0)
## Right below, left below, right above, left above.
const WAYS: Array[Vector2] = [
	Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)
]


## The upper left corner, `otherwise` when there is no room near by.
static func beside(
	about: Vector2, size: Vector2, picture: Rect2, panels: Array[Rect2], otherwise: Vector2
) -> Vector2:
	for away: Vector2 in [NEAR, FAR]:
		for way: Vector2 in WAYS:
			var corner: Vector2 = about + away * way
			if way.x < 0.0:
				corner.x -= size.x
			if way.y < 0.0:
				corner.y -= size.y
			if is_free(Rect2(corner, size), picture, panels):
				return corner
	return otherwise


## Any free place, low and in the middle first.
static func anywhere(size: Vector2, picture: Rect2, panels: Array[Rect2]) -> Vector2:
	var most: Vector2 = picture.end - size
	var middle: float = (picture.position.x + most.x) * 0.5
	var height: float = most.y
	while height >= picture.position.y:
		for x: float in [middle, picture.position.x, most.x]:
			if is_free(Rect2(Vector2(x, height), size), picture, panels):
				return Vector2(x, height)
		height -= STEP
	return Vector2(middle, most.y)


static func is_free(place: Rect2, picture: Rect2, panels: Array[Rect2]) -> bool:
	if not picture.encloses(place):
		return false
	return not panels.any(func(panel: Rect2) -> bool: return panel.intersects(place))
