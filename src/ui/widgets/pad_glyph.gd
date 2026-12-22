class_name PadGlyph
extends Control
## Draws the button of a controller the way it looks on the controller in the player's hands.
## All shapes are drawn here, there are no pictures from the makers of controllers.

const SIDE: float = 40.0
const WIDE: float = 58.0
const LINE: float = 3.0
const FACE: Color = Palette.SURFACE_RAISED
const RIM: Color = Palette.OUTLINE_BRIGHT
const INK: Color = Palette.TEXT
const FACE_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
const FACE_LETTERS: PackedStringArray = ["A", "B", "X", "Y"]
const FACE_WAYS: Array[Vector2] = [Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT, Vector2.UP]
const PAD_WAYS: Dictionary[JoyButton, Vector2] = {
	JOY_BUTTON_DPAD_UP: Vector2.UP,
	JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2.LEFT,
	JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT,
}

var _event: InputEvent
var _family: InputGlyphs.Family
var _size: float = 1.0


## `height` in pixels of the canvas.
static func create(event: InputEvent, family: InputGlyphs.Family, height: float = SIDE) -> PadGlyph:
	var glyph: PadGlyph = PadGlyph.new()
	glyph._event = event
	glyph._family = family
	glyph._size = height / SIDE
	var is_wide: bool = InputGlyphs.is_shoulder(event)
	glyph.custom_minimum_size = Vector2(WIDE if is_wide else SIDE, SIDE) * glyph._size
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return glyph


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _size)
	var middle: Vector2 = Vector2.ONE * SIDE * 0.5
	if InputGlyphs.is_shoulder(_event):
		_draw_shoulder()
	elif _event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = _event
		_draw_stick(middle, InputGlyphs.stick_name(motion), InputGlyphs.stick_way(motion))
	elif _event is InputEventJoypadButton:
		var button: JoyButton = (_event as InputEventJoypadButton).button_index
		if FACE_BUTTONS.has(button):
			_draw_face(middle, FACE_BUTTONS.find(button))
		elif PAD_WAYS.has(button):
			_draw_cross(middle, PAD_WAYS[button])
		elif button == JOY_BUTTON_START or button == JOY_BUTTON_BACK:
			_draw_menu(middle, button == JOY_BUTTON_START)
		elif button == JOY_BUTTON_LEFT_STICK or button == JOY_BUTTON_RIGHT_STICK:
			var letter: String = "L" if button == JOY_BUTTON_LEFT_STICK else "R"
			_draw_stick(middle, letter, Vector2.ZERO)


func _draw_face(middle: Vector2, index: int) -> void:
	if _family == InputGlyphs.Family.GENERIC:
		# Four buttons, the right one is filled.
		for other: int in FACE_WAYS.size():
			var at: Vector2 = middle + FACE_WAYS[other] * 12.0
			draw_circle(at, 6.5, INK if other == index else FACE, true, -1.0, true)
			draw_circle(at, 6.5, INK if other == index else RIM, false, 2.0, true)
		return
	_draw_disc(middle, 18.0)
	if _family == InputGlyphs.Family.PLAYSTATION:
		_draw_shape(middle, index)
	else:
		_write(middle, FACE_LETTERS[index], 25)


## Cross, circle, square, triangle.
func _draw_shape(middle: Vector2, index: int) -> void:
	var r: float = 8.0
	match index:
		0:
			draw_line(middle - Vector2(r, r), middle + Vector2(r, r), INK, LINE, true)
			draw_line(middle + Vector2(-r, r), middle + Vector2(r, -r), INK, LINE, true)
		1:
			draw_circle(middle, 9.0, INK, false, LINE, true)
		2:
			draw_rect(Rect2(middle - Vector2(r, r), Vector2(r, r) * 2.0), INK, false, LINE)
		3:
			var corners: PackedVector2Array = PackedVector2Array(
				[
					middle + Vector2(0.0, -10.0),
					middle + Vector2(10.0, 7.0),
					middle + Vector2(-10.0, 7.0),
					middle + Vector2(0.0, -10.0)
				]
			)
			draw_polyline(corners, INK, LINE, true)


func _draw_shoulder() -> void:
	var name: String = InputGlyphs.shoulder_name(_event, _family)
	var is_trigger: bool = _event is InputEventJoypadMotion
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = FACE
	style.border_color = RIM
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	# A trigger is round on top, a bumper is flat.
	style.corner_radius_top_left = 17 if is_trigger else 9
	style.corner_radius_top_right = 17 if is_trigger else 9
	var top: float = 2.0 if is_trigger else 6.0
	draw_style_box(style, Rect2(1.0, top, WIDE - 2.0, SIDE - top - 3.0))
	_write(Vector2(WIDE * 0.5, (SIDE + top) * 0.5 - 1.0), name, 24)


func _draw_stick(middle: Vector2, letter: String, way: Vector2) -> void:
	_draw_disc(middle, 18.0)
	draw_circle(middle, 11.5, RIM, false, 2.0, true)
	_write(middle, letter, 18)
	if way == Vector2.ZERO:
		return
	var tip: Vector2 = middle + way * 20.0
	var side: Vector2 = way.orthogonal() * 7.0
	draw_colored_polygon(
		PackedVector2Array([tip, tip - way * 8.0 + side, tip - way * 8.0 - side]), INK
	)


func _draw_cross(middle: Vector2, way: Vector2) -> void:
	var arm: Vector2 = Vector2(12.0, 12.0)
	for other: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_rect(Rect2(middle + other * 12.0 - arm * 0.5, arm), INK if other == way else RIM)


func _draw_menu(middle: Vector2, is_start: bool) -> void:
	_draw_disc(middle, 16.0)
	if is_start:
		for row: int in 3:
			var y: float = (row - 1) * 5.5
			draw_line(middle + Vector2(-7.5, y), middle + Vector2(7.5, y), INK, 2.5)
	else:
		draw_rect(Rect2(middle + Vector2(-8.0, -7.0), Vector2(10.0, 9.0)), INK, false, 2.0)
		draw_rect(Rect2(middle + Vector2(-2.0, -2.0), Vector2(10.0, 9.0)), INK, true)


func _draw_disc(middle: Vector2, radius: float) -> void:
	draw_circle(middle, radius, FACE, true, -1.0, true)
	draw_circle(middle, radius, RIM, false, 2.0, true)


func _write(middle: Vector2, text: String, font_size: int) -> void:
	var font: Font = get_theme_font(&"font", &"PlateLabel")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var rise: float = (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(
		font,
		middle + Vector2(-width * 0.5, rise),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		INK
	)
