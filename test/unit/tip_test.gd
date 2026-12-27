extends GdUnitTestSuite

## The one thing to improve, and the medals with their next step.

var _airport: Airport = Airport.open("puddleton", 5)


func before() -> void:
	TranslationServer.set_locale("en")


func test_what_cost_the_most_is_said_with_its_repair() -> void:
	var damage: Dictionary = {
		"cause": "hall_cut",
		"place": [0, 7],
		"since": 2400,
		"flights": [0, 1],
		"halls": [1],
		"gate": null,
		"bags": 190,
		"cost": 380
	}
	var tip: Dictionary = {"about": "loss", "damage": damage}
	var words: String = TipText.sentence(_airport, tip)
	assert_str(words).contains("190").contains("Hall\u00a02").contains("opening")
	assert_vector(TipText.place(tip)).is_equal(Vector2i(0, 7))
	assert_str(CauseText.details(_airport, damage)).contains(_airport.clock_text(120.0))


func _loss(cause: String, again: int, proof: Dictionary) -> Dictionary:
	var damage: Dictionary = {
		"cause": cause,
		"place": [0, 7],
		"since": 2400,
		"flights": [0],
		"halls": [0],
		"gate": 0,
		"bags": 84,
		"cost": 168
	}
	return {"about": "loss", "damage": damage, "again": again, "proof": proof}


## The same words twice are no advice, and a number shows that they are true.
func test_an_advice_goes_deeper_and_proves_itself() -> void:
	var full: Dictionary = {"waits": 56, "room": 27, "peak": 80}
	var proof: Dictionary = {"traffic": full, "takes": 0, "idle": null, "work": "used_tower"}
	var first: String = TipText.sentence(_airport, _loss("rack_full", 0, proof))
	assert_str(first).contains("56").contains("27").contains(tr("WORK_USED_TOWER"))
	var second: String = TipText.sentence(_airport, _loss("rack_full", 1, proof))
	assert_str(second).contains(tr("TIP_AGAIN")).is_not_equal(first)
	proof["idle"] = [4, 5]
	assert_str(TipText.sentence(_airport, _loss("rack_full", 0, proof))).contains(tr("TIP_IDLE"))
	# A belt that could take them all is not the one to change.
	var quick: Dictionary = {"traffic": full, "takes": 180, "idle": null, "work": null}
	var queue: String = TipText.sentence(_airport, _loss("too_slow", 0, quick))
	assert_str(queue).contains(tr("REPAIR_TOO_SLOW_QUEUE"))
	# What stood still for an hour is not broken tomorrow.
	var stood: String = TipText.sentence(_airport, _loss("motor", 0, quick))
	assert_str(stood).contains(tr("REPAIR_MOTOR_OVER"))
	quick["takes"] = 60
	assert_str(TipText.sentence(_airport, _loss("too_slow", 0, quick))).contains("80").contains(
		"60"
	)


## The page of the report and the card in the hall count the same bags.
func test_an_advice_counts_like_the_report() -> void:
	var tip: Dictionary = _loss("rack_full", 0, {})
	tip.erase("proof")
	var first: Dictionary = Fields.group(tip, "damage")
	var other: Dictionary = first.duplicate()
	other["place"] = [0, 6]
	other["bags"] = 15
	var whole: Dictionary = TipText.whole(_airport, tip, [first, other])
	assert_str(TipText.sentence(_airport, whole)).contains("99")


func test_a_medal_names_the_next_level_and_a_quiet_belt() -> void:
	var tip: Dictionary = {
		"about": "medal",
		"medal": "compact",
		"level": 2,
		"value": 310,
		"goal": 380,
		"fields": 41,
		"quiet": {"cell": [4, 9], "bags": 7}
	}
	var words: String = TipText.sentence(_airport, tip)
	assert_str(words).contains("silver").contains("380").contains("41").contains("7 bags")
	assert_bool(TipText.has_place(tip)).is_true()
	assert_vector(TipText.place(tip)).is_equal(Vector2i(4, 9))
	tip["quiet"]["bags"] = 0
	assert_str(TipText.sentence(_airport, tip)).contains("nothing all day").not_contains("0 bags")
	tip["quiet"] = null
	assert_bool(TipText.has_place(tip)).is_false()


func test_a_day_without_a_belt_is_worth_no_medal() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(200)
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	assert_array(Fields.list(report, "levels")).is_equal([0, 0, 0])
	assert_str(Counted.text("TIP_MEDAL_COMPACT", 1)).contains("One")
	assert_str(Counted.text("TIP_MEDAL_COMPACT", 3)).contains("have to go")


func test_after_the_night_the_view_shows_the_place() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	var tip: Dictionary = Fields.group(Fields.group(airport.sim.books(), "report"), "tip")
	var scene: PackedScene = load("res://src/game/view/airport_view.tscn")
	var view: AirportView = scene.instantiate()
	add_child(view)
	auto_free(view)
	view.set_up(airport)
	var hint: HintCard = HintCard.new()
	add_child(hint)
	auto_free(hint)
	var improvement: Improvement = Improvement.new()
	view.add_child(improvement)
	improvement.set_up(view, hint)
	improvement.show_place()
	assert_bool(improvement.is_shown()).is_equal(TipText.has_place(tip))
	assert_str(hint.current()).is_equal(TipText.sentence(airport, tip))
	improvement.put_away()
	assert_bool(improvement.is_shown()).is_false()
