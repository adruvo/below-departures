class_name SteamBoards
extends RefCounted
## Leaderboards of Steam, each line with the plan that earned its score. The plan is a small file
## that the player shares and hangs on the own line. Part of SteamBackend.

signal arrived(board: String, rows: Array[Dictionary])

## Steam.LEADERBOARD_SORT_METHOD_ASCENDING, ..._DESCENDING and
## Steam.LEADERBOARD_DISPLAY_TYPE_NUMERIC
const LEAST_FIRST: int = 1
const MOST_FIRST: int = 2
const AS_NUMBER: int = 1
## Steam.LEADERBOARD_DATA_REQUEST_GLOBAL and Steam.LEADERBOARD_DATA_REQUEST_GLOBAL_AROUND_USER
const BEST: int = 0
const AROUND_ME: int = 1
## Twice as many as a page shows, because some may be made up.
const ROWS: int = 20
## Steam.RESULT_OK
const OK_RESULT: int = 1
## Steam.UGC_READ_CONTINUE_READING_UNTIL_FINISHED closes the file after its last byte.
const READ_ALL: int = 0
## Steam.UGC_HANDLE_INVALID, the largest number of 64 bits without a sign.
const NO_FILE: int = -1

var _steam: Object
## Leaderboards that Steam has opened, by name.
var _handles: Dictionary[String, int] = {}
## Scores that wait for their board to be opened.
var _scores: Dictionary[String, int] = {}
## The plan of the last score handed in on a board.
var _plans: Dictionary[String, PackedByteArray] = {}
## Boards somebody wants to see.
var _asked: Dictionary[String, bool] = {}
## The best of a board, while the line of the player is still on its way.
var _best: Dictionary[int, Array] = {}
## Rows of a board, while plans are still on their way.
var _rows: Dictionary[String, Array] = {}
## Files that are on their way, and the board they belong to.
var _files: Dictionary[int, String] = {}


func _init(steam: Object) -> void:
	_steam = steam
	_steam.connect("leaderboard_find_result", _on_found)
	_steam.connect("leaderboard_score_uploaded", _on_uploaded)
	_steam.connect("file_share_result", _on_shared)
	_steam.connect("leaderboard_ugc_set", _on_attached)
	_steam.connect("leaderboard_scores_downloaded", _on_downloaded)
	_steam.connect("download_ugc_result", _on_plan)


func submit(board: String, score: int, plan: PackedByteArray) -> void:
	_scores[board] = score
	_plans[board] = plan
	_open(board)


func ask(board: String) -> void:
	_asked[board] = true
	_open(board)


func _open(board: String) -> void:
	if _handles.has(board):
		_serve(board)
	else:
		var order: int = LEAST_FIRST if PlatformBackend.is_least_first(board) else MOST_FIRST
		_steam.call("findOrCreateLeaderboard", board, order, AS_NUMBER)


func _on_found(handle: int, found: int) -> void:
	if found == 0:
		return
	var board: String = _steam.call("getLeaderboardName", handle)
	_handles[board] = handle
	_serve(board)


## First the score with its plan, then the list, so that the list holds both.
func _serve(board: String) -> void:
	var handle: int = _handles[board]
	if _scores.has(board):
		var score: int = _scores[board]
		_scores.erase(board)
		_steam.call("uploadLeaderboardScore", score, true, PackedInt32Array(), handle)
	elif _asked.has(board) and not _plans.has(board):
		_asked.erase(board)
		_steam.call("downloadLeaderboardEntries", 1, ROWS, BEST, handle)


## A worse try than before changes nothing, and the plan of the better one stays.
func _on_uploaded(success: int, handle: int, score: Dictionary) -> void:
	var board: String = _name_of(handle)
	if board.is_empty():
		return
	var plan: PackedByteArray = _plans[board]
	var is_new: bool = success == 1 and Fields.whole(score, "score_changed") == 1
	if is_new and _steam.call("fileWrite", board, plan, plan.size()):
		_steam.call("fileShare", board)
	else:
		_plan_is_done(board)


func _on_shared(result: int, file: int, board: String) -> void:
	if result == OK_RESULT and _handles.has(board):
		_steam.call("attachLeaderboardUGC", file, _handles[board])
	else:
		_plan_is_done(board)


func _on_attached(handle: int, _result: int) -> void:
	_plan_is_done(_name_of(handle))


func _plan_is_done(board: String) -> void:
	_plans.erase(board)
	if _handles.has(board):
		_serve(board)


## The best come first. When the player is not among them, their own line is asked for as well.
func _on_downloaded(_message: String, handle: int, entries: Array) -> void:
	var board: String = _name_of(handle)
	if board.is_empty():
		return
	var rows: Array[Dictionary] = _rows_of(entries)
	if _best.has(handle):
		var best: Array[Dictionary] = []
		best.assign(_best[handle])
		_best.erase(handle)
		_fetch_plans(board, best + rows)
	elif rows.size() < ROWS or rows.any(func(row: Dictionary) -> bool: return row["is_me"]):
		_fetch_plans(board, rows)
	else:
		_best[handle] = rows
		_steam.call("downloadLeaderboardEntries", 0, 0, AROUND_ME, handle)


func _fetch_plans(board: String, rows: Array[Dictionary]) -> void:
	_rows[board] = rows
	var files: Array[int] = []
	for row: Dictionary in rows:
		var file: int = row["file"]
		if file != NO_FILE:
			files.append(file)
			_files[file] = board
	for file: int in files:
		_steam.call("ugcDownload", file, 0)
	_finish_when_complete(board)


func _on_plan(result: int, data: Dictionary) -> void:
	var file: int = data["handle"]
	if not _files.has(file):
		return
	var board: String = _files[file]
	_files.erase(file)
	if result == OK_RESULT:
		var size: int = data["size"]
		var plan: PackedByteArray = _steam.call("ugcRead", file, size, 0, READ_ALL)
		for row: Dictionary in _rows.get(board, []):
			if row["file"] == file:
				row["plan"] = plan
	_finish_when_complete(board)


func _finish_when_complete(board: String) -> void:
	if not _rows.has(board) or _files.values().has(board):
		return
	var rows: Array[Dictionary] = []
	rows.assign(_rows[board])
	_rows.erase(board)
	for row: Dictionary in rows:
		row.erase("file")
	arrived.emit(board, rows)


func _name_of(handle: int) -> String:
	var board: Variant = _handles.find_key(handle)
	return str(board) if board != null else ""


func _rows_of(entries: Array) -> Array[Dictionary]:
	var me: int = _steam.call("getSteamID")
	var rows: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var who: int = entry["steam_id"]
		var row: Dictionary = {"rank": entry["global_rank"], "score": entry["score"]}
		row["name"] = _steam.call("getFriendPersonaName", who)
		row["is_me"] = who == me
		row["file"] = entry["ugc_handle"]
		row["plan"] = PackedByteArray()
		rows.append(row)
	return rows
