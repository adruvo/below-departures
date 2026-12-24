extends GdUnitTestSuite

const FIXTURES: String = "res://test/fixtures/saves/"

var _dir: String
var _path: String


func before_test() -> void:
	_dir = create_temp_dir("save_store")
	_path = _dir.path_join("save.json")
	SaveStore.new(_path).delete_all()


func _store_with(fixture: String) -> SaveStore:
	DirAccess.copy_absolute(FIXTURES + fixture, _path)
	return SaveStore.new(_path)


func _play_until(data: Dictionary, day: int) -> void:
	SaveProfile.store_airport(data, "puddleton", day, false, [0, 0, 0])


## Writes the profile as the game does. True when it is on the disk.
func _save(store: SaveStore, data: Dictionary) -> bool:
	return _write(store.path, SaveStore.text_of(data))


func _write(path: String, text: String) -> bool:
	var scribe: Scribe = Scribe.new()
	scribe.write(ProjectSettings.globalize_path(path), text)
	scribe.finish()
	return scribe.problems().is_empty()


func _day(data: Dictionary) -> int:
	return SaveProfile.day(data, "puddleton")


func _read_json(file_path: String) -> Dictionary:
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	return parsed


func test_missing_file_gives_defaults() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.NEW)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)


func test_fixture_v1_loads() -> void:
	var store: SaveStore = _store_with("v1.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_str(SaveProfile.current(data)).is_equal("alpine_halt")
	assert_int(SaveProfile.day(data, "puddleton")).is_equal(4)
	assert_bool(SaveProfile.is_finished(data, "puddleton")).is_true()
	assert_array(Array(SaveProfile.medals(data, "puddleton"))).is_equal([2, 1, 0])
	assert_int(SaveProfile.blueprints(data).size()).is_equal(1)
	assert_bool(SaveProfile.has_seen_hint(data, "repair")).is_true()


func test_fixture_v2_loads_with_the_careers_on_the_shelf() -> void:
	var store: SaveStore = _store_with("v2.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_int(SaveProfile.slot(data)).is_equal(1)
	assert_int(SaveProfile.day(data, "puddleton")).is_equal(4)
	assert_int(SaveProfile.day(SaveProfile.career_in(data, 0), "puddleton")).is_equal(9)


func test_fixture_v3_loads() -> void:
	var store: SaveStore = _store_with("v3.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_int(SaveProfile.day(data, "alpine_halt")).is_equal(2)
	assert_bool(SaveProfile.has_begun_daily(data, 20800)).is_true()
	assert_int(SaveProfile.day(SaveProfile.career_in(data, 0), "puddleton")).is_equal(9)


func test_fixture_v4_loads() -> void:
	var store: SaveStore = _store_with("v4.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.OK)
	var saved: Array[Dictionary] = SaveProfile.blueprints(data)
	assert_int(saved.size()).is_equal(1)
	assert_dict(ShareCode.read(str(saved[0]["code"]), "blueprint")).contains_keys(["parts"])


func test_every_version_has_a_fixture() -> void:
	for version: int in range(1, SaveMigrations.CURRENT_VERSION + 1):
		assert_bool(FileAccess.file_exists(FIXTURES + "v%d.json" % version)).is_true()


func test_round_trip() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	_play_until(data, 12)
	assert_bool(_save(store, data)).is_true()
	var loaded: Dictionary = SaveStore.new(_path).load_data()
	assert_int(_day(loaded)).is_equal(12)
	assert_bool(FileAccess.file_exists(_path + ".tmp")).is_false()


func test_save_writes_current_version_even_if_data_says_otherwise() -> void:
	var store: SaveStore = SaveStore.new(_path)
	_save(store, {"version": 1, "hints": []})
	assert_int(SaveMigrations.version_of(_read_json(_path))).is_equal(
		SaveMigrations.CURRENT_VERSION
	)


func test_second_save_keeps_previous_as_backup() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	_play_until(data, 1)
	_save(store, data)
	assert_bool(FileAccess.file_exists(_path + SaveStore.BACKUP)).is_false()
	_play_until(data, 2)
	_save(store, data)
	assert_int(_day(_read_json(_path + SaveStore.BACKUP))).is_equal(1)
	assert_int(_day(store.load_data())).is_equal(2)


func test_corrupt_main_recovers_from_backup() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	_play_until(data, 7)
	_save(store, data)
	_play_until(data, 8)
	_save(store, data)
	DirAccess.copy_absolute(FIXTURES + "corrupt.json", _path)
	var loaded: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(_day(loaded)).is_equal(7)
	assert_bool(FileAccess.file_exists(_path + SaveStore.CORRUPT)).is_true()
	assert_bool(FileAccess.file_exists(_path)).is_false()


func test_corrupt_main_without_backup_resets() -> void:
	var store: SaveStore = _store_with("corrupt.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)
	assert_int(_day(data)).is_equal(1)
	assert_bool(FileAccess.file_exists(_path + SaveStore.CORRUPT)).is_true()


func test_non_object_json_counts_as_corrupt() -> void:
	var store: SaveStore = _store_with("not_object.json")
	store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)


func test_empty_file_counts_as_corrupt() -> void:
	FileAccess.open(_path, FileAccess.WRITE).close()
	var store: SaveStore = SaveStore.new(_path)
	store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)


func test_missing_main_uses_backup() -> void:
	DirAccess.copy_absolute(FIXTURES + "v1.json", _path + ".bak")
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(_day(data)).is_equal(4)


func test_newer_version_is_set_aside_not_destroyed() -> void:
	var store: SaveStore = _store_with("newer.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_NEWER_VERSION)
	assert_int(_day(data)).is_equal(1)
	assert_int(SaveMigrations.version_of(_read_json(_path + SaveStore.NEWER))).is_equal(99)


func test_a_newer_version_comes_back_with_the_update() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	_play_until(data, 12)
	_save(store, data)
	_write(store.worlds.path_of("0_puddleton"), "of day 12")
	# An older game finds a version it does not know and starts anew beside it.
	var newer: String = FileAccess.get_file_as_string(_path).replace(
		'"version": %d' % SaveMigrations.CURRENT_VERSION, '"version": 99'
	)
	_write(_path, newer)
	_play_until(store.load_data(), 2)
	assert_array(Array(store.worlds.names())).is_empty()
	_save(store, SaveMigrations.defaults())
	_write(store.worlds.path_of("0_puddleton"), "of day 2")
	# The update knows it.
	_write(_path + SaveStore.NEWER, newer.replace('"version": 99', '"version": 1'))
	assert_int(_day(store.load_data())).is_equal(12)
	assert_str(store.worlds.texts("0_puddleton")[0]).is_equal("of day 12")
	assert_bool(FileAccess.file_exists(_path + SaveStore.NEWER)).is_false()
	assert_bool(FileAccess.file_exists(_path + SaveStore.OLDER)).is_true()


func test_a_lost_profile_is_put_together_from_the_airports() -> void:
	var store: SaveStore = _store_with("corrupt.json")
	var books: Dictionary = {"day": 9, "finished": true, "medals": [1, 2, 3], "carried": 40}
	_write(store.worlds.path_of("0_puddleton"), JSON.stringify({"books": books}))
	books["day"] = 3
	_write(store.worlds.path_of("2_puddleton"), JSON.stringify({"books": books}))
	_write(store.worlds.path_of("0_nowhere"), JSON.stringify({"books": books}))
	_write(store.worlds.path_of("daily"), "{}")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.REBUILT)
	assert_int(_day(data)).is_equal(9)
	assert_bool(SaveProfile.is_open(data, "alpine_halt")).is_true()
	assert_array(Array(SaveProfile.medals(data, "puddleton"))).is_equal([1, 2, 3])
	assert_int(_day(SaveProfile.career_in(data, 2))).is_equal(3)


func test_save_creates_missing_directory() -> void:
	var nested: SaveStore = SaveStore.new(_dir.path_join("deep/er/save.json"))
	assert_bool(_save(nested, SaveMigrations.defaults())).is_true()
	assert_bool(FileAccess.file_exists(nested.path)).is_true()
	nested.delete_all()


func test_delete_all_removes_every_file() -> void:
	var store: SaveStore = SaveStore.new(_path)
	_save(store, SaveMigrations.defaults())
	_save(store, SaveMigrations.defaults())
	store.delete_all()
	assert_bool(FileAccess.file_exists(_path)).is_false()
	assert_bool(FileAccess.file_exists(_path + SaveStore.BACKUP)).is_false()
