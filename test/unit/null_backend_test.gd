extends GdUnitTestSuite

var _path: String


func before_test() -> void:
	_path = create_temp_dir("null_backend").path_join("platform.json")
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _backend(path: String = "") -> NullBackend:
	var backend: NullBackend = NullBackend.new(path)
	backend.initialize()
	return backend


func test_base_interface_is_inert() -> void:
	var base: PlatformBackend = PlatformBackend.new()
	assert_bool(base.initialize()).is_false()
	assert_str(base.backend_name()).is_equal("base")
	assert_bool(base.unlock_achievement("A")).is_false()
	assert_bool(base.is_achievement_unlocked("A")).is_false()
	assert_bool(base.open_store_page()).is_false()
	assert_bool(base.set_rich_presence("status", "x")).is_false()
	base.clear_rich_presence()
	base.tick()
	base.shutdown()


func test_achievements_survive_a_restart() -> void:
	var backend: NullBackend = _backend(_path)
	assert_str(backend.backend_name()).is_equal("null")
	assert_bool(backend.is_achievement_unlocked("ACH")).is_false()
	assert_bool(backend.unlock_achievement("ACH")).is_true()
	backend.shutdown()
	assert_bool(_backend(_path).is_achievement_unlocked("ACH")).is_true()
	assert_bool(_backend(_path).is_achievement_unlocked("OTHER")).is_false()


func test_broken_file_starts_empty() -> void:
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("[1, 2")
	file.close()
	assert_bool(_backend(_path).is_achievement_unlocked("ACH")).is_false()


func test_rich_presence_is_kept_for_reading() -> void:
	var backend: NullBackend = _backend()
	assert_bool(backend.set_rich_presence("status", "Day 3")).is_true()
	assert_dict(backend.rich_presence()).is_equal({"status": "Day 3"})
	backend.clear_rich_presence()
	assert_dict(backend.rich_presence()).is_empty()
