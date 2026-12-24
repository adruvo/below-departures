extends GdUnitTestSuite

const PLAN: PackedByteArray = [5, 6, 7]

var _steam: FakeSteam
var _opened: Array[String] = []


func before_test() -> void:
	_steam = FakeSteam.new()
	_opened = []


func _ready_backend() -> SteamBackend:
	var backend: SteamBackend = SteamBackend.new(_steam, 480)
	backend.initialize()
	return backend


func _on_url(url: String) -> void:
	_opened.append(url)


func test_init_app_id_is_left_to_steam_when_steam_started_the_game() -> void:
	assert_int(SteamBackend.init_app_id(480, "")).is_equal(480)
	assert_int(SteamBackend.init_app_id(480, "2000000")).is_equal(0)
	assert_int(SteamBackend.init_app_id(480, "junk")).is_equal(480)


func test_initialize_fails_when_steam_is_not_running() -> void:
	_steam.init_status = 2
	assert_bool(SteamBackend.new(_steam, 480).initialize()).is_false()
	assert_bool(SteamBackend.new(null, 480).initialize()).is_false()


func test_calls_before_init_are_safe() -> void:
	var backend: SteamBackend = SteamBackend.new(_steam, 480)
	assert_bool(backend.unlock_achievement("A")).is_false()
	assert_bool(backend.is_achievement_unlocked("A")).is_false()
	assert_bool(backend.open_store_page()).is_false()
	assert_bool(backend.set_rich_presence("status", "x")).is_false()
	backend.clear_rich_presence()
	backend.tick()
	backend.shutdown()
	assert_array(Array(_steam.calls)).is_empty()
	assert_int(_steam.callbacks_run).is_equal(0)


func test_achievements_of_one_moment_are_sent_together_in_the_next_frame() -> void:
	var backend: SteamBackend = _ready_backend()
	assert_str(backend.backend_name()).is_equal("steam")
	assert_bool(backend.unlock_achievement("ACH")).is_true()
	assert_bool(backend.unlock_achievement("ACH_2")).is_true()
	assert_int(_steam.calls.count("storeStats")).is_equal(0)
	backend.tick()
	assert_int(_steam.calls.count("storeStats")).is_equal(1)
	assert_bool(backend.unlock_achievement("ACH")).is_true()
	backend.tick()
	assert_int(_steam.calls.count("storeStats")).is_equal(1)
	assert_bool(backend.is_achievement_unlocked("ACH")).is_true()
	assert_bool(backend.is_achievement_unlocked("OTHER")).is_false()


func test_shutdown_happens_once() -> void:
	var backend: SteamBackend = _ready_backend()
	backend.tick()
	assert_int(_steam.callbacks_run).is_equal(1)
	backend.shutdown()
	backend.shutdown()
	assert_int(_steam.calls.count("steamShutdown")).is_equal(1)


func test_store_page_uses_the_overlay_or_the_browser() -> void:
	var backend: SteamBackend = _ready_backend()
	backend.open_url = _on_url
	assert_bool(backend.open_store_page()).is_true()
	assert_array(_opened).is_equal(["https://store.steampowered.com/app/480"])
	_steam.overlay_enabled = true
	backend.open_store_page()
	assert_int(_opened.size()).is_equal(1)
	assert_bool(_steam.calls.has("overlay:480")).is_true()


func test_rich_presence() -> void:
	var backend: SteamBackend = _ready_backend()
	assert_bool(backend.set_rich_presence("steam_display", "#Playing_puddleton")).is_true()
	assert_str(_steam.rich_presence["steam_display"]).is_equal("#Playing_puddleton")
	backend.clear_rich_presence()
	assert_dict(_steam.rich_presence).is_empty()


func _watch(backend: PlatformBackend) -> Array:
	var seen: Array = []
	backend.board_arrived.connect(
		func(board: String, rows: Array[Dictionary]) -> void: seen.append([board, rows])
	)
	return seen


func test_a_score_is_on_the_board_that_is_shown_after_it() -> void:
	var backend: SteamBackend = _ready_backend()
	var seen: Array = _watch(backend)
	_steam.points = {3: 900, 4: 100}
	_steam.shared = {31: PackedByteArray([3, 1])}
	_steam.attached = {3: 31, 4: 77}
	assert_bool(backend.submit_score("daily_5", 500, PLAN)).is_true()
	assert_bool(backend.ask_for_board("daily_5")).is_true()
	assert_int(seen.size()).is_equal(1)
	assert_str(seen[0][0]).is_equal("daily_5")
	var rows: Array = seen[0][1]
	assert_int(rows.size()).is_equal(3)
	assert_dict(rows[1]).is_equal(
		{"rank": 2, "name": "player 7", "score": 500, "is_me": true, "plan": PLAN}
	)
	assert_array(rows[0]["plan"]).is_equal(PackedByteArray([3, 1]))
	assert_array(rows[2]["plan"]).is_empty()
	assert_bool(rows[0]["is_me"]).is_false()
	assert_bool(_steam.calls.has("find:daily_5:2:1")).is_true()


func test_who_is_far_behind_sees_their_own_line_below_the_best() -> void:
	var backend: SteamBackend = _ready_backend()
	var seen: Array = _watch(backend)
	for id: int in range(100, 130):
		_steam.points[id] = 1000 + id
	backend.submit_score("daily_5", 10, PLAN)
	backend.ask_for_board("daily_5")
	var rows: Array = seen[0][1]
	assert_int(rows.size()).is_equal(SteamBoards.ROWS + 1)
	assert_int(rows[-1]["rank"]).is_equal(31)
	assert_bool(rows[-1]["is_me"]).is_true()


func test_a_worse_try_leaves_the_plan_of_the_better_one() -> void:
	var backend: SteamBackend = _ready_backend()
	var seen: Array = _watch(backend)
	backend.submit_score("daily_5", 500, PLAN)
	backend.submit_score("daily_5", 200, PackedByteArray([1]))
	backend.ask_for_board("daily_5")
	assert_int(seen[0][1][0]["score"]).is_equal(500)
	assert_array(seen[0][1][0]["plan"]).is_equal(PLAN)


func test_a_score_without_a_cloud_has_no_plan() -> void:
	var backend: SteamBackend = _ready_backend()
	var seen: Array = _watch(backend)
	_steam.has_cloud = false
	backend.submit_score("daily_5", 500, PLAN)
	backend.ask_for_board("daily_5")
	assert_array(seen[0][1][0]["plan"]).is_empty()


func test_there_is_no_board_without_steam() -> void:
	var backend: SteamBackend = SteamBackend.new(_steam, 480)
	assert_bool(backend.submit_score("daily_5", 1, PLAN)).is_false()
	assert_bool(backend.ask_for_board("daily_5")).is_false()
