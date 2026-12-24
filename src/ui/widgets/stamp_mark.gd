class_name StampMark
extends Control
## The print of a rubber stamp: a frame and a word, turned a little. It turns inside its own
## drawing, so that it may stand in any container.

const PADDING: Vector2 = Vector2(18.0, 8.0)
const FRAME: float = 5.0
const TILT: float = -7.0
const PRESS_SECONDS: float = 0.09
const PRESS_SCALE: float = 1.25

var _text: String = ""
var _ink: Color
var _font_size: int
var _press: float = 1.0:
	set(value):
		_press = value
		queue_redraw()


static func create(text: String, ink: Color, font_size: int = 40) -> StampMark:
	var mark: StampMark = StampMark.new()
	mark._text = text
	mark._ink = ink
	mark._font_size = font_size
	mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.accessibility_name = text
	return mark


func _ready() -> void:
	var frame: Vector2 = _frame_size()
	var turned: Rect2 = Transform2D(deg_to_rad(TILT), Vector2.ZERO) * Rect2(-frame * 0.5, frame)
	custom_minimum_size = turned.size.ceil()


## Comes down on the paper.
func press() -> void:
	if Juice.reduced_motion:
		Juice.fade_in(self, Tokens.CALM_TIME)
		return
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "_press", 1.0, PRESS_SECONDS).from(PRESS_SCALE)
	tween.tween_property(self, "self_modulate", Color.WHITE, 0.2).from(Color(0.92, 0.92, 0.92))


func _frame_size() -> Vector2:
	var font: Font = get_theme_font(&"font", &"StampText")
	var width: float = font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
	return Vector2(width, _font_size) + PADDING * 2.0


func _draw() -> void:
	var font: Font = get_theme_font(&"font", &"StampText")
	var frame: StyleBoxFlat = MaterialStyles.box(Color.TRANSPARENT, 10)
	frame.draw_center = false
	frame.border_color = Color(_ink, 0.88)
	frame.set_border_width_all(int(FRAME))
	var place: Rect2 = Rect2(-_frame_size() * 0.5, _frame_size())
	draw_set_transform(size * 0.5, deg_to_rad(TILT), Vector2.ONE * _press)
	draw_style_box(frame, place)
	var rise: float = (font.get_ascent(_font_size) - font.get_descent(_font_size)) * 0.5
	draw_string(
		font,
		Vector2(place.position.x + PADDING.x, rise),
		_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		_font_size,
		Color(_ink, 0.88)
	)
