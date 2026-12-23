class_name FloatingSigns
extends RefCounted
## Gives every floating sign a place where it covers no other sign, does not lie under a panel and
## is not cut by the edge of the picture. Alarms choose first, rules last.

const LOOK_SECONDS: float = 0.15
## Signs keep this far from the edge of the picture.
const EDGE: float = 6.0

## Panels over the picture.
var panels: Array[Rect2] = []

var _until_look: float = 0.0
var _seen_from: Transform3D


## `groups` are lists of signs, the most important ones first.
func follow(camera: Camera3D, distance: float, groups: Array[Array], delta: float) -> void:
	_until_look -= delta
	if camera.global_transform != _seen_from or _until_look <= 0.0:
		_seen_from = camera.global_transform
		_until_look = LOOK_SECONDS
		arrange(camera, distance, groups)
	for group: Array in groups:
		for sign: FloatingSign in group:
			sign.face(camera, distance, delta)


## The part that the sign at a point of the screen stands for. Alarms are asked first.
func cell_at(at: Vector2, camera: Camera3D, distance: float, groups: Array[Array]) -> Vector2i:
	for group: Array in groups:
		for sign: FloatingSign in group:
			var is_there: bool = sign.visible and sign.stands_for != FloatingSign.NOTHING
			if is_there and sign.shown_box(camera, distance).has_point(at):
				return sign.stands_for
	return FloatingSign.NOTHING


func arrange(camera: Camera3D, distance: float, groups: Array[Array]) -> void:
	var picture: Rect2 = camera.get_viewport().get_visible_rect().grow(-EDGE)
	var layout: SignLayout = SignLayout.new(picture, panels)
	for group: Array in groups:
		var boxes: Array[Rect2] = []
		for sign: FloatingSign in group:
			boxes.append(sign.box(camera, distance))
		var shifts: PackedVector2Array = layout.place(boxes)
		for index: int in group.size():
			var sign: FloatingSign = group[index]
			sign.make_room(shifts[index], camera, distance)
