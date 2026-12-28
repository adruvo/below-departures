class_name FlightTag
extends BaseButton
## A luggage tag for one flight, hanging from the rail: its colour, symbol and code, the gate, and
## how full the plane is. In its last two minutes it counts down. It is only drawn again when
## something on it is another thing.

const WIDTH: float = 130.0
const HEAD: float = 40.0
const FOOT: float = 33.0
const STRAP: Rect2 = Rect2(55.0, -9.0, 20.0, 16.0)
const SYMBOL: float = 24.0
const PLANE: float = 19.0
## Where the gate begins, right of the plane.
const GATE_LEFT: float = 29.0
## From this many seconds on the time counts more than the share.
const LAST_SECONDS: float = 120.0
const CODE_SIZE: int = 25
## The number that is asked for most: its figures are 12 pixels high at 1920x1080 and 80 percent.
const FOOT_SIZE: int = 23

var flight: FlightNow

var _reader: AirportReader
var _stamp: int = -1
var _right: String = ""
var _head: StyleBoxFlat
var _foot: StyleBoxFlat
var _filled: StyleBoxFlat
var _frame: StyleBoxFlat


static func create(reader: AirportReader, new_flight: FlightNow) -> FlightTag:
	var tag: FlightTag = FlightTag.new()
	tag._reader = reader
	tag.flight = new_flight
	tag.custom_minimum_size = Vector2(WIDTH, HEAD + FOOT)
	tag.size = tag.custom_minimum_size
	tag.focus_mode = Control.FOCUS_NONE
	tag._head = MaterialStyles.box(new_flight.color, 0)
	tag._foot = MaterialStyles.box(Tokens.PAPER, 0)
	tag._filled = MaterialStyles.box(Tokens.LOADED, 0)
	for box: StyleBoxFlat in [tag._foot, tag._filled]:
		box.corner_radius_bottom_left = Tokens.RADIUS_TAG
		box.corner_radius_bottom_right = Tokens.RADIUS_TAG
	tag._foot.shadow_color = Tokens.SHADOW
	tag._foot.shadow_size = 6
	tag._foot.shadow_offset = Vector2(0.0, 3.0)
	tag._frame = MaterialStyles.box(Color.TRANSPARENT, Tokens.RADIUS_TAG)
	tag._frame.draw_center = false
	tag._frame.border_color = Tokens.ALARM
	tag._frame.set_border_width_all(4)
	tag.mouse_entered.connect(tag.queue_redraw)
	tag.mouse_exited.connect(tag.queue_redraw)
	tag.refresh()
	return tag


## Asked several times a second.
func refresh() -> void:
	var right: String = _words()
	if right == _right and flight.stamp == _stamp:
		return
	_right = right
	_stamp = flight.stamp
	accessibility_name = "%s %s, %s" % [flight.id, flight.gate_text(), right]
	queue_redraw()


## What stands at the right of the foot: how full, how long still, or when it opens.
func words() -> String:
	return _right


func pill_text() -> String:
	return "-%d" % flight.at_risk() if flight.at_risk() > 0 else ""


func _words() -> String:
	if flight.phase < FlightNow.Phase.OPEN:
		return flight.opens_text
	var left: float = _reader.seconds_to(flight)
	if left < LAST_SECONDS:
		var seconds: int = ceili(left)
		return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]
	return "%d%%" % floori(flight.share() * 100.0)


func _get_tooltip(_at_position: Vector2) -> String:
	return tr("BOARD_ROW_TIP_HOME" if flight.is_homeward() else "BOARD_ROW_TIP").format(
		{"to": flight.to, "hall": flight.halls, "loaded": flight.loaded, "planned": flight.planned}
	)


func _draw() -> void:
	draw_rect(STRAP, Tokens.CASE_EDGE)
	draw_style_box(_foot, Rect2(0.0, 0.0, WIDTH, HEAD + FOOT))
	draw_style_box(_head, Rect2(0.0, 0.0, WIDTH, HEAD))
	draw_rect(Rect2(STRAP.position.x, 0.0, STRAP.size.x, STRAP.end.y), Tokens.CASE_EDGE)
	if is_hovered():
		draw_rect(Rect2(0.0, 0.0, WIDTH, HEAD), Color(1.0, 1.0, 1.0, 0.16))
	_draw_code()
	_draw_foot()
	if flight.is_in_trouble():
		draw_style_box(_frame, Rect2(Vector2.ZERO, size).grow(1.0))
	if flight.at_risk() > 0:
		_draw_pill()


func _draw_code() -> void:
	var font: Font = get_theme_font(&"font", &"TagCode")
	var code: String = String(flight.id)
	var width: float = font.get_string_size(code, HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE).x
	var x: float = (WIDTH - SYMBOL - 7.0 - width) * 0.5
	var place: Rect2 = Rect2(x, 9.0, SYMBOL, SYMBOL)
	draw_texture_rect(Symbols.of(flight.symbol), place, false, flight.ink)
	var at: Vector2 = Vector2(x + SYMBOL + 7.0, 30.0)
	draw_string(font, at, code, HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE, flight.ink)


func _draw_foot() -> void:
	var filled: float = roundf(WIDTH * minf(flight.share(), 1.0))
	if filled > 0.0:
		_filled.corner_radius_bottom_right = Tokens.RADIUS_TAG if filled >= WIDTH - 8.0 else 0
		draw_style_box(_filled, Rect2(0.0, HEAD, filled, FOOT))
	var is_waiting: bool = flight.phase < FlightNow.Phase.OPEN
	var ink: Color = Tokens.INK_SOFT if is_waiting else Tokens.INK
	var font: Font = get_theme_font(&"font", &"TagFoot")
	var line: float = HEAD + 25.0
	var gate: String = flight.gate_text()
	var x: float = 7.0
	# Several gates and a time leave no room for the plane.
	if _width_of(font, gate) + _width_of(font, _right) < WIDTH - GATE_LEFT - 17.0:
		var icon: Texture2D = Ui.icon("home" if flight.is_homeward() else "plane")
		draw_texture_rect(icon, Rect2(x, HEAD + 7.0, PLANE, PLANE), false, ink)
		x = GATE_LEFT
	draw_string(font, Vector2(x, line), gate, HORIZONTAL_ALIGNMENT_LEFT, -1, FOOT_SIZE, ink)
	draw_string(
		font, Vector2(0.0, line), _right, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 7.0, FOOT_SIZE, ink
	)


static func _width_of(font: Font, text: String) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FOOT_SIZE).x


func _draw_pill() -> void:
	var font: Font = get_theme_font(&"font", &"TagCode")
	var text: String = pill_text()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18.0
	var place: Rect2 = Rect2(WIDTH + 9.0 - width, size.y - 14.0, width, 27.0)
	draw_style_box(MaterialStyles.box(Tokens.ALARM, 13), place)
	var at: Vector2 = place.position + Vector2(9.0, 20.0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
