extends GdUnitTestSuite

## The clipboard of the night and the gate plan: what they say, and every way to another gate.

## By then many airlines fly.
const MANY_DAYS: int = 10

var _airport: Airport
var _port: Port
var _board: PlanBoard
var _answers: Array[String] = []


func before() -> void:
	Settings.use_path(create_temp_dir("plan").path_join("settings.cfg"))


func before_test() -> void:
	Settings.set_language("en")
	Settings.set_board(false, false)
	_answers.clear()
	_open("puddleton")


func after_test() -> void:
	Settings.set_language("en")


func _open(id: String, days: int = 0) -> void:
	_airport = Airport.open(id, 5)
	for day: int in days:
		BotPlayer.prepare(_airport)
		_airport.order({"do": "open_day"})
		while _airport.is_day():
			_airport.run(400)
	_port = Port.new(_airport)
	_port.hand.answered.connect(
		func(text: String, is_bad: bool) -> void:
			if is_bad:
				_answers.append(text)
	)
	_board = auto_free(PlanBoard.new(_port))
	add_child(_board)
	_board.add_sibling(_board.chooser)
	_board.add_sibling(_board.carry)
	auto_free(_board.chooser)
	auto_free(_board.carry)
	_port.read.look_at_all()


func _flight(index: int) -> FlightNow:
	return _port.read.board.flight_of(index)


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_every_flight_of_tomorrow_has_a_line() -> void:
	assert_object(_board.line_of(0)).is_not_null()
	assert_object(_board.line_of(1)).is_not_null()
	assert_object(_board.line_of(2)).is_null()
	assert_str(_board.line_of(0).gate_text()).is_equal("1")


func test_the_board_stays_folded_when_the_player_folded_it() -> void:
	_board.fold_button().pressed.emit()
	assert_bool(_board.is_folded()).is_true()
	var next: PlanBoard = auto_free(PlanBoard.new(_port))
	add_child(next)
	auto_free(next.chooser)
	auto_free(next.carry)
	assert_bool(next.is_folded()).is_true()
	next.toggle_fold()
	assert_bool(Settings.data.board_folded).is_false()


func test_a_hand_that_builds_leaves_only_hall_and_gate() -> void:
	var wide: float = _board.get_combined_minimum_size().x
	_port.hand.hold(Hand.PART, "belt")
	assert_float(_board.get_combined_minimum_size().x).is_less(wide * 0.75)
	assert_bool(_board.plan_button().visible).is_false()
	_port.hand.hold(Hand.NOTHING, "")
	assert_float(_board.get_combined_minimum_size().x).is_equal(wide)


func test_the_slip_beside_a_line_offers_the_gates() -> void:
	_board.line_of(0).pressed.emit()
	assert_object(_board.chooser.flight).is_same(_flight(0))
	assert_bool(_board.chooser.gate_button(2).disabled).is_false()
	_board.chooser.gate_button(2).pressed.emit()
	assert_bool(_board.chooser.visible).is_false()
	_port.read.look_at_all()
	assert_int(_flight(0).gate).is_equal(2)
	assert_str(_board.line_of(0).gate_text()).is_equal("3")


func test_a_number_is_the_gate_of_the_flight_below_the_pointer() -> void:
	_key(KEY_3)
	assert_int(_flight(0).gate).is_equal(0)
	_board.line_of(0).mouse_entered.emit()
	_key(KEY_3)
	_port.read.look_at_all()
	assert_int(_flight(0).gate).is_equal(2)
	# With a part in the hand the numbers belong to the parts.
	_port.hand.hold(Hand.PART, "belt")
	_key(KEY_1)
	_port.read.look_at_all()
	assert_int(_flight(0).gate).is_equal(2)


func test_a_gate_that_cannot_be_had_says_why() -> void:
	var other: int = _flight(1).gate
	var choice: GateChoice = _port.read.gates.choice(_flight(0), other)
	assert_int(choice.state).is_equal(GateChoice.State.TAKEN)
	assert_str(choice.words).contains(String(_flight(1).id)).not_contains("{")
	_board.send(_flight(0), other)
	assert_array(_answers).has_size(1)
	assert_str(_answers[0]).contains(choice.words)
	assert_int(_flight(0).gate).is_equal(0)


func test_a_flight_is_put_down_on_a_gate_in_the_hall() -> void:
	_port.stage.carried_to.connect(
		func(_index: int, at: Vector2) -> void: _port.stage.gate_there = 2 if at.x > 500.0 else -1
	)
	var line: PlanLine = _board.line_of(0)
	line.pulled.emit(Vector2(300.0, 300.0))
	assert_bool(_board.carry.visible).is_true()
	line.dropped.emit()
	assert_int(_flight(0).gate).is_equal(0)
	line.pulled.emit(Vector2(900.0, 300.0))
	line.dropped.emit()
	_port.read.look_at_all()
	assert_bool(_board.carry.visible).is_false()
	assert_int(_flight(0).gate).is_equal(2)


func test_two_digits_where_there_are_many_gates() -> void:
	var digits: GateDigits = GateDigits.new()
	assert_int(digits.type(3, 4)).is_equal(2)
	assert_int(digits.type(7, 4)).is_equal(GateDigits.NONE)
	assert_int(digits.type(1, 16)).is_equal(GateDigits.NONE)
	assert_bool(digits.is_waiting()).is_true()
	assert_int(digits.type(2, 16)).is_equal(11)
	assert_int(digits.type(1, 16)).is_equal(GateDigits.NONE)
	assert_int(digits.type(9, 16)).is_equal(8)
	assert_int(digits.type(1, 16)).is_equal(GateDigits.NONE)
	assert_int(digits.advance(0.1)).is_equal(GateDigits.NONE)
	assert_int(digits.advance(GateDigits.WAIT)).is_equal(0)
	assert_int(digits.type(0, 16)).is_equal(GateDigits.NONE)


func test_the_lines_shrink_before_the_list_is_scrolled() -> void:
	_open("meridian", 0)
	_board.room = 900.0
	assert_float(_board.get_combined_minimum_size().y).is_less_equal(900.0)
	_board.room = 480.0
	# The news knows its height a frame later.
	for frame: int in 2:
		await get_tree().process_frame
	assert_float(_board.get_combined_minimum_size().y).is_less_equal(480.0)


## Words that wrap say how high they are only when they know how wide they may be.
func test_long_news_leaves_the_rest_of_the_board_to_the_flights() -> void:
	_open("puddleton", MANY_DAYS)
	_board.room = 560.0
	var worry: WorryNow = WorryNow.new()
	worry.title = "Fog: every plane from 11:24 leaves 30 minutes later"
	worry.detail = "The bags come down on time all the same. Give them a rack to wait in."
	_board.news().show_worry(worry)
	_board._fit_lines()
	for frame: int in 4:
		await get_tree().process_frame
	var above: float = _board.get_combined_minimum_size().y - _board._scroll.custom_minimum_size.y
	var wanted: float = PlanLine.LEAST_HEIGHT * _port.read.flights().size()
	assert_float(_board._scroll.size.y).is_greater_equal(minf(wanted, 560.0 - above) - 1.0)
	assert_float(_board.size.y).is_less_equal(561.0)


func test_a_long_list_comes_a_few_lines_a_frame() -> void:
	_open("puddleton", MANY_DAYS)
	var lines: Array[Node] = _board._rows.get_children()
	assert_int(lines.size()).is_greater(PlanBoard.LINES_AT_ONCE)
	var seen: Callable = func(line: PlanLine) -> bool: return line.visible
	assert_int(lines.filter(seen).size()).is_equal(PlanBoard.LINES_AT_ONCE)
	for frame: int in ceili(float(lines.size()) / PlanBoard.LINES_AT_ONCE) + 1:
		await get_tree().process_frame
	assert_int(lines.filter(seen).size()).is_equal(lines.size())


func test_the_gates_a_flight_may_get_fit_into_their_box() -> void:
	_open("fogmoor")
	var columns: PlanColumns = PlanColumns.new()
	var unknown: Array[FlightNow] = _port.read.flights().filter(
		func(one: FlightNow) -> bool: return one.gate < 0
	)
	var flight: FlightNow = unknown[0]
	columns.fit([flight] as Array[FlightNow], _board, false)
	var font: Font = _board.get_theme_font(&"font", &"PaperNumber")
	var text: float = PlanColumns._width(font, flight.gate_text(), Tokens.TEXT_SMALL)
	assert_float(columns.widths[PlanColumns.GATE]).is_greater_equal(text + 8.0)


func test_trouble_is_on_the_list_the_night_before() -> void:
	var incident: Dictionary = {}
	for days: int in range(4, 16):
		_open("puddleton", days)
		# Somebody who asks has a card, not a line on the board.
		for one: Dictionary in _airport.sim.incidents():
			if not one.has("choices"):
				incident = one
		if not incident.is_empty():
			break
	assert_str(_board.news().text()).is_equal(TroubleText.sentence(_airport, incident))
	assert_bool(_board.news_sign().visible).is_false()
	# A folded board is too narrow for words: a sign says that there are some, and what they are.
	_board.set_folded(true)
	assert_bool(_board.news().is_visible_in_tree()).is_false()
	assert_bool(_board.news_sign().is_visible_in_tree()).is_true()
	assert_str(_board.news_sign().tooltip_text).is_equal(_board.news().text())
	_board.news_sign().pressed.emit()
	assert_bool(_board.news().is_visible_in_tree()).is_true()


func test_a_gate_the_tower_names_later_cannot_be_chosen() -> void:
	_open("fogmoor")
	var unknown: Array[FlightNow] = _port.read.flights().filter(
		func(flight: FlightNow) -> bool: return flight.gate < 0
	)
	assert_array(unknown).is_not_empty()
	_board.line_of(unknown[0].index).pressed.emit()
	assert_bool(_board.chooser.visible).is_false()
	assert_array(_answers).is_equal([tr("BOARD_STAND_UNKNOWN")])


func _plan() -> GatePlan:
	var page: GatePlan = auto_free(GatePlan.create(_port))
	page.size = Vector2(1920.0, 1080.0)
	add_child(page)
	return page


func _press(on: Control, action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	on.gui_input.emit(event)


func test_the_plan_shows_when_a_flight_is_at_its_gate() -> void:
	var page: GatePlan = _plan()
	await await_idle_frame()
	await await_idle_frame()
	var first: GateBlock = page.chart.block_of(0)
	var second: GateBlock = page.chart.block_of(1)
	assert_bool(_flight(0).opens < _flight(1).opens).is_equal(first.position.x < second.position.x)
	assert_float(first.size.x).is_greater(40.0)
	assert_bool(page.chart.row_of(0).encloses(Rect2(first.position, first.size))).is_true()


func test_a_flight_is_lifted_and_moved_with_keys() -> void:
	var page: GatePlan = _plan()
	var block: GateBlock = page.chart.block_of(0)
	_press(block, &"ui_accept")
	assert_bool(block.is_lifted).is_true()
	while block.gate != _flight(1).gate:
		_press(block, &"ui_down")
	assert_bool(block.is_wrong).is_true()
	assert_str(page.warning()).contains(String(_flight(1).id))
	_press(block, &"ui_accept")
	assert_int(block.gate).is_equal(0)
	assert_int(_flight(0).gate).is_equal(0)
	_press(block, &"ui_accept")
	while block.gate != 2:
		_press(block, &"ui_down")
	assert_bool(block.is_wrong).is_false()
	assert_str(page.warning()).is_empty()
	_press(block, &"ui_accept")
	_port.read.look_at_all()
	assert_int(_flight(0).gate).is_equal(2)


func test_a_lifted_flight_goes_back_with_escape() -> void:
	var page: GatePlan = _plan()
	var block: GateBlock = page.chart.block_of(0)
	_press(block, &"ui_accept")
	_press(block, &"ui_down")
	_press(block, &"ui_cancel")
	assert_int(block.gate).is_equal(0)
	assert_bool(block.is_lifted).is_false()


func test_a_number_moves_the_flight_in_focus() -> void:
	var page: GatePlan = _plan()
	page.chart.block_of(0).grab_focus()
	_key(KEY_3)
	_port.read.look_at_all()
	assert_int(_flight(0).gate).is_equal(2)


func test_bags_from_a_hatch_are_on_the_list_and_on_the_card() -> void:
	var hub: Airport = Airport.open("dune_gate", 3)
	var flight: int = hub.flight_index("QA")
	assert_str(Halls.of_flight(hub, flight, true)).contains("+H")
	assert_int(Halls.bags_of(hub, flight)).is_equal(160)


func test_every_status_fits_on_the_flaps_in_both_languages() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for key: String in ["CHECKIN", "OPEN", "CLOSED", "GONE"]:
			_fits(tr("FLIGHT_" + key))
		_fits(tr("FLIGHT_CLOSING") + " 15")
		_fits(tr("FLIGHT_FROM").format({"time": "23:59"}))


func _fits(text: String) -> void:
	var cells: int = FlightLine.STATUS_CELLS
	assert_int(text.length()).override_failure_message(text).is_less_equal(cells)
