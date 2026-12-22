extends GdUnitTestSuite

const FIRST: String = "puddleton"
const SECOND: String = "alpine_halt"


func test_storing_an_airport_makes_it_the_current_one() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_str(SaveProfile.world(data, FIRST)).is_equal("")
	assert_int(SaveProfile.day(data, FIRST)).is_equal(1)
	SaveProfile.store_world(data, FIRST, "text", 6, false, [1, 2, 3])
	assert_str(SaveProfile.current(data)).is_equal(FIRST)
	assert_str(SaveProfile.world(data, FIRST)).is_equal("text")
	assert_int(SaveProfile.day(data, FIRST)).is_equal(6)
	assert_array(Array(SaveProfile.medals(data, FIRST))).is_equal([1, 2, 3])


func test_the_second_airport_opens_when_the_first_is_finished() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(SaveProfile.is_open(data, FIRST)).is_true()
	assert_bool(SaveProfile.is_open(data, SECOND)).is_false()
	assert_bool(SaveProfile.is_open(data, "nowhere")).is_false()
	SaveProfile.store_world(data, FIRST, "", 9, true, [0, 0, 0])
	assert_bool(SaveProfile.is_open(data, SECOND)).is_true()


func test_a_new_career_keeps_the_blueprints() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.store_world(data, FIRST, "text", 3, true, [0, 0, 0])
	SaveProfile.mark_hint(data, "repair")
	SaveProfile.store_blueprints(data, [{"name": "Loop", "parts": []}])
	SaveProfile.start_over(data)
	assert_str(SaveProfile.world(data, FIRST)).is_equal("")
	assert_str(SaveProfile.current(data)).is_equal("")
	assert_bool(SaveProfile.has_seen_hint(data, "repair")).is_false()
	assert_int(SaveProfile.blueprints(data).size()).is_equal(1)


func test_hints_are_marked_once() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.mark_hint(data, "jam")
	SaveProfile.mark_hint(data, "jam")
	assert_array(Fields.list(data, "hints")).is_equal(["jam"])


func test_broken_data_reads_as_a_new_game() -> void:
	assert_int(SaveProfile.day({"airports": "nope"}, FIRST)).is_equal(1)
	assert_int(SaveProfile.day({"airports": {FIRST: {"day": "x"}}}, FIRST)).is_equal(0)
	assert_array(Array(SaveProfile.medals({"airports": {FIRST: {"medals": 3}}}, FIRST))).is_equal(
		[0, 0, 0]
	)
	assert_array(SaveProfile.blueprints({"blueprints": [1, "x"]})).is_empty()
	assert_bool(SaveProfile.has_seen_hint({"hints": 4}, "jam")).is_false()
