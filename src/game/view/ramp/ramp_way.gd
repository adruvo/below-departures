class_name RampWay
extends RefCounted
## A way off the road: straight pieces and bends one after the other, each as length and radius
## (0 is straight, a positive radius bends to the left, seen from above).

var length: float = 0.0
var _starts: Array[Vector3] = []
var _pieces: Array[Vector2] = []


## `start` is x, z and heading.
static func from(start: Vector3, pieces: Array[Vector2]) -> RampWay:
	var way: RampWay = RampWay.new()
	var here: Vector3 = start
	for piece: Vector2 in pieces:
		way._starts.append(here)
		way._pieces.append(piece)
		way.length += absf(piece.x)
		here = _along(here, piece.y, piece.x)
	return way


func pose(gone: float) -> Vector3:
	var left: float = clampf(gone, 0.0, length)
	for index: int in _pieces.size():
		var piece: Vector2 = _pieces[index]
		if left <= absf(piece.x) or index == _pieces.size() - 1:
			return _along(_starts[index], piece.y, minf(left, absf(piece.x)) * signf(piece.x))
		left -= absf(piece.x)
	return Vector3.ZERO


## A negative way is driven backwards.
static func _along(start: Vector3, radius: float, way: float) -> Vector3:
	var ahead: Vector2 = Vector2(cos(start.z), -sin(start.z))
	if is_zero_approx(radius):
		return Vector3(start.x + ahead.x * way, start.y + ahead.y * way, start.z)
	var side: Vector2 = Vector2(-sin(start.z), -cos(start.z)) * radius
	var turned: float = way / radius
	var middle: Vector2 = Vector2(start.x, start.y) + side
	var spoke: Vector2 = -side.rotated(-turned)
	return Vector3(middle.x + spoke.x, middle.y + spoke.y, start.z + turned)
