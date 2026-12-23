extends GdUnitTestSuite

## The game names the true cause of every lost bag: over the part, in its panel, in the late view
## and in the report, always in the same words.

## All of sim::cause::Cause.
const CAUSES: PackedStringArray = [
	"hall_cut",
	"gate_closed",
	"gate_cut",
	"dead_end",
	"open_ring",
	"no_side_belt",
	"wrong_way",
	"no_rule",
	"not_read",
	"no_exit",
	"sent_away",
	"not_screened",
	"no_second_look",
	"too_long",
	"too_wide",
	"broken",
	"burst",
	"upset",
	"opened",
	"missed_bags",
	"circle",
	"ring_full",
	"exit_full",
	"too_slow",
	"held_too_long",
	"rack_full",
	"too_early",
	"motor",
	"fuse_blown",
	"long_way",
]
## The longest line that fits over a part and into the report.
const LONGEST: int = 58

var _airport: Airport


func before_test() -> void:
	TranslationServer.set_locale("en")
	_airport = Airport.open("puddleton", 5)


func after() -> void:
	TranslationServer.set_locale("en")


func test_every_cause_has_a_name_and_a_repair_in_both_languages() -> void:
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for cause: String in CAUSES:
			var why: Dictionary = {
				"cause": cause, "cell": [4, 4], "flights": [0], "halls": [2], "gate": 3
			}
			var title: String = CauseText.title(_airport, why)
			var repair: String = CauseText.repair(_airport, why)
			for text: String in [title, repair]:
				assert_str(text).not_contains("{").not_contains("CAUSE_").not_contains("REPAIR_")
			assert_int(title.length()).is_less_equal(LONGEST)
			assert_int(repair.length()).is_greater(12)


func test_many_flights_are_counted() -> void:
	var why: Dictionary = {"flights": [0, 1, 2, 3, 4]}
	assert_str(CauseText.flights(_airport, why)).contains(" and 2 more")


func test_the_mark_the_panel_and_the_report_say_the_same() -> void:
	_airport.order({"do": "edit", "remove": [[12, 5]], "place": []})
	var here: Vector2i = Vector2i(11, 5)
	var fault: Dictionary = _airport.fault_at(here)
	assert_str(str(fault["cause"])).is_equal("dead_end")
	var marks: FaultView = FaultView.new()
	add_child(marks)
	auto_free(marks)
	marks.set_up(_airport)
	assert_bool(marks.has_mark(here)).is_true()
	assert_int(marks.shown(0).size()).is_equal(_airport.faults().size())
	assert_int(marks.shown(1).size()).is_equal(0)
	var panel: PartPanel = PartPanel.new()
	add_child(panel)
	auto_free(panel)
	panel.set_up(_airport, BuildTool.new(_airport))
	panel.show_part(_airport.sim.part_at(here))
	assert_bool(_says(panel, CauseText.title(_airport, fault))).is_true()
	assert_bool(_says(panel, CauseText.repair(_airport, fault))).is_true()
	_airport.order({"do": "open_day"})
	while _airport.is_day():
		_airport.run(400)
	var report: Dictionary = Fields.group(_airport.sim.books(), "report")
	var damage: Dictionary = Fields.list(report, "damages")[0]
	assert_str(CauseText.title(_airport, damage)).is_equal(CauseText.title(_airport, fault))
	assert_vector(CauseText.place(damage)).is_equal(here)


func test_a_mark_goes_when_its_mistake_is_mended() -> void:
	_airport.order({"do": "edit", "remove": [[12, 5]], "place": []})
	assert_dict(_airport.fault_at(Vector2i(11, 5))).is_not_empty()
	_airport.order({"do": "undo"})
	assert_dict(_airport.fault_at(Vector2i(11, 5))).is_empty()


func test_halls_and_hatches_have_numbers_of_their_own() -> void:
	var dune: Airport = Airport.open("dune_gate", 1)
	assert_str(dune.hall_name(1)).is_equal("Hall 2")
	assert_str(dune.hall_name(3)).is_equal("Hatch 1")
	assert_str(dune.hall_short(4)).is_equal("H2")


func _says(parent: Node, text: String) -> bool:
	for node: Node in parent.find_children("*", "Label", true, false):
		var label: Label = node
		if label.text == text:
			return true
	return false
