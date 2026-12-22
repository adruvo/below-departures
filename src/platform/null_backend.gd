class_name NullBackend
extends PlatformBackend
## Backend for runs without Steam (editor, tests, other stores). Achievements are kept in one
## JSON file.

var _path: String
var _achievements: Dictionary[String, bool] = {}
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
	file.store_string(JSON.stringify({"achievements": _achievements}, "\t"))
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
