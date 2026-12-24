extends GdUnitTestSuite

## Trouble of the day: words, the board, and what the picture shows.

const SAMPLES: Array[Dictionary] = [
	{"id": "fog", "effects": [{"do": "later", "flight": null, "from": 1200, "delay": 480}]},
	{"id": "gate_change", "effects": [{"do": "other_gate", "flight": 0, "from": 0, "to": 2}]},
	{"id": "motor", "effects": [{"do": "stop_belt", "cell": null, "at": 1200, "until": 2000}]},
	{"id": "strike", "effects": [{"do": "close_desks", "hall": 1, "from": 1200, "until": 1800}]},
	{"id": "team", "effects": [{"do": "crowd", "flight": 0, "at": 1200, "bags": 20}]},
]


func before() -> void:
	TranslationServer.set_locale("en")


## The first airport on the morning of its first trouble.
func _airport_with_trouble() -> Airport:
	var airport: Airport = Airport.open("puddleton", 5)
	for day: int in 20:
		BotPlayer.prepare(airport)
		if not airport.sim.incidents().is_empty():
			return airport
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(400)
	return airport


func test_every_kind_says_what_happens_and_what_helps() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for incident: Dictionary in SAMPLES:
			var words: String = TroubleText.sentence(airport, incident)
			assert_str(words).not_contains("{").not_contains("TROUBLE_")
			var answer: String = TroubleText.answer_key(airport, incident)
			assert_str(tr(answer)).is_not_equal(answer)
			var lesson: String = "TIP_TROUBLE_" + str(incident["id"]).to_upper()
			assert_str(tr(lesson)).is_not_equal(lesson)
	TranslationServer.set_locale("en")


func test_the_words_name_flight_gate_and_time() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var gate: String = TroubleText.sentence(airport, SAMPLES[1])
	assert_str(gate).contains("PH").contains("gate 3 instead of gate 1")
	var motor: String = TroubleText.sentence(airport, SAMPLES[2])
	assert_str(motor).contains(airport.clock_text(60.0))


func test_the_board_announces_trouble_the_night_before() -> void:
	var airport: Airport = _airport_with_trouble()
	var incident: Dictionary = airport.sim.incidents()[0]
	var board: DeparturesBoard = DeparturesBoard.new()
	add_child(board)
	auto_free(board)
	board.set_up(airport)
	assert_bool(airport.is_day()).is_false()
	assert_str(board.trouble_list().lines()[0].text()).is_equal(
		TroubleText.sentence(airport, incident)
	)
	board.set_folded(true)
	assert_bool(board.trouble_list().is_visible_in_tree()).is_true()


func test_the_news_leads_to_the_place() -> void:
	var airport: Airport = _airport_with_trouble()
	var incident: Dictionary = airport.sim.incidents()[0]
	var line: TroubleLine = TroubleLine.new()
	add_child(line)
	auto_free(line)
	line.show_incident(airport, incident)
	assert_bool(line.show_button().visible).is_equal(incident.has("place"))
	incident["place"] = [3, 4]
	assert_vector(TroubleText.place(incident)).is_equal(Vector2i(3, 4))


func test_the_announcement_goes_when_the_trouble_is_over() -> void:
	var airport: Airport = _airport_with_trouble()
	var list: TroubleList = _list()
	airport.order({"do": "open_day"})
	list.refresh(airport)
	assert_array(list.lines()).has_size(1)
	while airport.is_day() and not Fields.flag(_first(airport), "is_over"):
		airport.run(20)
	assert_bool(airport.is_day()).is_true()
	list.refresh(airport)
	assert_array(list.lines()).is_empty()


func test_a_quiet_day_announces_nothing() -> void:
	var list: TroubleList = _list()
	list.refresh(Airport.open("puddleton", 5))
	assert_array(list.lines()).is_empty()
	assert_bool(list.visible).is_false()


func _first(airport: Airport) -> Dictionary:
	return airport.sim.incidents()[0]


func _list() -> TroubleList:
	var list: TroubleList = TroubleList.new()
	add_child(list)
	return auto_free(list)


func test_a_moved_gate_cannot_be_changed_on_the_board() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	var flight: Dictionary = airport.sim.flights()[0]
	var row: FlightRow = FlightRow.create(airport, flight)
	add_child(row)
	auto_free(row)
	assert_bool(row.stand_button().disabled).is_false()
	row.mark_moved([{"do": "other_gate", "flight": row.flight, "from": 0, "to": 2}])
	row.refresh(flight)
	assert_bool(row.stand_button().disabled).is_true()


func test_the_picture_asks_what_is_done_and_when() -> void:
	var airport: Airport = _airport_with_trouble()
	var incident: Dictionary = _first(airport)
	var effect: Dictionary = Fields.list(incident, "effects")[0]
	assert_array(Array(Incidents.names(airport))).is_equal([incident["id"]])
	assert_array(Incidents.effects(airport, str(effect["do"]))).is_equal([effect])
	assert_array(Incidents.effects(airport, "sing")).is_empty()
	var hour: Dictionary = {"from": 0, "until": 40}
	assert_bool(Incidents.is_now(airport, hour)).is_false()
	airport.order({"do": "open_day"})
	assert_bool(Incidents.is_now(airport, hour)).is_true()
	airport.run(40)
	assert_bool(Incidents.is_now(airport, hour)).is_false()
	assert_bool(Incidents.is_foggy(airport)).is_equal(incident["id"] == "fog")
