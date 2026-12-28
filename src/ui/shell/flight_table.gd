class_name FlightTable
extends PanelContainer
## The whole departures board on flaps, under the rail. One opens it to look something up; a press
## on a line flies to the gate of that flight.

const WIDTH: float = 1240.0
const HEAD: float = 34.0
const GAP: int = 4

var _port: Port
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _lines: Dictionary[int, FlightLine] = {}
var _until_refresh: float = 0.0
var _digits: GateDigits = GateDigits.new()
## Flight under the pointer or the focus, -1 for none.
var _meant: int = -1


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"CasePanel"
	var column: VBoxContainer = Ui.column(self, GAP)
	var head: Control = Control.new()
	head.custom_minimum_size = Vector2(WIDTH - 32.0, HEAD)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	for title: String in FlightLine.COLUMNS:
		var label: Label = Ui.label(head, title, &"CaseNote")
		label.position.x = FlightLine.COLUMNS[title]
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	_rows = Ui.column(_scroll, GAP)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visible = false
	port.read.changed.connect(_on_changed)


## As high as its lines, but never higher than `room`.
func open(room: float) -> void:
	visible = true
	_fill()
	fit(room)
	Audio.play(&"flap_board")
	if InputHints.device == InputGlyphs.Device.GAMEPAD and _rows.get_child_count() > 0:
		var first: Control = _rows.get_child(0)
		UiOverlay.focus(first)


func fit(room: float) -> void:
	var needed: float = _rows.get_child_count() * (FlightLine.HEIGHT + GAP)
	_scroll.custom_minimum_size.y = minf(needed, room - HEAD - 28.0)
	reset_size()


func close() -> void:
	if not visible:
		return
	visible = false
	_mean(-1)


## The next to leave is the first line. Those that have left are still there, below all others.
static func in_order(flights: Array[FlightNow]) -> Array[FlightNow]:
	var is_gone: Callable = func(flight: FlightNow) -> bool:
		return flight.phase == FlightNow.Phase.GONE
	var order: Array[FlightNow] = flights.filter(
		func(flight: FlightNow) -> bool: return not is_gone.call(flight)
	)
	order.append_array(flights.filter(is_gone))
	return order


func line_of(flight: int) -> FlightLine:
	return _lines.get(flight)


## Before the keys of the game, which would open the menu.
func _shortcut_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel") and not UiOverlay.covers(self):
		get_viewport().set_input_as_handled()
		close()


## A number with the pointer on a line is a gate. While the board is open none takes a part.
func _input(event: InputEvent) -> void:
	var digit: int = GateDigits.digit_of(event)
	if digit == GateDigits.NONE or not is_visible_in_tree() or UiOverlay.covers(self):
		return
	get_viewport().set_input_as_handled()
	if _meant >= 0:
		_send(_digits.type(digit, _port.read.gates.numbered))


func _send(gate: int) -> void:
	if gate < 0 or _meant < 0:
		return
	var refusal: StringName = _port.orders.move_flight(_meant, gate)
	if refusal.is_empty():
		Audio.play(&"rule")
	else:
		Audio.play(&"ui_error")
		_port.hand.answered.emit(tr(Orders.words(refusal)), true)


func _mean(flight: int) -> void:
	_meant = flight
	_digits.forget()
	_port.stage.flight_pointed.emit(flight)


func _process(delta: float) -> void:
	if _digits.is_waiting():
		_send(_digits.advance(delta))
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = FlightRail.REFRESH_SECONDS
	for flight: int in _lines:
		_lines[flight].refresh()


func _on_changed(what: StringName) -> void:
	if visible and what == AirportReader.FLIGHTS:
		_fill()


func _fill() -> void:
	var flights: Array[FlightNow] = in_order(_port.read.flights())
	for place: int in flights.size():
		var flight: FlightNow = flights[place]
		if not _lines.has(flight.index):
			_add_line(flight)
		if _lines[flight.index].get_index() != place:
			_rows.move_child(_lines[flight.index], place)
		_lines[flight.index].refresh()
	for index: int in _lines.keys():
		if not flights.has(_lines[index].flight):
			_lines[index].queue_free()
			_lines.erase(index)


func _add_line(flight: FlightNow) -> void:
	var line: FlightLine = FlightLine.create(_port.read, flight)
	line.pressed.connect(_port.stage.flight_wanted.emit.bind(flight.index))
	for entered: Signal in [line.mouse_entered, line.focus_entered]:
		entered.connect(_mean.bind(flight.index))
	for left: Signal in [line.mouse_exited, line.focus_exited]:
		left.connect(_mean.bind(-1))
	_rows.add_child(line)
	_lines[flight.index] = line
