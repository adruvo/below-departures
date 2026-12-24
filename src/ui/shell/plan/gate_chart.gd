class_name GateChart
extends Control
## The rows and the blocks of the gate plan. A block is pulled with the pointer, lifted and moved
## with keys or pad, or gets the number of a gate while it is meant.

## Why the held flight cannot stand there, "" when it can.
signal warned(why: String)

const LEAST_ROW: float = 46.0
const MOST_ROW: float = 112.0
const WARNING_SECONDS: float = 4.0
const PULL_START: float = 6.0

## Height there is for all rows.
var room: float = 600.0:
	set(value):
		if not is_equal_approx(value, room):
			room = value
			_arrange()

## The hours above the rows. It lies outside, so that it stays when the rows are scrolled.
var axis: ChartAxis = ChartAxis.new()

var _port: Port
var _blocks: Dictionary[int, GateBlock] = {}
var _shut: Dictionary[int, String] = {}
var _digits: GateDigits = GateDigits.new()
var _held: GateBlock
var _is_pulled: bool = false
var _grip: Vector2
var _warned_for: float = 0.0


static func create(port: Port) -> GateChart:
	var chart: GateChart = GateChart.new()
	chart._port = port
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.resized.connect(chart._arrange)
	chart._shut = port.read.gates.shut()
	chart.refresh()
	return chart


## The flights as they stand now. A block that has moved glides to its row.
func refresh() -> void:
	var flights: Array[FlightNow] = _port.read.flights()
	axis.hours = _port.read.gates.hours(flights)
	for flight: FlightNow in flights:
		if flight.gate < 0:
			continue
		if not _blocks.has(flight.index):
			_add_block(flight)
		var block: GateBlock = _blocks[flight.index]
		if block != _held:
			block.gate = flight.gate
			block.queue_redraw()
			block.glide_to(_height_of(block))
	_arrange()


func block_of(flight: int) -> GateBlock:
	return _blocks.get(flight)


func focus_first() -> bool:
	for flight: FlightNow in _port.read.flights():
		var block: GateBlock = block_of(flight.index)
		if block != null and block.is_free():
			UiOverlay.focus(block)
			return true
	return false


func row_height() -> float:
	return clampf(floorf(room / _port.read.gates.count), LEAST_ROW, MOST_ROW)


func row_of(gate: int) -> Rect2:
	return Rect2(0.0, gate * row_height(), size.x, row_height())


func _add_block(flight: FlightNow) -> void:
	var block: GateBlock = GateBlock.create(flight)
	block.gui_input.connect(_on_block_input.bind(block))
	block.mouse_entered.connect(_drop_digits)
	block.focus_exited.connect(_on_focus_left.bind(block))
	add_child(block)
	_blocks[flight.index] = block


func _x_of(seconds: float) -> float:
	return axis.x_of(seconds, size.x)


func _arrange() -> void:
	custom_minimum_size.y = _port.read.gates.count * row_height()
	for index: int in _blocks:
		var block: GateBlock = _blocks[index]
		var start: float = _x_of(block.flight.opens)
		block.size = Vector2(_x_of(block.flight.closes) - start - 2.0, row_height() * 0.72)
		block.position.x = start
		if not (block == _held and _is_pulled):
			block.rest_at(_height_of(block))
	axis.queue_redraw()
	queue_redraw()


## A held block lies a little lower, so that the one below it can be seen.
func _height_of(block: GateBlock) -> float:
	var row: Rect2 = row_of(block.gate)
	var at: float = row.position.y + (row.size.y - block.size.y) * 0.5
	return at + row.size.y * 0.16 if block.is_wrong else at


func _on_block_input(event: InputEvent, block: GateBlock) -> void:
	if event is InputEventMouse:
		_pull(event as InputEventMouse, block)
	elif event.is_action_pressed(&"ui_accept"):
		if block.is_lifted:
			_put_down()
		else:
			_lift(block)
		block.accept_event()
	elif block.is_lifted and event.is_action_pressed(&"ui_cancel"):
		_put_back()
		block.accept_event()
	elif block.is_lifted:
		var is_down: bool = event.is_action_pressed(&"ui_down", true)
		if is_down or event.is_action_pressed(&"ui_up", true):
			_hold_over(block.gate + (1 if is_down else -1))
			block.accept_event()
		elif event.is_action(&"ui_left") or event.is_action(&"ui_right"):
			block.accept_event()


func _pull(event: InputEventMouse, block: GateBlock) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_grip = button.position
			_lift(block)
		elif block == _held:
			_put_down()
	elif event is InputEventMouseMotion and block == _held:
		if not _is_pulled and absf(event.position.y - _grip.y) < PULL_START:
			return
		_is_pulled = true
		var way: float = event.position.y - _grip.y
		var most: float = custom_minimum_size.y - block.size.y
		block.position.y = clampf(block.position.y + way, 0.0, most)
		var middle: float = block.position.y + block.size.y * 0.5
		_hold_over(floori(middle / row_height()))


func _lift(block: GateBlock) -> void:
	_drop_digits()
	if not block.is_free():
		_warn(tr(Orders.words(block.flight.fixed)))
		Audio.play(&"ui_error")
		return
	_held = block
	_is_pulled = false
	block.is_lifted = true
	_warn("")


## The held flight is over another gate now.
func _hold_over(gate: int) -> void:
	var wanted: int = clampi(gate, 0, _port.read.gates.count - 1)
	if wanted == _held.gate:
		return
	_held.gate = wanted
	var choice: GateChoice = _port.read.gates.choice(_held.flight, wanted)
	_held.is_wrong = choice.state > GateChoice.State.FREE
	_warn(_clash(choice) if _held.is_wrong else "")
	if not _is_pulled:
		_held.glide_to(_height_of(_held))
	queue_redraw()


func _put_down() -> void:
	var block: GateBlock = _held
	var gate: int = block.gate
	if block.is_wrong:
		Audio.play(&"ui_error")
		_put_back(true)
		return
	_held = null
	_is_pulled = false
	block.is_lifted = false
	if gate != block.flight.gate:
		_send(block, gate)
	block.glide_to(_height_of(block))
	queue_redraw()


func _put_back(keeps_warning: bool = false) -> void:
	var block: GateBlock = _held
	_held = null
	_is_pulled = false
	block.is_lifted = false
	block.is_wrong = false
	block.gate = block.flight.gate
	if not keeps_warning:
		_warn("")
	block.glide_to(_height_of(block))
	queue_redraw()


func _send(block: GateBlock, gate: int) -> void:
	var choice: GateChoice = _port.read.gates.choice(block.flight, gate)
	var refusal: StringName = _port.orders.move_flight(block.flight.index, gate)
	if refusal.is_empty():
		block.gate = gate
		Audio.play(&"place")
		_warn("")
	else:
		block.gate = block.flight.gate
		Audio.play(&"ui_error")
		_warn(_clash(choice))
	block.glide_to(_height_of(block))


func _clash(choice: GateChoice) -> String:
	return tr("GATE_PLAN_CLASH").format({"gate": choice.gate + 1, "why": choice.words})


func _warn(why: String) -> void:
	_warned_for = 0.0 if why.is_empty() else WARNING_SECONDS
	warned.emit(why)


func _on_focus_left(block: GateBlock) -> void:
	_drop_digits()
	if block == _held and not _is_pulled:
		_put_back()


func _drop_digits() -> void:
	_digits.forget()
	for index: int in _blocks:
		if not _blocks[index].typed.is_empty():
			_blocks[index].typed = ""


func _input(event: InputEvent) -> void:
	var digit: int = GateDigits.digit_of(event)
	if digit == GateDigits.NONE or _meant() == null:
		return
	get_viewport().set_input_as_handled()
	_type(_digits.type(digit, _port.read.gates.count))


## The block below the pointer, or else the one in focus.
func _meant() -> GateBlock:
	var focused: GateBlock = get_viewport().gui_get_focus_owner() as GateBlock
	for index: int in _blocks:
		if _blocks[index].is_hovered():
			return _blocks[index]
	return focused


func _type(gate: int) -> void:
	var block: GateBlock = _meant()
	if block == null:
		return
	block.typed = _digits.text()
	if gate < 0:
		return
	if _held != null:
		_put_back()
	if gate != block.flight.gate:
		_send(block, gate)


func _process(delta: float) -> void:
	if _digits.is_waiting():
		_type(_digits.advance(delta))
	if _warned_for > 0.0 and _held == null:
		_warned_for -= delta
		if _warned_for <= 0.0:
			warned.emit("")


func _draw() -> void:
	var number: Font = get_theme_font(&"font", &"TagCode")
	var small: Font = get_theme_font(&"font", &"PaperSmall")
	for gate: int in _port.read.gates.count:
		var row: Rect2 = row_of(gate).grow_individual(0.0, -3.0, 0.0, -3.0)
		if _held != null and _held.gate == gate:
			draw_style_box(MaterialStyles.box(Tokens.CHOSEN_ROW, 6), row)
		elif gate % 2 == 0:
			draw_style_box(MaterialStyles.box(Color(Tokens.PAPER_LINE, 0.32), 6), row)
		var ink: Color = Tokens.INK_SOFT if _shut.has(gate) else Tokens.INK
		var font_size: int = 38 if row.size.y > 60.0 else 27
		var at: Vector2 = Vector2(0.0, row.get_center().y + font_size * 0.36)
		draw_string(
			number,
			at,
			str(gate + 1),
			HORIZONTAL_ALIGNMENT_CENTER,
			ChartAxis.LEFT - 22.0,
			font_size,
			ink
		)
	for seconds: float in axis.hours:
		var x: float = _x_of(seconds)
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), Tokens.PAPER_LINE, 2.0)
	for gate: int in _shut:
		var middle: float = row_of(gate).get_center().y + 7.0
		draw_string(
			small,
			Vector2(ChartAxis.LEFT + 16.0, middle),
			_shut[gate],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			Tokens.TEXT_SMALL,
			Tokens.INK_SOFT
		)
	_draw_possible()


## A flight whose gate the tower names later may come to any of these: a line around each.
func _draw_possible() -> void:
	var font: Font = get_theme_font(&"font", &"TagCode")
	for flight: FlightNow in _port.read.flights():
		if flight.gate >= 0 or flight.first_gate < 0:
			continue
		for gate: int in range(flight.first_gate, flight.last_gate + 1):
			var row: Rect2 = row_of(gate)
			var start: float = _x_of(flight.opens)
			var height: float = row.size.y * 0.72
			var place: Rect2 = Rect2(
				start,
				row.position.y + (row.size.y - height) * 0.5,
				_x_of(flight.closes) - start - 2.0,
				height
			)
			PlanLine.draw_dashed_box(self, place, Tokens.INK_SOFT)
			var at: Vector2 = Vector2(place.position.x, place.get_center().y + 8.0)
			draw_string(
				font,
				at,
				"%s?" % flight.id,
				HORIZONTAL_ALIGNMENT_CENTER,
				place.size.x,
				GateBlock.TIGHT_FONT,
				Tokens.INK_SOFT
			)
