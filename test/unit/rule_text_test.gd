extends GdUnitTestSuite


func before_test() -> void:
	TranslationServer.set_locale("en")


func test_only_diverters_with_a_rule_have_one() -> void:
	assert_dict(RuleText.rule_of({"config": "none"})).is_empty()
	assert_dict(RuleText.rule_of({"config": {"first": "left"}})).is_empty()
	assert_dict(RuleText.rule_of({"config": {"rule": {"by": "none"}}})).is_equal({"by": "none"})


func test_words_for_every_kind_of_rule() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var rules: Dictionary[String, Dictionary] = {
		"PH, GG": {"by": "flight", "flights": [0, 1]},
		"Puddle Hopper": {"by": "airline", "airline": "puddle_hopper"},
		"< 30 s": {"by": "time_left", "seconds": 30.0},
		tr("RULE_PRIORITY"): {"by": "class", "class": "priority"},
		tr("BAG_PRAM"): {"by": "kind", "kind": "pram"},
		tr("STATUS_LATE"): {"by": "status", "status": "late"},
		"gate 1, 3": {"by": "gate", "gates": [0, 2]},
		"?": {"by": "none"},
	}
	for words: String in rules:
		assert_str(RuleText.short(airport, rules[words])).is_equal(words)


func test_sentences() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var rule: Dictionary = {"by": "flight", "flights": [0]}
	var plain: String = RuleText.sentence(airport, rule)
	rule["except"] = true
	assert_str(plain).contains("PH")
	assert_str(RuleText.sentence(airport, rule)).is_not_equal(plain)
	for empty: Dictionary in [{"by": "flight", "flights": []}, {"by": "gate", "gates": []}]:
		assert_str(RuleText.sentence(airport, empty)).is_equal(tr("RULE_SENTENCE_NONE"))
