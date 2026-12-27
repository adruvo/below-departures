extends GdUnitTestSuite

## Advice was tried before anybody hears it: see sim::cause::advice.

var _airport: Airport = Airport.open("alpine_halt", 1)


func before() -> void:
	TranslationServer.set_locale("en")


func _advice(idea: String) -> Dictionary:
	return {
		"idea": idea,
		"gain": 31,
		"cost": 640,
		"count": 2,
		"seconds": 30,
		"bends": 12,
		"part": "fast_belt",
		"door": {"gate": 2, "bags": 280, "plain": 130, "open": 1280},
	}


func _damage() -> Dictionary:
	return {"cause": "too_slow", "flights": [0], "halls": [0], "gate": 2, "place": [4, 9]}


func test_an_advice_names_the_slow_piece_what_it_brings_and_what_it_costs() -> void:
	var words: String = AdviceText.sentence(_airport, _damage(), _advice("bends"))
	assert_str(words).contains("12").contains("31").contains("640")
	assert_str(words).not_contains("{")
	assert_str(AdviceText.part(_advice("bends"))).is_equal("fast_belt")


func test_what_no_part_mends_offers_none() -> void:
	assert_str(AdviceText.part(_advice("nothing"))).is_empty()
	assert_str(AdviceText.sentence(_airport, _damage(), _advice("nothing"))).not_contains("{")
