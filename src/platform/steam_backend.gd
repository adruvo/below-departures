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
## Steam.LEADERBOARD_SORT_METHOD_DESCENDING and Steam.LEADERBOARD_DISPLAY_TYPE_NUMERIC
const MOST_FIRST: int = 2
const AS_NUMBER: int = 1
## Steam.LEADERBOARD_DATA_REQUEST_GLOBAL and Steam.LEADERBOARD_DATA_REQUEST_GLOBAL_AROUND_USER
const BEST: int = 0
const AROUND_ME: int = 1
const ROWS: int = 10

## Opens a web address when the overlay is not there. Tests replace it.
var open_url: Callable = OS.shell_open

var _steam: Object
var _app_id: int
var _ready: bool = false
## Leaderboards that Steam has opened, by name.
var _handles: Dictionary[String, int] = {}
## Scores that wait for their board to be opened.
var _scores: Dictionary[String, int] = {}
## Boards somebody wants to see.
var _asked: Dictionary[String, bool] = {}
## The best of a board, while the line of the player is still on its way.
var _best: Dictionary[int, Array] = {}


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
	_steam.connect("leaderboard_find_result", _on_board_found)
	_steam.connect("leaderboard_score_uploaded", _on_score_uploaded)
	_steam.connect("leaderboard_scores_downloaded", _on_scores_downloaded)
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
	if _ready:
		_steam.call("run_callbacks")


func unlock_achievement(id: String) -> bool:
	if not _ready:
		return false
	var known: bool = _steam.call("setAchievement", id)
	# Without storeStats the pop-up waits until the game ends.
	var sent: bool = _steam.call("storeStats")
	return known and sent


func is_achievement_unlocked(id: String) -> bool:
	if not _ready:
		return false
	var response: Variant = _steam.call("getAchievement", id)
	if response is Dictionary:
		var result: Dictionary = response
		var achieved: bool = result.get("achieved", false)
		return achieved
	return false


func submit_score(board: String, score: int) -> bool:
	if not _ready:
		return false
	_scores[board] = score
	_open_board(board)
	return true


func ask_for_board(board: String) -> bool:
	if not _ready:
		return false
	_asked[board] = true
	_open_board(board)
	return true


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


func _open_board(board: String) -> void:
	if _handles.has(board):
		_serve(board)
	else:
		_steam.call("findOrCreateLeaderboard", board, MOST_FIRST, AS_NUMBER)


func _on_board_found(handle: int, found: int) -> void:
	if found == 0:
		return
	var board: String = _steam.call("getLeaderboardName", handle)
	_handles[board] = handle
	_serve(board)


## First the score, then the list, so that the list holds the score.
func _serve(board: String) -> void:
	var handle: int = _handles[board]
	if _scores.has(board):
		var score: int = _scores[board]
		_scores.erase(board)
		_steam.call("uploadLeaderboardScore", score, true, PackedInt32Array(), handle)
	elif _asked.has(board):
		_asked.erase(board)
		_steam.call("downloadLeaderboardEntries", 1, ROWS, BEST, handle)


func _on_score_uploaded(_success: bool, handle: int, _score: Dictionary) -> void:
	var board: Variant = _handles.find_key(handle)
	if board != null:
		_serve(str(board))


## The best come first. When the player is not among them, their own line is asked for as well.
func _on_scores_downloaded(_message: String, handle: int, entries: Array) -> void:
	var board: Variant = _handles.find_key(handle)
	if board == null:
		return
	var rows: Array[Dictionary] = _rows_of(entries)
	if _best.has(handle):
		var best: Array[Dictionary] = []
		best.assign(_best[handle])
		_best.erase(handle)
		board_arrived.emit(str(board), best + rows)
	elif rows.size() < ROWS or rows.any(func(row: Dictionary) -> bool: return row["is_me"]):
		board_arrived.emit(str(board), rows)
	else:
		_best[handle] = rows
		_steam.call("downloadLeaderboardEntries", 0, 0, AROUND_ME, handle)


func _rows_of(entries: Array) -> Array[Dictionary]:
	var me: int = _steam.call("getSteamID")
	var rows: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var who: int = entry["steam_id"]
		(
			rows
			. append(
				{
					"rank": entry["global_rank"],
					"name": _steam.call("getFriendPersonaName", who),
					"score": entry["score"],
					"is_me": who == me,
				}
			)
		)
	return rows
