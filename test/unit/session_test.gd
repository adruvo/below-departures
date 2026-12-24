extends GdUnitTestSuite

## What is played beside the career: the schedule of a day and a visit with a code. Neither may
## leave a trace in the career.

const DATE: int = 20800


func before_test() -> void:
	Save.use_path(create_temp_dir("session").path_join("save.json"))
	Save.store.delete_all()


func after_test() -> void:
	Session.play_career()


func test_everybody_gets_the_same_schedule() -> void:
	var one: Airport = Airport.open_daily(DATE)
	var other: Airport = Airport.open_daily(DATE)
	assert_str(one.sim.save_text()).is_equal(other.sim.save_text())
	assert_str(one.id).is_equal(Airport.daily_id(DATE))
	assert_int(Fields.whole(one.map, "goal")).is_between(6, 9)
	assert_int(Fields.list(one.sim.books(), "signed").size()).is_equal(
		Fields.whole(one.map, "goal")
	)


func test_every_airport_has_its_day_within_a_round() -> void:
	var seen: Dictionary[String, bool] = {}
	var count: int = GameConfig.AIRPORTS.size()
	var first: int = DATE - DATE % count
	for day: int in count:
		seen[Airport.daily_id(first + day)] = true
	assert_int(seen.size()).is_equal(count)


func test_a_schedule_goes_on_where_it_was_left_and_only_on_its_day() -> void:
	Session.play_daily(DATE)
	var airport: Airport = Session.open()
	airport.order({"do": "open_day"})
	airport.run(200)
	Session.keep(airport)
	assert_str(Session.open().sim.save_text()).is_equal(airport.sim.save_text())
	assert_bool(SaveProfile.has_begun_daily(Save.data, DATE + 1)).is_false()
	assert_str(SaveProfile.current(Save.data)).is_empty()


func test_after_the_evening_the_hall_is_empty_again() -> void:
	Session.play_daily(DATE)
	var airport: Airport = Session.open()
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(200)
	Session.keep(airport)
	assert_bool(SaveProfile.has_begun_daily(Save.data, DATE)).is_false()
	assert_int(Fields.whole(Session.open().sim.books(), "day")).is_equal(1)


func test_the_same_machine_can_begin_the_day_once_more() -> void:
	Session.play_daily(DATE)
	var airport: Airport = Session.open()
	airport.let_bot_prepare()
	var machine: int = _tiles(airport)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(200)
	Session.keep(airport)
	Session.play_daily(DATE, true)
	var again: Airport = Session.open()
	assert_int(_tiles(again)).is_equal(machine)
	assert_int(Fields.whole(again.sim.books(), "day")).is_equal(1)
	Session.play_daily(DATE)
	assert_int(_tiles(Session.open())).is_equal(0)


func _tiles(airport: Airport) -> int:
	return airport.sim.parts_in(Rect2i(Vector2i.ZERO, airport.size)).size()


func test_a_visit_opens_the_same_machine_and_is_never_saved() -> void:
	var home: Airport = Airport.open("puddleton", 4)
	Session.visit(ShareCode.of_airport(home))
	var guest: Airport = Session.open()
	assert_str(guest.id).is_equal("puddleton")
	assert_str(ShareCode.of_airport(guest)).is_equal(ShareCode.of_airport(home))
	Session.keep(guest)
	assert_str(SaveProfile.current(Save.data)).is_empty()
	assert_bool(Session.is_career()).is_false()


func test_a_broken_code_leads_back_to_the_career() -> void:
	Session.visit("BELOW1-nonsense")
	assert_str(Session.open().id).is_equal("puddleton")
	assert_bool(Session.is_career()).is_true()


func test_a_schedule_that_cannot_be_read_begins_again_and_is_kept() -> void:
	Session.play_daily(DATE)
	var airport: Airport = Session.open()
	airport.order({"do": "open_day"})
	Session.keep(airport)
	Save.finish()
	var path: String = Save.store.worlds.path_of(WorldFiles.DAILY)
	FileAccess.open(path, FileAccess.WRITE).store_string("half a fi")
	assert_bool(Session.open().is_day()).is_false()
	assert_str(FileAccess.get_file_as_string(path.replace(".json", ".old1"))).is_equal("half a fi")
