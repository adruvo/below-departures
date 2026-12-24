class_name FloatingSigns
extends RefCounted
## Gives every floating sign a place where it covers no other sign, does not lie under a panel and
## is not cut by the edge of the picture. Alarms choose first, rules last.

## Signs keep this far from the edge of the picture.
const EDGE: float = 6.0

## Panels over the picture.
var panels: Array[Rect2] = []

## All that decides where the signs go, from the last time.
var _arranged_for: int = 0
## Whether signs still slide to their places.
var _is_sliding: bool = false


## `groups` are lists of signs, the most important ones first.
func follow(camera: Camera3D, distance: float, groups: Array[Array], delta: float) -> void:
	# Nothing moves while the same signs of the same size are shown.
	var room: Vector2 = camera.get_viewport().get_visible_rect().size
	var sizes: PackedVector2Array = PackedVector2Array()
	for group: Array in groups:
		if _comes_and_goes(group):
			for sign: FloatingSign in group:
				sizes.append(sign.extent)
	var wanted: int = [camera.global_transform, distance, room, panels, groups, sizes].hash()
	if wanted != _arranged_for:
		_arranged_for = wanted
		arrange(camera, distance, groups)
		_is_sliding = true
	var is_sliding: bool = false
	for group: Array in groups:
		if not _is_sliding and not _comes_and_goes(group):
			continue
		for sign: FloatingSign in group:
			is_sliding = sign.face(camera, distance, delta) or is_sliding
	_is_sliding = is_sliding


func _comes_and_goes(group: Array) -> bool:
	if group.is_empty():
		return false
	var first: FloatingSign = group[0]
	return first.comes_and_goes


## The part that the sign at a point of the screen stands for. Alarms are asked first.
func cell_at(at: Vector2, camera: Camera3D, distance: float, groups: Array[Array]) -> Vector2i:
	var sign: FloatingSign = sign_at(at, camera, distance, groups)
	return FloatingSign.NOTHING if sign == null else sign.stands_for


## The sign at a point of the screen that stands for a part, null where there is none.
func sign_at(at: Vector2, camera: Camera3D, distance: float, groups: Array[Array]) -> FloatingSign:
	for group: Array in groups:
		for sign: FloatingSign in group:
			var is_there: bool = sign.visible and sign.stands_for != FloatingSign.NOTHING
			if is_there and sign.shown_box(camera, distance).has_point(at):
				return sign
	return null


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
			sign.make_room(shifts[index])
