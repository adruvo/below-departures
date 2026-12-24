@tool
class_name FocusRing
extends StyleBox
## White with dark on both sides, so that it is seen on paper, on the case and over the hall.

const DARK: float = 3.0
const LIGHT: float = 4.0

@export var radius: int = 9
## Space between the control and the ring.
@export var gap: float = 0.0


static func create(new_radius: int, new_gap: float = 0.0) -> FocusRing:
	var ring: FocusRing = FocusRing.new()
	ring.radius = new_radius
	ring.gap = new_gap
	return ring


func _draw(item: RID, rect: Rect2) -> void:
	_line(item, rect.grow(gap + DARK + LIGHT + 2.0), radius + 9, Tokens.GO_INK, 3.0)
	_line(item, rect.grow(gap + DARK + LIGHT), radius + 7, Color.WHITE, LIGHT + 1.0)
	_line(item, rect.grow(gap + DARK), radius + 3, Tokens.GO_INK, DARK)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(gap + DARK + LIGHT + 3.0)


func _line(item: RID, rect: Rect2, corner: int, color: Color, width: float) -> void:
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = color
	line.set_border_width_all(int(width))
	line.set_corner_radius_all(corner + int(gap))
	line.anti_aliasing_size = 1.0
	line.draw(item, rect)
