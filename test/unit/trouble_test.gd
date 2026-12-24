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
