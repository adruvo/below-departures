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
	assert_str(words).contains("190").contains("Hall 2").contains("opening")
	assert_vector(TipText.place(tip)).is_equal(Vector2i(0, 7))
	assert_str(CauseText.details(_airport, damage)).contains(_airport.clock_text(120.0))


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


func test_levels_of_medals() -> void:
	assert_int(MedalRows.level_of("on_time", 919.0, [920, 960, 990])).is_equal(0)
	assert_int(MedalRows.level_of("compact", 380.0, [300, 380, 450])).is_equal(2)
	assert_int(MedalRows.level_of("energy", 58.0, [85, 70, 58])).is_equal(3)
	assert_int(MedalRows.level_of("energy", 86.0, [85, 70, 58])).is_equal(0)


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
