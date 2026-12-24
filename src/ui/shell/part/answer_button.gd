class_name AnswerButton
extends Button
## One answer to the question of a rule. A flight is its plate, everything else is words. Chosen
## ones have a dark frame with a light line in it and a tick, so nobody needs the colour for it.

const SIZE: Vector2 = Vector2(96.0, 50.0)
const FONT_SIZE: int = 24
const TICK: float = 20.0

var option: RuleOption
## The number that chooses it, "" when it has none now.
var digit: String = "":
	set(value):
		if value != digit:
			digit = value
			queue_redraw()


static func create(new_option: RuleOption, is_chosen: bool, width: float = SIZE.x) -> AnswerButton:
	var button: AnswerButton = AnswerButton.new()
	button.option = new_option
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(width, SIZE.y)
	button.accessibility_name = new_option.text
	button.set_pressed_no_signal(is_chosen)
	if new_option.flight != null:
		button.theme_type_variation = &"TagButton"
		button.tooltip_text = new_option.flight.to
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	else:
		button.theme_type_variation = &"PlainButton"
		button.text = new_option.text
	return button


func _draw() -> void:
	if option.flight != null:
		_draw_flight()
	if not digit.is_empty():
		var font: Font = get_theme_font(&"font", &"PaperTiny")
		var ink: Color = option.flight.ink if option.flight != null else Tokens.INK_SOFT
		var at: Vector2 = Vector2(6.0, 18.0)
		draw_string(font, at, digit, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.TEXT_TINY, ink)


func _draw_flight() -> void:
	var place: Rect2 = Rect2(Vector2.ZERO, size)
	if button_pressed:
		draw_style_box(MaterialStyles.box(Tokens.INK, 10), place.grow(5.0))
		draw_style_box(MaterialStyles.box(Tokens.PAPER_HIGH, 8), place.grow(2.0))
	var face: StyleBoxFlat = MaterialStyles.box(option.flight.color, 6)
	if is_hovered():
		face.bg_color = option.flight.color.lightened(0.14)
	draw_style_box(face, place)
	FlightBadge.draw_code(self, place, option.flight, FONT_SIZE, true)
	if button_pressed:
		var corner: Rect2 = Rect2(size.x - TICK * 0.62, -TICK * 0.38, TICK, TICK)
		draw_circle(corner.get_center(), TICK * 0.62, Tokens.INK, true, -1.0, true)
		draw_texture_rect(Ui.icon("check"), corner.grow(-3.0), false, Tokens.PAPER_HIGH)
