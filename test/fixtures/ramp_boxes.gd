class_name RampBoxes
extends RefCounted
## Boxes around everything that moves on the apron, to see whether two of them ever touch. A box is
## the middle and half the size on the ground, a heading, and from which height to which.


class Box:
	var name: String
	var middle: Vector2
	var half: Vector2
	var heading: float
	var from: float
	var to: float


## Per model: from and to along the plane, from and to across it, from and to in height.
const BODIES: Dictionary[String, Array] = {
	"plane_jumbo":
	[
		[-3.0, 3.9, -1.0, 1.0, 0.7, 3.3],
		[3.9, 4.5, -0.42, 0.42, 1.2, 2.1],
		[-3.9, -3.0, -0.8, 0.8, 1.3, 3.2],
		[-4.8, -3.9, -0.4, 0.4, 2.0, 4.6],
		[-0.9, 1.1, 1.14, 1.86, 0.5, 1.22],
		[-0.9, 1.1, -1.86, -1.14, 0.5, 1.22],
		[-0.55, 2.7, 0.9, 1.9, 1.05, 1.6],
		[-0.55, 2.7, -1.9, -0.9, 1.05, 1.6],
		[-1.06, 1.05, 1.9, 2.93, 1.3, 1.8],
		[-1.06, 1.05, -2.93, -1.9, 1.3, 1.8],
		[-4.7, -3.3, -1.75, 1.75, 2.6, 3.0],
	],
	"plane_jet":
	[
		[-2.7, 3.55, -0.85, 0.85, 0.6, 2.4],
		[3.55, 4.0, -0.4, 0.4, 0.9, 1.7],
		[-3.4, -2.7, -0.6, 0.6, 0.95, 2.4],
		[-4.2, -3.4, -0.4, 0.4, 1.4, 3.6],
		[-0.5, 0.95, 1.14, 1.86, 0.3, 1.1],
		[-0.5, 0.95, -1.86, -1.14, 0.3, 1.1],
		[-0.38, 1.9, 0.8, 1.9, 0.9, 1.3],
		[-0.38, 1.9, -1.9, -0.8, 0.9, 1.3],
		[-0.98, 0.82, 1.9, 2.93, 1.0, 1.75],
		[-0.98, 0.82, -2.93, -1.9, 1.0, 1.75],
	],
	"plane_prop":
	[
		[-3.3, 3.1, -0.7, 0.7, 0.4, 2.0],
		[-0.6, 1.3, 0.62, 1.88, 1.2, 2.5],
		[-0.6, 1.3, -1.88, -0.62, 1.2, 2.5],
		[-0.8, 0.8, -2.95, 2.95, 1.9, 2.3],
	],
}
const HEIGHTS: PackedFloat32Array = [1.16, 1.4, 1.18, 1.87, 0.9]
## Of the train: where each part is along it, and half its length.
const TRAIN: Array[Vector2] = [
	Vector2(2.27, 0.47), Vector2(0.95, 0.6), Vector2(-0.55, 0.6), Vector2(-2.05, 0.6)
]


static func of_plane(course: PlaneCourse, now: float) -> Array[Box]:
	var boxes: Array[Box] = []
	var pose: Transform3D = course.pose(now)
	var ahead: Vector2 = Vector2(pose.basis.x.x, pose.basis.x.z).normalized()
	var up: float = pose.origin.y - RampPlaces.LEVEL
	for numbers: Array in BODIES[course.model]:
		var body: PackedFloat32Array = PackedFloat32Array(numbers)
		var box: Box = Box.new()
		var along: float = (body[0] + body[1]) * 0.5
		var across: float = (body[2] + body[3]) * 0.5
		box.name = "plane %d at stand %d" % [course.flight, course.stand]
		box.middle = (
			Vector2(pose.origin.x, pose.origin.z) + ahead * along + ahead.orthogonal() * across
		)
		box.half = Vector2(body[1] - body[0], body[3] - body[2]) * 0.5
		box.heading = ahead.angle()
		box.from = up + body[4]
		box.to = up + body[5]
		boxes.append(box)
	return boxes


static func of_trip(trip: RampTrip, now: float) -> Array[Box]:
	var half: Vector2 = RampTrip.HALF[trip.kind]
	var name: String = (
		"%s %d (%s)"
		% [
			RampTrip.Kind.keys()[trip.kind],
			trip.course.flight if trip.course != null else 0,
			RampTrip.Part.keys()[trip.part(now)]
		]
	)
	if trip.kind != RampTrip.Kind.TRAIN:
		return [_box(name, trip.pose(now), half, HEIGHTS[trip.kind])]
	var parts: Array[Box] = []
	for part: Vector2 in TRAIN:
		parts.append(_box(name, trip.pose(now, part.x, 0.35), Vector2(part.y, half.y), 1.16))
	return parts


static func touch(a: Box, b: Box) -> bool:
	if a.to <= b.from or b.to <= a.from:
		return false
	var apart: Vector2 = b.middle - a.middle
	if apart.length() > a.half.length() + b.half.length():
		return false
	for axis: Vector2 in [
		Vector2.from_angle(a.heading),
		Vector2.from_angle(a.heading).orthogonal(),
		Vector2.from_angle(b.heading),
		Vector2.from_angle(b.heading).orthogonal()
	]:
		if absf(apart.dot(axis)) > _reach(a, axis) + _reach(b, axis) - 0.01:
			return false
	return true


static func _box(name: String, pose: Vector3, half: Vector2, height: float) -> Box:
	var box: Box = Box.new()
	box.name = name
	box.middle = Vector2(pose.x, pose.y)
	box.half = half
	box.heading = -pose.z
	box.from = 0.0
	box.to = height
	return box


static func _reach(box: Box, axis: Vector2) -> float:
	var ahead: Vector2 = Vector2.from_angle(box.heading)
	return absf(ahead.dot(axis)) * box.half.x + absf(ahead.orthogonal().dot(axis)) * box.half.y
