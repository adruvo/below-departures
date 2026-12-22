class_name Walker
extends RefCounted
## One figure of a crowd: where it is, where it looks and how it bobs along. The picture is an
## instance of a MultiMesh, the owner copies `pose` there.

const SPEED: float = 1.5
const HOP: float = 0.05
const SWAY: float = 0.06

var look: int
var instance: int
var at: Vector2
var facing: float = 0.0
## Seconds left to stand around.
var rest: float = 0.0
var way: PackedVector2Array = PackedVector2Array()

var _stride: float = 0.0


static func create(new_look: int, new_instance: int, start: Vector2) -> Walker:
	var walker: Walker = Walker.new()
	walker.look = new_look
	walker.instance = new_instance
	walker.at = start
	return walker


## One frame towards `goal`. Returns true when the figure is there.
func go(goal: Vector2, seconds: float) -> bool:
	var left: Vector2 = goal - at
	var step: float = minf(left.length(), SPEED * seconds)
	if step <= 0.001:
		_stride = 0.0
		return left.length() < 0.05
	at += left.normalized() * step
	turn(-left.angle(), seconds)
	_stride += step * 7.0
	return false


## Goes on along `way`. Returns true at its end.
func follow(seconds: float) -> bool:
	if way.is_empty():
		_stride = 0.0
		return true
	if go(way[0], seconds):
		way.remove_at(0)
	return way.is_empty()


func turn(angle: float, seconds: float) -> void:
	facing = lerp_angle(facing, angle, minf(seconds * 8.0, 1.0))


func pose(level: float) -> Transform3D:
	var hop: float = absf(sin(_stride)) * HOP
	var basis: Basis = Basis(Vector3.UP, facing) * Basis(Vector3.RIGHT, sin(_stride) * SWAY)
	return Transform3D(basis, Vector3(at.x, level + hop, at.y))
