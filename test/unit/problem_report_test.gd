extends GdUnitTestSuite

var _dir: String


func before_test() -> void:
	_dir = create_temp_dir("reports")


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _store() -> SaveStore:
	var store: SaveStore = SaveStore.new(_dir.path_join("save.json"))
	store.delete_all()
	return store


func test_a_report_has_the_log_the_save_and_the_orders() -> void:
	var store: SaveStore = _store()
	_write(store.path, '{"version": 4}')
	_write(store.worlds.path_of("0_puddleton"), "as it is")
	_write(store.worlds.morning_of("0_puddleton"), "as it was")
	var airport: Airport = Airport.open("puddleton", 5)
	assert_str(airport.order({"do": "open_day"})).is_empty()
	var folder: String = ProblemReport.make(
		store, airport.sim.orders_text(), _dir.path_join("reports")
	)
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	for file: String in ["about.txt", "save.json", "0_puddleton.json", "0_puddleton.morning"]:
		assert_array(files).contains([file])
	var orders: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(folder.path_join("orders.json"))
	)
	assert_int(Fields.whole(orders, "seed")).is_equal(5)
	assert_array(Fields.list(orders, "commands")).has_size(1)
	var about: String = FileAccess.get_file_as_string(folder.path_join("about.txt"))
	assert_str(about).contains(Build.text()).contains(SimWorld.version())


func test_nobody_can_be_recognised_by_a_report() -> void:
	var home: String = OS.get_environment("USERPROFILE" if OS.has_feature("windows") else "HOME")
	var store: SaveStore = _store()
	_write(store.path, JSON.stringify({"a": home + "/x", "b": home.replace("\\", "/") + "/y"}))
	var folder: String = ProblemReport.make(store, "", _dir.path_join("reports"))
	for file: String in DirAccess.get_files_at(folder):
		var text: String = FileAccess.get_file_as_string(folder.path_join(file))
		assert_bool(text.containsn(home)).is_false()
		assert_bool(text.containsn(home.c_escape())).is_false()
		assert_bool(text.containsn(home.replace("\\", "/"))).is_false()
	var saved: String = FileAccess.get_file_as_string(folder.path_join("save.json"))
	assert_int(saved.count(ProblemReport.NOBODY)).is_equal(2)


func test_words_are_taken_out_in_any_case() -> void:
	var secrets: PackedStringArray = ["C:/Users/Ann", "Ann"]
	var text: String = ProblemReport.without("at c:/users/ann/x and ANN", secrets)
	assert_str(text).is_equal("at <somebody>/x and <somebody>")


func test_only_the_last_reports_are_kept() -> void:
	var root: String = _dir.path_join("many")
	for number: int in 8:
		_write(root.path_join("2020-01-0%d/about.txt" % number), "old")
	var folder: String = ProblemReport.make(_store(), "", root)
	var kept: PackedStringArray = DirAccess.get_directories_at(root)
	assert_array(kept).has_size(ProblemReport.KEPT)
	assert_array(kept).contains([folder.get_file(), "2020-01-07"])


func test_a_game_that_did_not_close_is_noticed_once() -> void:
	var was: bool = LastRun.ended_badly
	var mark: String = _dir.path_join("running")
	LastRun.end(mark)
	LastRun.begin(mark)
	assert_bool(LastRun.ended_badly).is_false()
	LastRun.begin(mark)
	assert_bool(LastRun.ended_badly).is_true()
	LastRun.end(mark)
	LastRun.begin(mark)
	assert_bool(LastRun.ended_badly).is_false()
	LastRun.end(mark)
	LastRun.ended_badly = was


func test_a_build_says_what_it_was_made_of() -> void:
	assert_str(Build.text()).starts_with(
		str(ProjectSettings.get_setting("application/config/version"))
	)
	assert_str(Build.commit()).is_not_empty()
