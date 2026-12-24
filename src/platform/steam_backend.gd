class_name SteamBackend
extends PlatformBackend
## Adapter for the GodotSteam GDExtension 4.24 (https://godotsteam.com, Steamworks SDK 1.65).
##
## The Steam singleton is passed in as a plain Object and only reached through call(), so
## this file compiles and is unit tested without the extension (test/fixtures/fake_steam.gd
## mirrors the real method signatures). tools\steam_check.cmd runs it against the real Steam
## client; docs/steam-integration.md lists what that run verified.
## Cloud saves are Steam Auto-Cloud (configured in Steamworks, no code).

## Steam.SteamAPIInitResult.STEAM_API_INIT_RESULT_OK
const INIT_OK: int = 0
const STORE_URL: String = "https://store.steampowered.com/app/%d"
## Steam sets this for a game it starts. Then the app id comes from Steam (full game, demo).
const APP_ID_ENVIRONMENT: String = "SteamAppId"

## Opens a web address when the overlay is not there. Tests replace it.
var open_url: Callable = OS.shell_open

var _steam: Object
var _app_id: int
var _ready: bool = false
## An achievement was set and Steam has not been told to keep it.
var _is_earned: bool = false
var _boards: SteamBoards


func _init(steam_singleton: Object, app_id: int) -> void:
	_steam = steam_singleton
	_app_id = app_id


func backend_name() -> String:
	return "steam"


func initialize() -> bool:
	if _steam == null:
		return false
	# steamInitEx(app_id, embed_callbacks). With an app id GodotSteam sets the SteamAppId
	# environment itself, so development runs need no steam_appid.txt. 0 keeps the id Steam
	# gave the process. Callbacks are not embedded: tick() pumps them.
	var response: Variant = _steam.call("steamInitEx", init_app_id(_app_id), false)
	if not response is Dictionary:
		return false
	var result: Dictionary = response
	var status: int = result.get("status", -1)
	if status != INIT_OK:
		print("Steam not used: %s" % str(result.get("verbal", "unknown")))
		return false
	_ready = true
	_boards = SteamBoards.new(_steam)
	_boards.arrived.connect(board_arrived.emit)
	return true


## The id to give steamInitEx: 0 when Steam started the process and already set the id.
static func init_app_id(app_id: int, environment_value: String = "?") -> int:
	var value: String = environment_value
	if value == "?":
		value = OS.get_environment(APP_ID_ENVIRONMENT)
	return 0 if value.is_valid_int() and value.to_int() > 0 else app_id


func shutdown() -> void:
	if not _ready:
		return
	_ready = false
	_steam.call("storeStats")
	_steam.call("steamShutdown")


func tick() -> void:
	if not _ready:
		return
	if _is_earned:
		_is_earned = false
		# Without storeStats the pop-up waits until the game ends.
		_steam.call("storeStats")
	_steam.call("run_callbacks")


func unlock_achievement(id: String) -> bool:
	if not _ready:
		return false
	if is_achievement_unlocked(id):
		return true
	var is_set: bool = _steam.call("setAchievement", id)
	_is_earned = _is_earned or is_set
	return is_set


func is_achievement_unlocked(id: String) -> bool:
	if not _ready:
		return false
	var response: Variant = _steam.call("getAchievement", id)
	if response is Dictionary:
		var result: Dictionary = response
		var achieved: bool = result.get("achieved", false)
		return achieved
	return false


func submit_score(board: String, score: int, plan: PackedByteArray) -> bool:
	if _ready:
		_boards.submit(board, score, plan)
	return _ready


func ask_for_board(board: String) -> bool:
	if _ready:
		_boards.ask(board)
	return _ready


func open_store_page() -> bool:
	if not _ready:
		return false
	var overlay: bool = _steam.call("isOverlayEnabled")
	if overlay:
		# Second argument: Steam.OverlayToStoreFlag.OVERLAY_TO_STORE_FLAG_NONE
		_steam.call("activateGameOverlayToStore", _app_id, 0)
		return true
	# No overlay (started outside Steam, or the player turned it off): use the browser.
	open_url.call(STORE_URL % _app_id)
	return true


func set_rich_presence(key: String, value: String) -> bool:
	if not _ready:
		return false
	var ok: bool = _steam.call("setRichPresence", key, value)
	return ok


func clear_rich_presence() -> void:
	if _ready:
		_steam.call("clearRichPresence")
