class_name NullBackend
extends PlatformBackend
## Backend for runs without Steam (editor, tests, other stores). Achievements and
## the own scores are kept in one JSON file.

## Scores that are kept of a board.
const MOST_ROWS: int = 10
## Boards that are kept, the newest ones.
const MOST_BOARDS: int = 60

var _path: String
var _achievements: Dictionary[String, bool] = {}
## Own scores of each board, the best first.
var _boards: Dictionary[String, PackedInt32Array] = {}
var _rich_presence: Dictionary[String, String] = {}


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


func unlock_achievement(id: String) -> bool:
	_achievements[id] = true
	return _save()


func is_achievement_unlocked(id: String) -> bool:
	return _achievements.get(id, false)


func submit_score(board: String, score: int) -> bool:
	var scores: PackedInt32Array = _scores(board)
	scores.append(score)
	scores.sort()
	scores.reverse()
	# To the end of the list: the board that is played now is the last one to be forgotten.
	_boards.erase(board)
	_boards[board] = scores.slice(0, MOST_ROWS)
	while _boards.size() > MOST_BOARDS:
		_boards.erase(_boards.keys()[0])
	return _save()


func ask_for_board(board: String) -> bool:
	var rows: Array[Dictionary] = []
	for score: int in _scores(board):
		rows.append({"rank": rows.size() + 1, "name": "", "score": score, "is_me": true})
	board_arrived.emit(board, rows)
	return true


func _scores(board: String) -> PackedInt32Array:
	return _boards[board] if _boards.has(board) else PackedInt32Array()


func set_rich_presence(key: String, value: String) -> bool:
	_rich_presence[key] = value
	return true


func clear_rich_presence() -> void:
	_rich_presence.clear()


## What set_rich_presence stored, for tests.
func rich_presence() -> Dictionary[String, String]:
	return _rich_presence.duplicate()


func _save() -> bool:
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
			_boards[str(board)] = _scores_of(known[board])


## The numbers in a list of a file that anybody may have changed.
static func _scores_of(stored: Variant) -> PackedInt32Array:
	var scores: PackedInt32Array = PackedInt32Array()
	if stored is Array:
		var items: Array = stored
		for item: Variant in items:
			if item is float or item is int:
				var score: float = item
				scores.append(int(score))
	return scores
