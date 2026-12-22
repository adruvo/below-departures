extends SceneTree
## Integration check against the real Steam client. Not part of CI.
## Run: tools\steam_check.cmd   (app id from GameConfig.STEAM_APP_ID)
##
## Uses the same path as the game (the Platform autoload and its SteamBackend) and an
## achievement of Valve's test app 480 (Spacewar). It changes nothing for good: the achievement
## is cleared again. It never prints the Steam id or the player's name.

const ACHIEVEMENT: String = "ACH_WIN_ONE_GAME"

var _started: bool = false
var _passed: int = 0
var _failed: int = 0
var _skipped: int = 0
var _backend: PlatformBackend


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var platform: Node = root.get_node_or_null("Platform")
	var found: Variant = platform.get("backend") if platform != null else null
	if not found is SteamBackend:
		_fail("init", "Platform.backend is not SteamBackend. Is Steam running and logged in?")
		_finish()
		return
	_backend = found
	_pass("init", "steamInitEx ok, app %d" % GameConfig.STEAM_APP_ID)
	_check_achievement()
	_check_presence()
	_skip("overlay", "the store page needs the overlay of a game that Steam started")
	_finish()


func _check_achievement() -> void:
	if _backend.is_achievement_unlocked(ACHIEVEMENT):
		_pass("achievement", "getAchievement read %s (already unlocked, left alone)" % ACHIEVEMENT)
		return
	var set_ok: bool = _backend.unlock_achievement(ACHIEVEMENT)
	var unlocked: bool = _backend.is_achievement_unlocked(ACHIEVEMENT)
	var steam: Object = Engine.get_singleton(PlatformFactory.STEAM_CLASS)
	steam.call("clearAchievement", ACHIEVEMENT)
	steam.call("storeStats")
	_check(
		"achievement",
		set_ok and unlocked and not _backend.is_achievement_unlocked(ACHIEVEMENT),
		"set, read and cleared %s" % ACHIEVEMENT
	)


func _check_presence() -> void:
	var ok: bool = _backend.set_rich_presence("status", "Integration check")
	_backend.clear_rich_presence()
	_check("rich presence", ok, "setRichPresence, clearRichPresence")


func _check(step: String, ok: bool, detail: String) -> void:
	if ok:
		_pass(step, detail)
	else:
		_fail(step, detail)


func _pass(step: String, detail: String) -> void:
	_passed += 1
	print("PASS  %-22s %s" % [step, detail])


func _fail(step: String, detail: String) -> void:
	_failed += 1
	print("FAIL  %-22s %s" % [step, detail])


func _skip(step: String, detail: String) -> void:
	_skipped += 1
	print("SKIP  %-22s %s" % [step, detail])


func _finish() -> void:
	if _backend != null:
		_backend.shutdown()
		print("PASS  %-22s %s" % ["shutdown", "storeStats, steamShutdown"])
	print("")
	print("Steam check: %d passed, %d failed, %d not checkable here" % [_passed, _failed, _skipped])
	quit(1 if _failed > 0 else 0)
