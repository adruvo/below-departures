extends GdUnitTestSuite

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


func test_achievements_are_sent_at_once() -> void:
	var backend: SteamBackend = _ready_backend()
	assert_str(backend.backend_name()).is_equal("steam")
	assert_bool(backend.unlock_achievement("ACH")).is_true()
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
