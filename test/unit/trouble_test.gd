extends GdUnitTestSuite

## Trouble of the day: words, the board, and what the picture shows.

const SAMPLES: Dictionary[String, Dictionary] = {
	"fog": {"what": "fog", "from": 1200, "delay": 480},
	"gate_change": {"what": "gate_change", "flight": 0, "from": 0, "to": 2},
	"motor": {"what": "motor", "at": 1200, "until": 2000},
	"strike": {"what": "strike", "hall": 1, "from": 1200, "until": 1800},
	"team": {"what": "team", "flight": 0, "at": 1200, "bags": 20},
}


func before() -> void:
	TranslationServer.set_locale("en")


## The first airport on the morning of its first trouble.
func _airport_with_trouble() -> Airport:
	var airport: Airport = Airport.open("puddleton", 5)
	for day: int in 20:
		airport.let_bot_prepare()
		if not airport.sim.trouble().is_empty():
			return airport
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(400)
	return airport


func test_every_kind_says_what_happens_and_what_helps() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	assert_str(TroubleText.sentence(airport, {})).is_empty()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for what: String in SAMPLES:
			var words: String = TroubleText.sentence(airport, SAMPLES[what])
			assert_str(words).not_contains("{").not_contains("TROUBLE_")
			var answer: String = TroubleText.answer_key(airport, SAMPLES[what])
			assert_str(tr(answer)).is_not_equal(answer)
			var lesson: String = "TIP_TROUBLE_" + what.to_upper()
			assert_str(tr(lesson)).is_not_equal(lesson)
	TranslationServer.set_locale("en")


func test_the_news_leads_to_the_place() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var strike: Dictionary = SAMPLES["strike"]
	assert_vector(TroubleText.place(airport, strike)).is_equal(
		airport.source_cell(Fields.whole(strike, "hall"))
	)
	assert_vector(TroubleText.place(airport, SAMPLES["fog"])).is_equal(Floors.NOWHERE)
	# The night before nobody knows yet which belt it will be.
	assert_vector(TroubleText.place(airport, SAMPLES["motor"])).is_equal(Floors.NOWHERE)


func test_the_words_name_flight_gate_and_time() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var gate: String = TroubleText.sentence(airport, SAMPLES["gate_change"])
	assert_str(gate).contains("PH").contains("gate 3 instead of gate 1")
	var motor: String = TroubleText.sentence(airport, SAMPLES["motor"])
	assert_str(motor).contains(airport.clock_text(60.0))


func test_the_board_announces_trouble_the_night_before() -> void:
	var airport: Airport = _airport_with_trouble()
	assert_dict(airport.sim.trouble()).is_not_empty()
	var board: DeparturesBoard = DeparturesBoard.new()
	add_child(board)
	auto_free(board)
	board.set_up(airport)
	assert_bool(airport.is_day()).is_false()
	assert_str(board.trouble_line().text()).is_equal(
		TroubleText.sentence(airport, airport.sim.trouble())
	)
	board.set_folded(true)
	assert_bool(board.trouble_line().is_visible_in_tree()).is_true()


func test_the_announcement_goes_when_the_trouble_is_over() -> void:
	var airport: Airport = _airport_with_trouble()
	var line: TroubleLine = TroubleLine.new()
	add_child(line)
	auto_free(line)
	airport.order({"do": "open_day"})
	line.show_trouble(airport)
	assert_str(line.text()).is_not_empty()
	while airport.is_day() and not airport.sim.is_trouble_over():
		airport.run(20)
	assert_bool(airport.is_day()).is_true()
	line.show_trouble(airport)
	assert_str(line.text()).is_empty()


func test_a_quiet_day_announces_nothing() -> void:
	var line: TroubleLine = TroubleLine.new()
	add_child(line)
	auto_free(line)
	line.show_trouble(Airport.open("puddleton", 5))
	assert_str(line.text()).is_empty()
	assert_bool(line.visible).is_false()


func test_a_moved_gate_cannot_be_changed_on_the_board() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	var flight: Dictionary = airport.sim.flights()[0]
	var row: FlightRow = FlightRow.create(airport, flight)
	add_child(row)
	auto_free(row)
	assert_bool(row.stand_button().disabled).is_false()
	row.mark_moved(SAMPLES["gate_change"])
	row.refresh(flight)
	assert_bool(row.stand_button().disabled).is_true()
