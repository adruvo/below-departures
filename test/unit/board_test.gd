extends GdUnitTestSuite

## The departures board: what it says at night and by day, and how it makes room.

var _airport: Airport
var _board: DeparturesBoard


func before_test() -> void:
	_airport = Airport.open("puddleton", 3)
	_board = DeparturesBoard.new()
	add_child(_board)
	auto_free(_board)
	_board.set_up(_airport)


func _row(flight: int) -> FlightRow:
	for node: Node in _board.find_children("*", "FlightRow", true, false):
		var row: FlightRow = node
		if row.flight == flight:
			return row
	return null


func test_every_flight_of_tomorrow_has_a_line_with_its_opening() -> void:
	var flight: Dictionary = _airport.flight_defs[0]
	var open: String = _airport.clock_text(Fields.number(flight, "open"))
	assert_str(_row(0).status_text()).contains(open)
	assert_object(_row(1)).is_not_null()
	assert_object(_row(2)).is_null()


func test_a_flight_checks_in_boards_and_goes() -> void:
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	_board.rebuild()
	_airport.run(12 * 20)
	_board.refresh()
	assert_str(_row(0).status_text()).is_equal(tr("FLIGHT_CHECKIN").to_upper())
	_airport.run(20 * 20)
	_board.refresh()
	assert_str(_row(0).status_text()).is_equal(tr("FLIGHT_OPEN").to_upper())
	_airport.run(48 * 20)
	_board.refresh()
	assert_str(_row(0).status_text()).starts_with(tr("FLIGHT_CLOSING").to_upper())


func test_the_head_folds_the_board() -> void:
	assert_bool(_board.is_folded()).is_false()
	_board.fold_button().pressed.emit()
	assert_bool(_board.is_folded()).is_true()
	_board.fold_button().pressed.emit()
	assert_bool(_board.is_folded()).is_false()


func test_a_gate_can_be_changed_at_night_only() -> void:
	var gates: GateList = GateList.new()
	add_child(gates)
	auto_free(gates)
	gates.set_up(_airport)
	_board.gate_wanted.connect(gates.toggle)
	var button: Button = _board.stand_button(0)
	assert_str(button.text).is_equal("1")
	button.pressed.emit()
	assert_int(gates.flight).is_equal(0)
	assert_bool(gates.gate_button(0).button_pressed).is_true()
	assert_bool(gates.gate_button(2).disabled).is_false()
	var picked: Array[int] = []
	gates.chosen.connect(func(flight: int, stand: int) -> void: picked.assign([flight, stand]))
	gates.gate_button(2).pressed.emit()
	assert_array(picked).is_equal([0, 2])
	assert_bool(gates.visible).is_false()
	_airport.order({"do": "open_day"})
	_board.rebuild()
	assert_bool(_board.stand_button(0).disabled).is_true()


func test_a_gate_that_nobody_knows_is_a_question_mark() -> void:
	var fogmoor: Airport = Airport.open("fogmoor", 3)
	fogmoor.order({"do": "open_day"})
	var state: Dictionary = fogmoor.sim.flights()[0]
	var row: FlightRow = auto_free(FlightRow.create(fogmoor, state))
	assert_str(row.stand_button().text).is_equal("?")
	fogmoor.run(int(Fields.number(state, "open")))
	for later: Dictionary in fogmoor.sim.flights():
		if later["id"] == state["id"]:
			row.refresh(later)
	assert_str(row.stand_button().text).is_not_equal("?")


func test_every_status_fits_on_the_flaps_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for key: String in ["CHECKIN", "OPEN", "CLOSED", "GONE"]:
			_fits(tr("FLIGHT_" + key))
		_fits(tr("FLIGHT_CLOSING") + " 15")
		_fits(tr("FLIGHT_FROM").format({"time": "23:59"}))
	TranslationServer.set_locale(before)


func _fits(text: String) -> void:
	assert_int(text.length()).override_failure_message(text).is_less_equal(FlightRow.STATUS_CELLS)
	for letter: String in text.to_upper():
		assert_str(FlapLabel.LETTERS).override_failure_message(text).contains(letter)
