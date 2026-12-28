extends GdUnitTestSuite

## The game names the true cause of every lost bag: over the part, in its panel, in the late view
## and in the report, always in the same words.

## All of sim::cause::Cause.
const CAUSES: PackedStringArray = [
	"hall_cut",
	"gate_closed",
	"taped",
	"soaked",
	"gate_cut",
	"turned_away",
	"no_crossing",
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
	"crosses_itself",
	"circle",
	"ring_full",
	"exit_full",
	"too_slow",
	"held_too_long",
	"rack_full",
	"rack_mixed",
	"too_early",
	"shut_gate",
	"motor",
	"fuse_blown",
	"long_way",
	"mended",
	"strayed",
	"bar_shut",
	"road_closed",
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


func test_advice_names_only_what_is_sold() -> void:
	var fogmoor: Airport = Airport.open("fogmoor", 1)
	var why: Dictionary = {"flights": [0], "halls": [0], "gate": 0, "cell": [4, 4]}
	# These happen inside of a store.
	var inside: PackedStringArray = ["rack_full", "rack_mixed", "held_too_long"]
	for cause: String in CAUSES:
		if inside.has(cause):
			continue
		why["cause"] = cause
		var words: String = CauseText.repair(fogmoor, why).to_lower()
		for part: String in ["store", "rack", "tower"]:
			assert_str(words).not_contains(part)
	assert_str(TroubleText.answer_key(fogmoor, {"id": "fog"})).ends_with("_BARE")


func test_the_same_words_are_said_once() -> void:
	var read: Dictionary = {
		"cause": "not_read", "place": [4, 4], "flights": [0], "halls": [0], "bags": 9, "since": 40
	}
	var other: Dictionary = read.merged({"place": [8, 4], "flights": [1], "since": 20}, true)
	var groups: Array[Dictionary] = CauseText.grouped(_airport, [read, other])
	assert_int(groups.size()).is_equal(1)
	assert_int(Fields.whole(groups[0], "bags")).is_equal(18)
	assert_int(Fields.whole(groups[0], "since")).is_equal(20)
	assert_array(Fields.list(groups[0], "flights")).is_equal([0, 1])
	assert_array(Fields.list(read, "flights")).is_equal([0])


func test_a_repair_knows_the_belt_and_the_gate() -> void:
	var why: Dictionary = {"cause": "too_slow", "cell": [6, 5], "flights": [0], "halls": [0]}
	why["gate"] = 0
	assert_str(CauseText.title(_airport, why)).contains("queue up")
	# Puddleton begins with one kind of belt.
	assert_str(CauseText.repair(_airport, why)).contains("no faster belt")
	var cut: Dictionary = {
		"cause": "gate_cut", "cell": [16, 0], "flights": [1], "halls": [1], "gate": 1, "other": 2
	}
	assert_str(CauseText.repair(_airport, cut)).contains("pick gate\u00a03")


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
	var panel: PartLabel = auto_free(PartLabel.new())
	add_child(panel)
	panel.set_up(Port.new(_airport))
	panel.show_part(here)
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
	assert_str(Halls.title(dune, 1)).is_equal("Hall\u00a02")
	assert_str(Halls.title(dune, 3)).is_equal("Hatch 1")
	assert_str(Halls.short(dune, 4)).is_equal("H2")


func _says(parent: Node, text: String) -> bool:
	for node: Node in parent.find_children("*", "Label", true, false):
		var label: Label = node
		if label.text == text:
			return true
	return false


func test_a_note_names_a_flight_once_and_keeps_a_gate_together() -> void:
	var why: Dictionary = {
		"cause": "turned_away", "cell": [4, 4], "flights": [0], "halls": [0], "gate": 0
	}
	var code: String = CauseText.flights(_airport, why)
	var title: String = CauseText.title(_airport, why)
	assert_str(title).starts_with(code).contains("gate\u00a01")
	assert_str(CauseText.touched(_airport, why)).is_empty()
	why["cause"] = "dead_end"
	assert_str(CauseText.touched(_airport, why)).contains(code)
	why["flights"] = []
	assert_str(CauseText.touched(_airport, why)).is_empty()
