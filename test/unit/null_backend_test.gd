extends GdUnitTestSuite

const PLAN: PackedByteArray = [5, 6, 7]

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
	assert_bool(base.submit_score("daily_1", 5, PLAN)).is_false()
	assert_bool(base.ask_for_board("daily_1")).is_false()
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


func test_what_a_moment_earned_is_written_in_the_next_frame() -> void:
	var backend: NullBackend = _backend(_path)
	backend.unlock_achievement("ACH_A")
	backend.unlock_achievement("ACH_B")
	assert_bool(_backend(_path).is_achievement_unlocked("ACH_A")).is_false()
	backend.tick()
	assert_bool(_backend(_path).is_achievement_unlocked("ACH_A")).is_true()
	assert_bool(_backend(_path).is_achievement_unlocked("ACH_B")).is_true()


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


func _scores_on(backend: NullBackend, board: String) -> Array:
	var scores: Array = []
	var take: Callable = func(_board: String, rows: Array[Dictionary]) -> void:
		for row: Dictionary in rows:
			assert_int(row["rank"]).is_equal(scores.size() + 1)
			assert_array(row["plan"]).is_equal(PLAN)
			scores.append(row["score"])
	backend.board_arrived.connect(take)
	assert_bool(backend.ask_for_board(board)).is_true()
	backend.board_arrived.disconnect(take)
	return scores


func test_the_own_board_keeps_the_best_tries_over_a_restart() -> void:
	var backend: NullBackend = _backend(_path)
	assert_array(_scores_on(backend, "daily_1")).is_empty()
	for score: int in [300, 900, 100, 500]:
		backend.submit_score("daily_1", score, PLAN)
	assert_array(_scores_on(_backend(_path), "daily_1")).is_equal([900, 500, 300, 100])
	for score: int in range(1000, 1020):
		backend.submit_score("daily_1", score, PLAN)
	assert_int(_scores_on(backend, "daily_1").size()).is_equal(NullBackend.MOST_ROWS)


func test_old_boards_are_forgotten_and_broken_ones_are_empty() -> void:
	var backend: NullBackend = _backend(_path)
	for day: int in NullBackend.MOST_BOARDS + 1:
		backend.submit_score("daily_%d" % day, 50, PLAN)
	assert_array(_scores_on(backend, "daily_0")).is_empty()
	assert_array(_scores_on(backend, "daily_1")).is_equal([50])
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(
		'{"boards": {"daily_1": "many", "daily_2": [{"score": 7, "plan": "BQYH"}, "x", null]}}'
	)
	file.close()
	assert_array(_scores_on(_backend(_path), "daily_1")).is_empty()
	assert_array(_scores_on(_backend(_path), "daily_2")).is_equal([7])
