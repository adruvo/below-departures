extends GdUnitTestSuite

const FIRST: String = "puddleton"
const SECOND: String = "alpine_halt"


func test_storing_an_airport_makes_it_the_current_one() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(SaveProfile.has_begun(data, FIRST)).is_false()
	assert_int(SaveProfile.day(data, FIRST)).is_equal(1)
	SaveProfile.store_airport(data, FIRST, 6, false, [1, 2, 3])
	assert_str(SaveProfile.current(data)).is_equal(FIRST)
	assert_bool(SaveProfile.has_begun(data, FIRST)).is_true()
	assert_int(SaveProfile.day(data, FIRST)).is_equal(6)
	assert_array(Array(SaveProfile.medals(data, FIRST))).is_equal([1, 2, 3])


func test_what_was_reached_stays_reached_when_an_airport_starts_again() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.store_airport(data, FIRST, 9, true, [1, 3, 0], true, 400)
	SaveProfile.store_airport(data, FIRST, 1, false, [2, 0, 0], false, 0)
	assert_int(SaveProfile.day(data, FIRST)).is_equal(1)
	assert_bool(SaveProfile.is_finished(data, FIRST)).is_true()
	assert_array(Array(SaveProfile.medals(data, FIRST))).is_equal([2, 3, 0])
	assert_bool(SaveProfile.has_star(data, FIRST)).is_true()
	assert_int(SaveProfile.carried(data, FIRST)).is_equal(400)


func test_the_second_airport_opens_when_the_first_is_finished() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(SaveProfile.is_open(data, FIRST)).is_true()
	assert_bool(SaveProfile.is_open(data, SECOND)).is_false()
	assert_bool(SaveProfile.is_open(data, "nowhere")).is_false()
	SaveProfile.store_airport(data, FIRST, 9, true, [0, 0, 0])
	assert_bool(SaveProfile.is_open(data, SECOND)).is_true()


func test_every_finished_airport_opens_two() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	for index: int in Catalog.airports().size():
		var open: PackedStringArray = PackedStringArray()
		for id: String in Catalog.airports():
			if SaveProfile.is_open(data, id):
				open.append(id)
		var expected: int = 1 if index == 0 else mini(index + 2, Catalog.airports().size())
		assert_array(Array(open)).is_equal(Array(Catalog.airports().slice(0, expected)))
		SaveProfile.store_airport(data, Catalog.airports()[index], 9, true, [0, 0, 0])


func test_a_new_career_keeps_the_blueprints() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.store_airport(data, FIRST, 3, true, [0, 0, 0])
	SaveProfile.mark_hint(data, "repair")
	SaveProfile.store_blueprints(data, [{"code": "BELOW3-loop"}])
	SaveProfile.start_over(data)
	assert_bool(SaveProfile.has_begun(data, FIRST)).is_false()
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
	assert_array(SaveProfile.blueprints({"blueprints": [1, "x", {"parts": []}]})).is_empty()
	assert_bool(SaveProfile.has_seen_hint({"hints": 4}, "jam")).is_false()


func test_three_careers_do_not_touch_each_other() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.store_airport(data, FIRST, 6, true, [1, 2, 3])
	SaveProfile.mark_hint(data, "repair")
	assert_bool(SaveProfile.has_other_career(data)).is_false()
	SaveProfile.switch_career(data, 2)
	assert_int(SaveProfile.slot(data)).is_equal(2)
	assert_str(SaveProfile.current(data)).is_equal("")
	assert_bool(SaveProfile.has_seen_hint(data, "repair")).is_false()
	SaveProfile.store_airport(data, FIRST, 2, false, [0, 0, 0])
	assert_int(SaveProfile.day(SaveProfile.career_in(data, 0), FIRST)).is_equal(6)
	assert_dict(SaveProfile.career_in(data, 1)).is_empty()
	SaveProfile.switch_career(data, 0)
	assert_int(SaveProfile.day(data, FIRST)).is_equal(6)
	assert_bool(SaveProfile.has_seen_hint(data, "repair")).is_true()
	assert_bool(SaveProfile.has_other_career(data)).is_true()
	SaveProfile.clear_career(data, 2)
	assert_bool(SaveProfile.has_other_career(data)).is_false()
	SaveProfile.clear_career(data, 0)
	assert_str(SaveProfile.current(data)).is_equal("")


func test_a_broken_shelf_reads_as_empty_careers() -> void:
	var data: Dictionary = {"slot": 9, "shelf": ["x", 3]}
	assert_int(SaveProfile.slot(data)).is_equal(SaveProfile.CAREERS - 1)
	assert_dict(SaveProfile.career_in(data, 0)).is_empty()
	SaveProfile.switch_career(data, 1)
	assert_int(SaveProfile.slot(data)).is_equal(1)


## The menu asks every career whether the Model Room is open. That made new ones out of empty ones.
func test_a_question_begins_no_career() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(RoomBook.new(data).is_open()).is_false()
	assert_bool(SaveProfile.has_other_career(data)).is_false()
	assert_dict(data).is_equal(SaveMigrations.defaults())
