@tool
class_name Surface
extends StyleBox
## A sheet, a tile or a case: a box with corners and a shadow whose colour runs a little from the
## top to the bottom, so that it looks like a thing with light on it.

const CORNER_STEPS: int = 4

@export var box: StyleBoxFlat
@export var top: Color
@export var bottom: Color
## The run keeps this far away from the edge of the box, which is smooth.
@export var inset: float = 1.0


static func create(
	new_box: StyleBoxFlat, new_top: Color, new_bottom: Color, margins: Vector2 = Vector2.ZERO
) -> Surface:
	var surface: Surface = Surface.new()
	surface.box = new_box
	surface.top = new_top
	surface.bottom = new_bottom
	surface.box.bg_color = new_top.lerp(new_bottom, 0.5)
	surface.content_margin_left = margins.x
	surface.content_margin_right = margins.x
	surface.content_margin_top = margins.y
	surface.content_margin_bottom = margins.y
	return surface


func _draw(item: RID, rect: Rect2) -> void:
	box.draw(item, rect)
	var border: Rect2 = rect.grow_individual(
		-box.border_width_left,
		-box.border_width_top,
		-box.border_width_right,
		-box.border_width_bottom
	)
	var face: Rect2 = border.grow(-inset)
	if face.size.x <= 0.0 or face.size.y <= 0.0:
		return
	var corners: PackedVector2Array = _outline(face)
	var colors: PackedColorArray = PackedColorArray()
	for corner: Vector2 in corners:
		var share: float = clampf((corner.y - face.position.y) / face.size.y, 0.0, 1.0)
		colors.append(top.lerp(bottom, share))
	RenderingServer.canvas_item_add_polygon(item, corners, colors)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(box.shadow_size + box.shadow_offset.length())


func _outline(face: Rect2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var radii: Array[float] = [
		box.corner_radius_bottom_right,
		box.corner_radius_bottom_left,
		box.corner_radius_top_left,
		box.corner_radius_top_right
	]
	var ends: Array[Vector2] = [
		face.end,
		Vector2(face.position.x, face.end.y),
		face.position,
		Vector2(face.end.x, face.position.y)
	]
	var most: float = minf(face.size.x, face.size.y) * 0.5
	for index: int in 4:
		var radius: float = clampf(radii[index] - inset, 0.0, most)
		var inward: Vector2 = -Vector2(1.0, 1.0).rotated(index * PI * 0.5).round()
		var middle: Vector2 = ends[index] + inward * radius
		if radius < 1.0:
			points.append(ends[index])
			continue
		for step: int in CORNER_STEPS + 1:
			var angle: float = (index + float(step) / CORNER_STEPS) * PI * 0.5
			points.append(middle + Vector2.from_angle(angle) * radius)
	return points
