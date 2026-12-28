class_name PlanLine
extends Button
## A flight of tomorrow: when it leaves, where to, from which hall to which gate. A press opens the
## choice of gates; pulled off the sheet it can be put down on a gate in the hall.

## It was pulled, and the pointer is here. Then the same with every move, and once let go.
signal pulled(at: Vector2)
signal dropped

const HEIGHT: float = 52.0
const LEAST_HEIGHT: float = Tokens.TARGET
const PULL_START: float = 8.0
const BOX: float = 40.0
const SIGN: float = 22.0

var flight: FlightNow
## What is being typed for it.
var typed: String = "":
	set(value):
		if value != typed:
			typed = value
			queue_redraw()

var _columns: PlanColumns
var _pressed_at: Vector2 = Vector2.INF
var _is_pulled: bool = false
## What it was drawn from.
var _written: int = 0
var _box: StyleBoxFlat
var _dashed: StyleBoxFlat


static func create(new_flight: FlightNow, columns: PlanColumns) -> PlanLine:
	var line: PlanLine = PlanLine.new()
	line.flight = new_flight
	line._columns = columns
	line.theme_type_variation = &"RowButton"
	line._box = MaterialStyles.box(Color(1.0, 1.0, 1.0, 0.45), 6)
	line._box.set_border_width_all(2)
	line._box.border_color = Tokens.INK
	line._dashed = MaterialStyles.box(Tokens.PAPER_LOW, 6)
	return line


## Drawing a line takes a fifth of a millisecond, so it is done when something on it is new.
func fit(height: float) -> void:
	custom_minimum_size = Vector2(_columns.total, height)
	var written: int = hash([height, _columns.starts, _columns.widths, flight.stamp, gate_text()])
	if written == _written:
		return
	_written = written
	accessibility_name = (
		"%s %s %s %s" % [flight.id, flight.closes_text, flight.where(), gate_text()]
	)
	queue_redraw()


func is_pulled() -> bool:
	return _is_pulled


func gate_text() -> String:
	return typed + "_" if not typed.is_empty() else flight.gate_text()


func _get_tooltip(_at_position: Vector2) -> String:
	if not flight.fixed.is_empty():
		var is_unknown: bool = flight.fixed == &"unknown"
		return tr("BOARD_STAND_UNKNOWN" if is_unknown else Orders.words(flight.fixed))
	var key: String = "BOARD_LINE_TIP_HOME" if flight.is_homeward() else "BOARD_LINE_TIP"
	return tr(key).format({"to": flight.to, "hall": flight.halls})


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_pressed_at = button.position
			_is_pulled = false
		elif _is_pulled:
			dropped.emit()
			_pressed_at = Vector2.INF
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null or _pressed_at == Vector2.INF or not flight.fixed.is_empty():
		return
	if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		return
	if motion.position.distance_to(_pressed_at) > PULL_START:
		_is_pulled = true
	if _is_pulled:
		pulled.emit(position_in_shell(motion.position))


func position_in_shell(at: Vector2) -> Vector2:
	return get_global_transform() * at


func _draw() -> void:
	var middle: float = roundf(size.y * 0.5)
	var mono: Font = get_theme_font(&"font", &"PaperNumber")
	var baseline: float = middle + 8.0
	if _columns.has(PlanColumns.TIME):
		_write(mono, PlanColumns.TIME, baseline, flight.closes_text)
	FlightBadge.draw(
		self, Rect2(_columns.starts[PlanColumns.PLATE], middle - 15.0, _plate_width(), 30.0), flight
	)
	if _columns.has(PlanColumns.TO):
		_draw_destination(baseline)
	elif flight.has_fault:
		_draw_sign(_columns.starts[PlanColumns.HALL] - SIGN + 4.0)
	_write(mono, PlanColumns.HALL, baseline, flight.halls, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_gate(middle)


func _plate_width() -> float:
	return maxf(FlightBadge.width_of(self, flight, 21) + 16.0, 72.0)


func _draw_destination(baseline: float) -> void:
	var start: float = _columns.starts[PlanColumns.TO]
	var width: float = _columns.widths[PlanColumns.TO]
	if flight.has_fault:
		width -= PlanColumns.SIGN
		_draw_sign(start + width + 4.0)
	var line: TextLine = TextLine.new()
	line.add_string(flight.where(), get_theme_font(&"font", &"PaperSmall"), Tokens.TEXT)
	line.width = width
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(get_canvas_item(), Vector2(start, baseline - line.get_line_ascent()), Tokens.INK)


## Its bags do not get to its gate the way the machine is now.
func _draw_sign(x: float) -> void:
	var place: Rect2 = Rect2(x, (size.y - SIGN) * 0.5, SIGN, SIGN)
	draw_texture_rect(Ui.icon("warning"), place, false)


func _draw_gate(middle: float) -> void:
	var start: float = _columns.starts[PlanColumns.GATE]
	var width: float = _columns.widths[PlanColumns.GATE]
	var height: float = minf(BOX, size.y - 8.0)
	var place: Rect2 = Rect2(start, roundf(middle - height * 0.5), width, height)
	var is_open: bool = flight.fixed.is_empty()
	if is_open:
		draw_style_box(_box, place)
	elif flight.gate >= 0:
		draw_style_box(_dashed, place)
	else:
		draw_dashed_box(self, place)
	var font: Font = get_theme_font(&"font", &"PaperNumber")
	var ink: Color = Tokens.INK if flight.gate >= 0 else Tokens.INK_SOFT
	var text: String = gate_text()
	var font_size: int = 26 if text.length() < 3 else Tokens.TEXT_SMALL
	var at: Vector2 = Vector2(start, roundf(middle + font_size * 0.36))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, ink)


static func draw_dashed_box(on: Control, place: Rect2, color: Color = Tokens.PAPER_LINE) -> void:
	var inner: Rect2 = place.grow(-1.0)
	var corners: PackedVector2Array = [
		inner.position,
		Vector2(inner.end.x, inner.position.y),
		inner.end,
		Vector2(inner.position.x, inner.end.y)
	]
	for index: int in 4:
		on.draw_dashed_line(corners[index], corners[(index + 1) % 4], color, 2.0, 6.0)


func _write(
	font: Font,
	column: int,
	baseline: float,
	text: String,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	var at: Vector2 = Vector2(_columns.starts[column], baseline)
	draw_string(font, at, text, align, _columns.widths[column], Tokens.TEXT, Tokens.INK)
