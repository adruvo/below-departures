extends GdUnitTestSuite

## No career is lost, whatever becomes of its files. Every case here once started the airport again
## from day 1, wrote that over the old save, and locked the airports behind it.

const HOME: String = "puddleton"
const WORLD: String = "0_puddleton"

var _airport: Airport


func before_test() -> void:
	Save.use_path(create_temp_dir("career").path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	_airport = Airport.open(HOME, 3)
	_keep_finished()
	Save.finish()


func after_test() -> void:
	Save.finish()
	Save.store.delete_all()


## The airport as somebody has it who has reached a lot there.
func _keep_finished() -> void:
	Career.keep(_airport)
	SaveProfile.store_airport(Save.data, HOME, 23, true, [3, 2, 1], true, 900)
	Save.save_game()


func _text() -> String:
	return FileAccess.get_file_as_string(Save.store.worlds.path_of(WORLD))


func _write(text: String) -> void:
	FileAccess.open(Save.store.worlds.path_of(WORLD), FileAccess.WRITE).store_string(text)


func _written_by_newer_game() -> String:
	var saved: Dictionary = JSON.parse_string(_text())
	var version: String = '"version":%d' % Fields.whole(saved, "version")
	return _text().replace(version, '"version":99')


func _expect_reached() -> void:
	assert_bool(SaveProfile.is_open(Save.data, "alpine_halt")).is_true()
	assert_array(Array(SaveProfile.medals(Save.data, HOME))).is_equal([3, 2, 1])
	assert_bool(SaveProfile.has_star(Save.data, HOME)).is_true()


func test_an_airport_of_a_newer_game_waits_for_the_update() -> void:
	var newer: String = _written_by_newer_game()
	_write(newer)
	assert_object(Career.open_current()).is_null()
	assert_bool(Airport.is_from_newer_game()).is_true()
	assert_str(_text()).is_equal(newer)
	assert_int(SaveProfile.day(Save.data, HOME)).is_equal(23)
	_expect_reached()


## The copy before it is from the older game. Whoever went on with it would lose days.
func test_a_newer_airport_is_not_passed_over_for_an_older_copy() -> void:
	Career.keep(_airport)
	Save.finish()
	_write(_written_by_newer_game())
	assert_int(Save.texts_of(WORLD).size()).is_equal(2)
	assert_object(Career.open_current()).is_null()


func test_starting_again_keeps_the_old_text_and_what_was_reached() -> void:
	_write("half a fi")
	assert_object(Career.open_current()).is_null()
	assert_bool(Airport.is_from_newer_game()).is_false()
	Career.start_again(HOME)
	var fresh: Airport = Career.open_current()
	assert_int(Fields.whole(fresh.sim.books(), "day")).is_equal(1)
	_expect_reached()
	var old: String = Save.store.worlds.folder.path_join(WORLD + ".old1")
	assert_str(FileAccess.get_file_as_string(old)).is_equal("half a fi")


func test_a_damaged_airport_goes_on_from_the_copy_before_it() -> void:
	_airport.order({"do": "open_day"})
	Career.keep(_airport)
	Save.finish()
	_write(_text().left(200))
	var opened: Airport = Career.open_current()
	assert_object(opened).is_not_null()
	assert_bool(opened.is_day()).is_false()


func test_an_airport_without_its_file_is_not_begun_in_silence() -> void:
	DirAccess.remove_absolute(Save.store.worlds.path_of(WORLD))
	assert_object(Career.open_current()).is_null()
	assert_str(Airport.refusal).is_equal("missing")


func test_an_airport_that_has_broken_down_is_never_written() -> void:
	var before: String = _text()
	var stops: Array[int] = [0]
	_airport.broke_down.connect(func() -> void: stops[0] += 1)
	_airport.order({"do": "open_day"})
	_airport.sim.break_down()
	_airport.run(1)
	_airport.run(1)
	assert_int(stops[0]).is_equal(1)
	assert_bool(_airport.has_broken_down()).is_true()
	assert_str(_airport.order({"do": "undo"})).is_equal("broken")
	Session.keep(_airport)
	Save.finish()
	assert_str(_text()).is_equal(before)
	assert_str(_airport.sim.failure()).contains("break down")


func test_the_careers_have_files_of_their_own() -> void:
	SaveProfile.switch_career(Save.data, 1)
	assert_object(Career.open_current()).is_not_null()
	Career.keep(Airport.open(HOME, 8))
	Save.clear_worlds(0)
	assert_array(Array(Save.store.worlds.names())).is_equal(["1_puddleton"])


func test_an_older_profile_gives_each_airport_its_file() -> void:
	var text: String = _text()
	Save.store.delete_all()
	var old: Dictionary = {
		"version": 2,
		"slot": 0,
		"current": HOME,
		"airports": {HOME: {"world": text, "day": 1, "finished": true, "medals": [1, 1, 1]}},
	}
	FileAccess.open(Save.store.path, FileAccess.WRITE).store_string(JSON.stringify(old))
	Save.load_game()
	assert_str(Career.open_current().sim.save_text()).is_equal(text)
	assert_bool(Save.data.has("worlds")).is_false()
	Save.finish()
	Save.load_game()
	assert_bool(SaveProfile.is_finished(Save.data, HOME)).is_true()


func test_the_next_airport_knows_what_was_said_here() -> void:
	SaveProfile.store_memory(Save.data, {"flags": ["waved"], "seen": ["quiet_seen"]})
	SaveProfile.store_memory(Save.data, {"flags": ["waved", "paid"], "seen": []})
	SaveProfile.open_airport(Save.data, "alpine_halt")
	var books: Dictionary = Career.open_current().sim.books()
	assert_array(Fields.list(books, "flags")).contains_exactly_in_any_order(["waved", "paid"])
	assert_array(Fields.list(books, "seen")).is_equal(["quiet_seen"])
	# Another career has heard nothing of it, and finds it again when it comes back.
	SaveProfile.switch_career(Save.data, 1)
	assert_array(Fields.list(SaveProfile.memory(Save.data), "flags")).is_empty()
	SaveProfile.switch_career(Save.data, 0)
	assert_array(Fields.list(SaveProfile.memory(Save.data), "flags")).has_size(2)
