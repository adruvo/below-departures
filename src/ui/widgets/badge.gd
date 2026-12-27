class_name Badge
extends Control
## A small number at the corner of a round button. Nothing while it is 0.

const RADIUS: float = 10.0
const LETTERS: int = 14

var count: int = 0:
	set(value):
		if value != count:
			count = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	if count == 0:
		return
	var middle: Vector2 = Vector2(size.x - RADIUS * 0.6, RADIUS * 0.6)
	draw_circle(middle, RADIUS, Tokens.GO, true, -1.0, true)
	var font: Font = get_theme_font(&"font", &"CaseStrong")
	var text: String = str(count)
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
	var at: Vector2 = middle + Vector2(-wide * 0.5, LETTERS * 0.36)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, Tokens.GO_INK)
