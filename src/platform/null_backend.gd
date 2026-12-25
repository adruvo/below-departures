class_name NullBackend
extends PlatformBackend
## Backend for runs without Steam (editor, tests, other stores). Achievements and
## the own scores are kept in one JSON file.

## Scores that are kept of a board.
const MOST_ROWS: int = 10
## Boards that are kept, the newest ones.
const MOST_BOARDS: int = 14

var _path: String
var _achievements: Dictionary[String, bool] = {}
## Own tries of each board as {score, plan}, the best first. The plan is in base64.
var _boards: Dictionary[String, Array] = {}
var _rich_presence: Dictionary[String, String] = {}
## Something was earned since the file was written.
var _is_changed: bool = false


## Empty path keeps everything in memory only.
func _init(storage_path: String = "") -> void:
	_path = storage_path


func backend_name() -> String:
	return "null"


func initialize() -> bool:
	_load()
	return true


func shutdown() -> void:
	_save()


## A good day earns several achievements in one moment, and the file is written once for all.
func tick() -> void:
	if _is_changed:
		_save()


func unlock_achievement(id: String) -> bool:
	if not is_achievement_unlocked(id):
		_achievements[id] = true
		_is_changed = true
	return true


func is_achievement_unlocked(id: String) -> bool:
	return _achievements.get(id, false)


func submit_score(board: String, score: int, plan: PackedByteArray) -> bool:
	var tries: Array = _tries(board)
	var text: String = "" if plan.is_empty() else Marshalls.raw_to_base64(plan)
	tries.append({"score": score, "plan": text})
	tries.sort_custom(_is_better)
	if is_least_first(board):
		tries.reverse()
	# To the end of the list: the board that is played now is the last one to be forgotten.
	_boards.erase(board)
	_boards[board] = tries.slice(0, MOST_ROWS)
	while _boards.size() > MOST_BOARDS:
		_boards.erase(_boards.keys()[0])
	return _save()


func ask_for_board(board: String) -> bool:
	var rows: Array[Dictionary] = []
	for attempt: Dictionary in _tries(board):
		var row: Dictionary = {"rank": rows.size() + 1, "name": "", "is_me": true}
		row["score"] = attempt["score"]
		var text: String = attempt["plan"]
		row["plan"] = PackedByteArray() if text.is_empty() else Marshalls.base64_to_raw(text)
		rows.append(row)
	board_arrived.emit(board, rows)
	return true


func _tries(board: String) -> Array:
	return _boards[board] if _boards.has(board) else []


static func _is_better(one: Dictionary, other: Dictionary) -> bool:
	return one["score"] > other["score"]


func set_rich_presence(key: String, value: String) -> bool:
	_rich_presence[key] = value
	return true


func clear_rich_presence() -> void:
	_rich_presence.clear()


## What set_rich_presence stored, for tests.
func rich_presence() -> Dictionary[String, String]:
	return _rich_presence.duplicate()


func _save() -> bool:
	_is_changed = false
	if _path.is_empty():
		return true
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"achievements": _achievements, "boards": _boards}, "\t"))
	file.close()
	return true


func _load() -> void:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) != OK or not json.data is Dictionary:
		return
	var data: Dictionary = json.data
	var stored: Variant = data.get("achievements")
	if stored is Dictionary:
		var achievements: Dictionary = stored
		for id: Variant in achievements:
			_achievements[str(id)] = str(achievements[id]) == "true"
	var boards: Variant = data.get("boards")
	if boards is Dictionary:
		var known: Dictionary = boards
		for board: Variant in known:
			_boards[str(board)] = _tries_of(known[board])


## The tries in a list of a file that anybody may have changed.
static func _tries_of(stored: Variant) -> Array:
	var tries: Array = []
	if stored is Array:
		var items: Array = stored
		for item: Variant in items:
			if item is Dictionary:
				var row: Dictionary = item
				tries.append(
					{"score": Fields.whole(row, "score"), "plan": str(row.get("plan", ""))}
				)
	return tries
