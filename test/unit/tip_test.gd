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


## A number shows that the cause is true, and nothing is advised that nobody has tried.
func test_what_was_not_in_time_waits_for_an_advice_that_was_tried() -> void:
	var full: Dictionary = {"waits": 56, "room": 27, "peak": 80}
	var proof: Dictionary = {"traffic": full, "takes": 0, "idle": null, "work": "used_tower"}
	var tip: Dictionary = _loss("rack_full", 1, proof)
	var words: String = TipText.sentence(_airport, tip)
	assert_str(words).contains("56").contains("27").contains(tr("TIP_AGAIN"))
	assert_str(words).not_contains(tr("WORK_USED_TOWER")).not_contains(tr("REPAIR_RACK_FULL"))
	assert_str(TipText.part(_airport, tip)).is_empty()
	tip["advice"] = _advice("room", "store", 31)
	words = TipText.sentence(_airport, tip)
	assert_str(words).contains("31 more").contains("$1,200").contains(tr("WORK_USED_TOWER"))
	assert_str(TipText.part(_airport, tip)).is_equal("store")
	assert_vector(TipText.place(tip)).is_equal(Vector2i(6, 7))
	proof["idle"] = [4, 5]
	assert_str(TipText.sentence(_airport, tip)).contains(tr("TIP_IDLE"))
	# What stood still for an hour is not broken tomorrow.
	var stood: String = TipText.sentence(_airport, _loss("motor", 0, proof))
	assert_str(stood).contains(tr("REPAIR_MOTOR_OVER"))


func _advice(idea: String, part: String, gain: int) -> Dictionary:
	return {
		"idea": idea,
		"part": part,
		"gain": gain,
		"count": 3,
		"cost": 1200,
		"seconds": 30,
		"place": [6, 7],
		"bends": 0,
		"door": {"gate": 0, "bags": 280, "open": 1000, "plain": 130},
	}


func test_an_advice_names_the_slowest_piece() -> void:
	var tip: Dictionary = _loss("too_slow", 0, {})
	tip["advice"] = _advice("bends", "fast_belt", 60)
	tip["advice"]["bends"] = 12
	assert_str(TipText.sentence(_airport, tip)).contains("12 bends").contains("60 more")
	tip["advice"] = _advice("belts", "fast_belt", 60)
	assert_str(TipText.sentence(_airport, tip)).contains("about 130 bags").contains("280 came")
	for idea: String in ["belts", "bends", "sooner", "room", "scanner", "apart", "nothing"]:
		tip["advice"] = _advice(idea, "fast_belt", 9)
		for language: String in ["en", "sk"]:
			TranslationServer.set_locale(language)
			var words: String = TipText.sentence(_airport, tip)
			assert_str(words).not_contains("{").not_contains("ADVICE_")
	TranslationServer.set_locale("en")


## The page of the report and the card in the hall count the same bags.
func test_an_advice_counts_like_the_report() -> void:
	var tip: Dictionary = _loss("rack_full", 0, {})
	tip.erase("proof")
	var first: Dictionary = Fields.group(tip, "damage")
	var other: Dictionary = first.duplicate()
	other["place"] = [0, 6]
	other["bags"] = 15
	var whole: Dictionary = TipText.whole(
		_airport, tip, {"damages": [first, other], "planned": 320, "delivered": 221}
	)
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


## Three golds are praised only when there are three, and a lost bag is never passed over.
func test_praise_says_only_what_is_true() -> void:
	var report: DayReport = DayReport.new()
	report.planned = 320
	report.delivered = 320
	for level: int in [3, 3, 1]:
		var medal: MedalDay = MedalDay.new()
		medal.level = level
		report.medals.append(medal)
	assert_str(report.praise()).is_equal(tr("TIP_NOTHING_LOST"))
	report.medals[2].level = 3
	assert_str(report.praise()).is_equal(tr("TIP_NOTHING_LEFT"))
	report.delivered = 316
	assert_str(report.praise()).contains("4 bags")


## Pouches go around, the others of the same flight need a scanner: both are said by number.
func test_pouches_and_the_others_are_told_apart_by_number() -> void:
	var harbour: Airport = Airport.open("old_harbour", 5)
	var codes: Array = harbour.flight_defs.map(
		func(flight: Dictionary) -> String: return flight["code"]
	)
	var fault: Dictionary = {
		"cause": "not_screened",
		"place": [9, 1],
		"flights": [codes.find("AM")],
		"halls": [0],
		"gate": 3,
		"bags": 34,
		"sealed": 46
	}
	assert_str(CauseText.repair(harbour, fault)).contains("46 pouches").contains("34 other")
	assert_str(CauseText.title(harbour, fault)).not_contains("{")
	fault["flights"] = [codes.find("LT")]
	assert_str(CauseText.repair(harbour, fault)).not_contains("pouch")
