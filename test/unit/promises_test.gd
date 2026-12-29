extends GdUnitTestSuite

## What the letters promise is what comes. A number in a text belongs to a number in the content.

## The text with a number, the airport, the flights it speaks of, and how many bags they bring.
const CLAIMS: Array[Array] = [
	["EVENING_MISS_OKOROS_CLASS_TEXT", "Ninety", "puddleton", ["school_trip"], 90],
	["EVENING_GOOSE_NOT_FLYING_TEXT", "Seventy-six", "puddleton", ["goose_fair"], 76],
	["CONTRACT_HOLIDAY_RUSH_TEXT", "Two hundred and seventy", "puddleton", ["holiday_rush"], 270],
	["CONTRACT_CHALET_POST_TEXT", "Two hundred", "alpine_halt", ["chalet_post"], 200],
]


func test_as_many_bags_come_as_the_text_says() -> void:
	for claim: Array in CLAIMS:
		var words: String = TranslationServer.get_translation_object("en").get_message(
			str(claim[0])
		)
		assert_str(words).contains(str(claim[1]))
		var bags: int = 0
		for flight: Dictionary in _flights(str(claim[2]), str(claim[3][0])):
			bags += Fields.whole(flight, "bags")
		assert_int(bags).override_failure_message(words).is_equal(claim[4])


func test_two_planes_leave_in_the_same_minute() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var minutes: Dictionary[String, bool] = {}
	for flight: Dictionary in _flights("puddleton", "commuters"):
		minutes[airport.clock_text(Fields.number(flight, "close"))] = true
	assert_int(minutes.size()).is_equal(1)


## Trouble that a calendar announces has a text for the board, one for the report and a picture.
func test_every_announced_trouble_has_its_words() -> void:
	for airport: String in [
		"puddleton",
		"alpine_halt",
		"costa_mirage",
		"old_harbour",
		"fogmoor",
		"dune_gate",
		"aurora_north"
	]:
		var calendar: Dictionary = _read("res://content/evenings/%s.json" % airport)
		for evening: Dictionary in Fields.list(calendar, "evenings"):
			for trouble: Variant in evening.get("incidents", []):
				var id: String = str(trouble).to_upper()
				for key: String in ["TROUBLE_" + id, "TROUBLE_" + id + "_ANSWER"]:
					assert_str(tr(key)).is_not_equal(key)
	assert_object(ModelLibrary.building("finds/flamingo_ring")).is_not_null()


## The flights of a contract with the hours of the evening it is dealt.
func _flights(airport: String, contract: String) -> Array[Dictionary]:
	var map: Dictionary = _read("res://content/airports/%s.json" % airport)
	var calendar: Dictionary = _read("res://content/evenings/%s.json" % airport)
	var changes: Dictionary = {}
	for evening: Dictionary in Fields.list(calendar, "evenings"):
		var letter: Dictionary = Fields.group(evening, "letter")
		if contract in Fields.list(letter, "contracts"):
			changes = letter.get("hours", {})
	var flights: Array[Dictionary] = []
	for signed: Dictionary in Fields.list(map, "contracts"):
		if signed["id"] != contract:
			continue
		for flight: Dictionary in Fields.list(map, "flights"):
			if flight["code"] not in Fields.list(signed, "flights"):
				continue
			var change: Dictionary = changes.get(flight["code"], {})
			flights.append(flight.merged(change, true))
	return flights


static func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
