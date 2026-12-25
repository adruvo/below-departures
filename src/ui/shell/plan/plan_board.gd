class_name PlanBoard
extends Clipboard
## The clipboard of the night: the flights of tomorrow, as high as they need it. A flight gets
## another gate from the slip beside its line, by a number while the pointer is on the line, or by
## being put down on a gate in the hall.

signal changed_size

const GAP_AFTER_HEAD: float = 34.0
## So many lines come into the list in one frame. All at once stopped the game for a moment.
const LINES_AT_ONCE: int = 6

## How high it may be.
var room: float = 900.0:
	set(value):
		if value != room:
			room = value
			_fit_lines()

var chooser: GateChooser = GateChooser.new()
var carry: FlightCarry = FlightCarry.new()

var _port: Port
var _columns: PlanColumns = PlanColumns.new()
var _digits: GateDigits = GateDigits.new()
var _title: Label
var _plan: Button
var _fold: Button
## The sign for the news while the board is folded and too narrow for words.
var _sign: Button
var _news: NewsSlip = NewsSlip.new()
var _news_height: float = 0.0
var _body: VBoxContainer
var _head: Control
var _scroll: ScrollContainer = ScrollContainer.new()
var _rows: VBoxContainer
var _lines: Dictionary[int, PlanLine] = {}
## Lines from here on are not to be seen yet.
var _shown: int = 0
## The line below the pointer or in focus.
var _meant: PlanLine


func _init(port: Port) -> void:
	super(8)
	_port = port
	var head: HBoxContainer = Ui.row(page, 10)
	_title = Ui.label(head, "BOARD_TOMORROW", &"PaperHeading")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plan = Ui.button(head, "GATE_PLAN", &"PlainButton", _port.open.bind(&"gate_plan"))
	_plan.icon = Ui.icon("gate_plan")
	_plan.add_theme_constant_override("icon_max_width", 24)
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		_plan.add_theme_color_override("icon_%s_color" % state, Tokens.INK)
	_sign = Ui.tool(head, "warning", "", toggle_fold)
	_sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_fold = Ui.tool(head, "fold", "BOARD_FOLD", toggle_fold)
	page.add_child(_news)
	_news.place_wanted.connect(_port.stage.place_wanted.emit)
	# Its words wrap, so how high it is comes out only when it knows how wide it is.
	_news.minimum_size_changed.connect(_fit_again, CONNECT_DEFERRED)
	_body = Ui.column(page, 0)
	_head = Control.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.custom_minimum_size.y = GAP_AFTER_HEAD
	_head.draw.connect(_draw_titles)
	_body.add_child(_head)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_body.add_child(_scroll)
	_rows = Ui.column(_scroll, 0)
	chooser.set_up(_port)
	chooser.chosen.connect(send)
	carry.set_up(_port)
	_port.read.changed.connect(_on_changed)
	_port.hand.changed.connect(_fill)
	set_folded(Settings.data.board_folded)
	_on_changed(AirportReader.WORRIES)


## Over a board of the Model Room there is no tomorrow.
func rename(title: String) -> void:
	_title.text = title


func toggle_fold() -> void:
	set_folded(not is_folded())
	Settings.set_board(is_folded(), Settings.data.board_wide)


func set_folded(is_away: bool) -> void:
	_body.visible = not is_away
	_plan.visible = not is_away and not _is_narrow()
	_fold.icon = Ui.icon("unfold" if is_away else "fold")
	_fold.tooltip_text = "BOARD_UNFOLD" if is_away else "BOARD_FOLD"
	chooser.close()
	_fill()


func is_folded() -> bool:
	return not _body.visible


func fold_button() -> Button:
	return _fold


func plan_button() -> Button:
	return _plan


func news() -> NewsSlip:
	return _news


func news_sign() -> Button:
	return _sign


func line_of(flight: int) -> PlanLine:
	return _lines.get(flight)


## For keyboard and pad: the first flight that can go somewhere else.
func focus_first() -> bool:
	if is_folded():
		set_folded(false)
	_show_lines(_rows.get_child_count())
	for line: PlanLine in _rows.get_children():
		if line.flight.fixed.is_empty():
			UiOverlay.focus(line)
			return true
	return false


## Another gate for a flight. What stands in the way is said at the pointer.
func send(flight: FlightNow, gate: int) -> void:
	if flight.gate == gate:
		return
	var choice: GateChoice = _port.read.gates.choice(flight, gate)
	var refusal: StringName = _port.orders.move_flight(flight.index, gate)
	if refusal.is_empty():
		Audio.play(&"place")
		return
	Audio.play(&"ui_error")
	var words: String = choice.words
	if not flight.fixed.is_empty():
		words = tr(Orders.words(flight.fixed)) if flight.fixed != &"unknown" else words
	_port.hand.answered.emit(tr("GATE_PLAN_CLASH").format({"gate": gate + 1, "why": words}), true)


func _is_narrow() -> bool:
	return not _port.hand.is_empty()


func _on_changed(what: StringName) -> void:
	if what == AirportReader.FLIGHTS:
		_fill()
	elif what == AirportReader.WORRIES:
		var worry: WorryNow = _port.read.worries.worst
		var is_news: bool = worry != null and worry.kind != WorryNow.Kind.FAULT
		_news.show_worry(worry if is_news and not _port.read.clock.is_day else null)
		_fill()
		changed_size.emit()


func _fill() -> void:
	if not is_inside_tree() or not visible:
		return
	var flights: Array[FlightNow] = _port.read.flights()
	_columns.fit(flights, self, _is_narrow())
	_plan.visible = not is_folded() and not _is_narrow()
	_news.visible = _news.has_news() and not _is_narrow() and not is_folded()
	_sign.visible = _news.has_news() and is_folded()
	_sign.tooltip_text = _news.text()
	if _is_narrow():
		chooser.close()
	for place: int in flights.size():
		var flight: FlightNow = flights[place]
		if not _lines.has(flight.index):
			_add_line(flight)
		if _lines[flight.index].get_index() != place:
			_rows.move_child(_lines[flight.index], place)
	for index: int in _lines.keys():
		if not flights.has(_lines[index].flight):
			_lines[index].queue_free()
			_rows.remove_child(_lines[index])
			_lines.erase(index)
	_show_lines(maxi(_shown, LINES_AT_ONCE))
	_fit_lines()


## The list has its full height from the start, so nothing moves while the rest comes.
func _show_lines(count: int) -> void:
	_shown = mini(count, _rows.get_child_count())
	for place: int in _rows.get_child_count():
		(_rows.get_child(place) as PlanLine).visible = place < _shown


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _port != null:
		if is_visible_in_tree():
			_on_changed(AirportReader.WORRIES)
			_fill()
		else:
			_shown = 0
			chooser.close()
			_digits.forget()


func _add_line(flight: FlightNow) -> void:
	var line: PlanLine = PlanLine.create(flight, _columns)
	line.pressed.connect(_on_pressed.bind(line))
	line.pulled.connect(_on_pulled.bind(line))
	line.dropped.connect(_on_dropped)
	for entered: Signal in [line.mouse_entered, line.focus_entered]:
		entered.connect(_mean.bind(line))
	for left: Signal in [line.mouse_exited, line.focus_exited]:
		left.connect(_mean.bind(null))
	_rows.add_child(line)
	_lines[flight.index] = line


## Lines are as high as in a printed list, a little lower when there are many, and only then the
## list is longer than its board.
func _fit_lines() -> void:
	if _rows == null or _lines.is_empty():
		return
	_scroll.custom_minimum_size = Vector2.ZERO
	_news.set_short(false)
	var fewest: float = PlanLine.LEAST_HEIGHT * mini(_lines.size(), 3)
	_news.set_short(get_combined_minimum_size().y + fewest > room)
	var around: float = get_combined_minimum_size().y
	var there: float = maxf(room - around, PlanLine.LEAST_HEIGHT * 3.0)
	var height: float = clampf(
		floorf(there / _lines.size()), PlanLine.LEAST_HEIGHT, PlanLine.HEIGHT
	)
	for index: int in _lines:
		_lines[index].fit(height)
	var wanted: float = height * _lines.size()
	var bar: float = 14.0 if wanted > there else 0.0
	_scroll.custom_minimum_size = Vector2(_columns.total + bar, minf(wanted, there))
	_head.queue_redraw()
	reset_size()
	changed_size.emit()


func _fit_again() -> void:
	var height: float = _news.get_combined_minimum_size().y
	if height != _news_height:
		_news_height = height
		_fit_lines()


func _draw_titles() -> void:
	var font: Font = get_theme_font(&"font", &"PaperTiny")
	for column: int in PlanColumns.TITLES.size():
		if not _columns.has(column):
			continue
		var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
		if column == PlanColumns.HALL:
			align = HORIZONTAL_ALIGNMENT_RIGHT
		elif column == PlanColumns.GATE:
			align = HORIZONTAL_ALIGNMENT_CENTER
		_head.draw_string(
			font,
			Vector2(_columns.starts[column], 20.0),
			tr(PlanColumns.TITLES[column]),
			align,
			_columns.widths[column],
			Tokens.TEXT_TINY,
			Tokens.INK_SOFT
		)
	var end: Vector2 = Vector2(_columns.total, GAP_AFTER_HEAD - 1.0)
	_head.draw_line(Vector2(0.0, end.y), end, Tokens.PAPER_LINE, 2.0)


func _mean(line: PlanLine) -> void:
	if _digits.is_waiting() and _meant != null:
		_meant.typed = ""
		_digits.forget()
	_meant = line
	_port.stage.flight_pointed.emit(line.flight.index if line != null else -1)


func _on_pressed(line: PlanLine) -> void:
	if line.is_pulled():
		return
	if not line.flight.fixed.is_empty():
		_port.hand.answered.emit(line.get_tooltip(), true)
		Audio.play(&"ui_error")
		return
	chooser.toggle(line.flight)
	changed_size.emit()


func _on_pulled(at: Vector2, line: PlanLine) -> void:
	chooser.close()
	carry.move_to(line.flight, at)


func _on_dropped() -> void:
	var flight: FlightNow = carry.flight
	var gate: int = carry.let_go()
	if gate >= 0:
		send(flight, gate)


## Before anything else: a number with the pointer on a line is a gate and not a part.
func _input(event: InputEvent) -> void:
	var digit: int = GateDigits.digit_of(event)
	if digit == GateDigits.NONE or not is_visible_in_tree() or not _port.hand.is_empty():
		return
	# A page over the hall takes the focus away from everything below it.
	if _fold.get_focus_mode_with_override() == Control.FOCUS_NONE or _flight_meant() == null:
		return
	get_viewport().set_input_as_handled()
	_type(_digits.type(digit, _port.read.gates.count))


func _process(delta: float) -> void:
	if _shown < _rows.get_child_count() and is_visible_in_tree():
		_show_lines(_shown + LINES_AT_ONCE)
	if _digits.is_waiting():
		_type(_digits.advance(delta))


func _flight_meant() -> FlightNow:
	if chooser.visible:
		return chooser.flight
	return _meant.flight if is_instance_valid(_meant) else null


func _type(gate: int) -> void:
	var flight: FlightNow = _flight_meant()
	if flight == null:
		return
	var line: PlanLine = line_of(flight.index)
	if line != null:
		line.typed = _digits.text()
	if gate >= 0:
		chooser.close()
		send(flight, gate)
