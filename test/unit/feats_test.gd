extends GdUnitTestSuite

## What earns an achievement, on real days of the first airport.

const TABLE: String = "res://store/achievements.csv"

var _airport: Airport
var _feats: Feats
var _earned: PackedStringArray = PackedStringArray()


func before_test() -> void:
	Session.play_career()
	_earned.clear()


func after_test() -> void:
	Session.play_career()


func _watch(airport: Airport) -> void:
	_airport = airport
	_feats = Feats.new()
	_feats.earned.connect(func(achievement: String) -> void: _earned.append(achievement))
	_feats.set_up(airport)


func _play_day() -> void:
	SolverBot.prepare(_airport.sim)
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	while _airport.is_day():
		_airport.run(Airport.TICKS_PER_SECOND)


func test_a_first_day_without_a_lost_bag_earns_two() -> void:
	_watch(Airport.open("alpine_halt", 7))
	_play_day()
	assert_array(Array(_earned)).contains([Achievement.FIRST_DAY, Achievement.CLEAN_DAY])
	assert_array(Array(_earned)).not_contains([Achievement.FOUND_IT, Achievement.TOWER])


func test_each_comes_once() -> void:
	_watch(Airport.open("puddleton", 7))
	for count: int in 3:
		_airport.happened.emit(_delivered("pouch", 9999))
	assert_array(Array(_earned)).is_equal([Achievement.POUCH])


func test_only_a_very_fast_bag_is_an_express() -> void:
	_watch(Airport.open("puddleton", 7))
	_airport.happened.emit(_delivered("cabin", 8 * Airport.TICKS_PER_SECOND))
	assert_array(Array(_earned)).is_empty()
	_airport.happened.emit(_delivered("cabin", 6 * Airport.TICKS_PER_SECOND))
	assert_array(Array(_earned)).is_equal([Achievement.EXPRESS])


func test_a_guest_earns_the_visit_and_nothing_else() -> void:
	Session.kind = Session.Kind.GUEST
	_watch(Airport.open("puddleton", 7))
	_airport.happened.emit(_delivered("pouch", 20))
	assert_array(Array(_earned)).is_equal([Achievement.VISIT])


func test_the_schedule_of_a_day_earns_its_own() -> void:
	Session.play_daily(20000)
	_watch(Airport.open("puddleton", 7))
	_airport.happened.emit({"type": "day_ended", "day": 1})
	assert_array(Array(_earned)).is_equal([Achievement.DAILY])


func test_the_goal_belongs_to_its_airport() -> void:
	_watch(Airport.open("fogmoor", 7))
	_airport.happened.emit({"type": "goal_reached", "day": 1})
	assert_array(Array(_earned)).is_equal([Catalog.achievement("fogmoor")])


func test_every_airport_has_one_and_no_name_comes_twice() -> void:
	for id: String in Catalog.airports():
		assert_bool(Achievement.all().has(Catalog.achievement(id))).is_true()
	var names: Dictionary[String, bool] = {}
	for achievement: String in Achievement.all():
		assert_bool(names.has(achievement)).override_failure_message(achievement).is_false()
		names[achievement] = true


func test_the_table_for_steamworks_has_words_for_every_one() -> void:
	var file: FileAccess = FileAccess.open(TABLE, FileAccess.READ)
	assert_object(file).is_not_null()
	var names: PackedStringArray = PackedStringArray()
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2:
			continue
		names.append(row[0])
		for column: int in range(1, 5):
			assert_str(row[column]).override_failure_message(row[0]).is_not_empty()
	names.sort()
	var expected: PackedStringArray = Achievement.all()
	expected.sort()
	assert_array(Array(names)).is_equal(Array(expected))


func _delivered(bag: String, ticks: int) -> Dictionary:
	return {
		"type": "delivered", "flight": 0, "bag": bag, "serial": 1, "cell": [0, 0], "ticks": ticks
	}
