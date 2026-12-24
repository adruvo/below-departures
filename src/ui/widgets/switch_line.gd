class_name SwitchLine
extends Button
## A switch on paper with its words behind it. On it is dark and has a tick, not only another side.

const TRACK: Vector2 = Vector2(54.0, 30.0)
const KNOB: float = 24.0


static func create(words: String, is_on: bool) -> SwitchLine:
	var line: SwitchLine = SwitchLine.new()
	line.toggle_mode = true
	line.set_pressed_no_signal(is_on)
	line.theme_type_variation = &"SwitchButton"
	line.text = words
	line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.custom_minimum_size.y = Tokens.TARGET
	return line


## The words before the switch, for a column of them at the right.
func turn_round() -> void:
	theme_type_variation = &"SwitchRight"
	alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _draw() -> void:
	var left: float = size.x - TRACK.x if alignment == HORIZONTAL_ALIGNMENT_RIGHT else 0.0
	var place: Rect2 = Rect2(Vector2(left, (size.y - TRACK.y) * 0.5), TRACK)
	draw_style_box(MaterialStyles.box(Tokens.INK if button_pressed else Color("b9a98a"), 15), place)
	var x: float = place.end.x - KNOB - 3.0 if button_pressed else place.position.x + 3.0
	var knob: Rect2 = Rect2(x, place.position.y + 3.0, KNOB, KNOB)
	draw_circle(knob.get_center(), KNOB * 0.5, Tokens.PAPER_KEY, true, -1.0, true)
	if button_pressed:
		draw_texture_rect(Ui.icon("check"), knob.grow(-4.0), false, Tokens.INK)
