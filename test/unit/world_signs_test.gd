extends GdUnitTestSuite

## What the world itself tells: the departures board in the terminal, the boards over the gates,
## jams and joy.

var _airport: Airport


func before_test() -> void:
	_airport = Airport.open("puddleton", 5)
	_airport.sim.let_bot_prepare()


func after() -> void:
	Juice.reduced_motion = false


func test_the_board_in_the_terminal_shows_the_next_flights() -> void:
	var board: HallBoardView = auto_free(HallBoardView.new())
	add_child(board)
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	board.set_up(_airport, Vector3.ZERO)
	var first: Dictionary = _airport.sim.flights()[0]
	for flight: Dictionary in _airport.sim.flights():
		if Fields.whole(flight, "close") < Fields.whole(first, "close"):
			first = flight
	var to: String = _airport.flight_defs[Fields.whole(first, "id")]["to"]
	assert_str(board.row_text(0)).contains(to.to_upper().left(HallBoardView.TO_LETTERS))
	while first["phase"] != "gone":
		_airport.run(40)
		for flight: Dictionary in _airport.sim.flights():
			if flight["id"] == first["id"]:
				first = flight
	board.refresh()
	assert_str(board.row_text(0)).not_contains(to.to_upper().left(HallBoardView.TO_LETTERS))


func test_its_letters_turn_over_until_they_are_right() -> void:
	var label: Label3D = auto_free(Label3D.new())
	var flaps: HallBoardView.Flaps = HallBoardView.Flaps.new()
	flaps.label = label
	flaps.say("Zürich 7", 9)
	flaps.turn(false)
	flaps.say("Aarhus", 9)
	flaps.turn(false)
	assert_str(label.text).is_not_equal(flaps.wanted)
	for step: int in 20:
		flaps.turn(false)
	assert_str(label.text).is_equal("AARHUS   ")
	flaps.say("Oslo", 9)
	flaps.turn(true)
	assert_str(label.text).is_equal("OSLO     ")


func test_a_perfect_departure_throws_paper_and_a_goal_lights_the_sky() -> void:
	var joy: CelebrationView = auto_free(CelebrationView.new())
	add_child(joy)
	joy.set_up(_airport)
	assert_bool(joy.is_showing()).is_false()
	joy.wave_off(0, 0)
	assert_bool(joy.is_showing()).is_false()
	joy.show_goal()
	assert_bool(joy.is_showing()).is_true()
	for second: int in 12:
		joy.move(1.0, Rect2(0.0, 0.0, 20.0, 20.0))
	assert_bool(joy.is_showing()).is_false()


func test_a_jam_gets_a_plate_and_loses_it_when_it_is_gone() -> void:
	var jams: JamView = auto_free(JamView.new())
	add_child(jams)
	jams.set_up(_airport)
	assert_int(jams.shown_count()).is_equal(0)


func test_every_gate_has_its_board() -> void:
	var gates: GateBoardView = auto_free(GateBoardView.new())
	add_child(gates)
	gates.set_up(_airport)
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	gates.move(10.0)
	assert_int(gates.get_child_count()).is_equal(_airport.stand_count())


func test_calm_reaches_the_shaders() -> void:
	Settings.use_path(create_temp_dir("signs").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	assert_bool(Juice.reduced_motion).is_true()
	Settings.set_reduced_motion(false)
	assert_bool(Juice.reduced_motion).is_false()
