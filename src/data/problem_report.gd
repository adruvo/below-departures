class_name ProblemReport
extends RefCounted
## A folder with all that somebody needs to find a mistake: what was printed, the save, the airport
## that was played last, every order of its day, and what kind of machine this is. The game sends
## nothing. The player looks at the folder and sends it, or does not.
##
## The names of the folders on this computer, and so the name of who uses it, are taken out of
## every file.

const ROOT: String = "user://reports"
const LOG: String = "user://logs/godot.log"
const ABOUT: String = "about.txt"
const LOG_NAME: String = "log.txt"
const LOG_BEFORE: String = "log_before.txt"
const ORDERS: String = "orders.json"
## Older ones are thrown away.
const KEPT: int = 5
const NOBODY: String = "<somebody>"


## Makes the folder and gives its path, or "" when the disk does not want to. `orders` is the day
## that is open, see `SimWorld.orders_text`, or "". Everything has to be on the disk before.
static func make(store: SaveStore, orders: String = "", root: String = ROOT) -> String:
	var folder: String = root.path_join(_name_of_now())
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var texts: Dictionary[String, String] = {ABOUT: _about(), ORDERS: orders}
	texts[LOG_NAME] = _text(LOG)
	texts[LOG_BEFORE] = _text(_log_before())
	for path: String in _saves(store):
		texts[path.get_file()] = _text(path)
	var secrets: PackedStringArray = _secrets()
	for file: String in texts:
		if not texts[file].is_empty() and not _write(folder.path_join(file), texts[file], secrets):
			return ""
	_throw_old_away(root)
	return folder


## Opens a folder of `make` where the player looks at files.
static func show(folder: String) -> void:
	OS.shell_show_in_file_manager(ProjectSettings.globalize_path(folder))


## A text without anything that says who sits here.
static func without(text: String, secrets: PackedStringArray) -> String:
	for secret: String in secrets:
		text = text.replacen(secret, NOBODY)
	return text


static func _name_of_now() -> String:
	return Time.get_datetime_string_from_system(true).replace(":", "-")


static func _about() -> String:
	var size: Vector2i = DisplayServer.window_get_size()
	var facts: Dictionary[String, String] = {
		"game": Build.text(),
		"rules": SimWorld.version(),
		"edition": "demo" if OS.has_feature("demo") else "full game",
		"time": Time.get_datetime_string_from_system(true) + " UTC",
		"the game before ended by itself": "no" if LastRun.ended_badly else "yes",
		"system": "%s %s" % [OS.get_name(), OS.get_version()],
		"processor": "%s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()],
		"memory": String.humanize_size(OS.get_static_memory_peak_usage()) + " at most",
		"graphics card": RenderingServer.get_video_adapter_name(),
		"driver": RenderingServer.get_video_adapter_api_version(),
		"window": "%d x %d" % [size.x, size.y],
		"language": TranslationServer.get_locale(),
	}
	var lines: PackedStringArray = []
	for fact: String in facts:
		lines.append("%s: %s" % [fact, facts[fact]])
	return "\n".join(lines) + "\n"


## The profile, and the airport that was written last as it was in the morning and as it is now.
static func _saves(store: SaveStore) -> PackedStringArray:
	var saves: PackedStringArray = [store.path]
	var newest: String = ""
	var time: int = 0
	for world: String in store.worlds.names():
		var written: int = FileAccess.get_modified_time(store.worlds.path_of(world))
		if written >= time:
			time = written
			newest = world
	if not newest.is_empty():
		saves.append(store.worlds.morning_of(newest))
		saves.append(store.worlds.path_of(newest))
	return saves


## Godot puts a date into the name of a log when the next game begins.
static func _log_before() -> String:
	var folder: String = LOG.get_base_dir()
	var newest: String = ""
	for file: String in (
		DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else []
	):
		if file != LOG.get_file() and file > newest:
			newest = file
	return "" if newest.is_empty() else folder.path_join(newest)


## A piece that somebody else is writing on may be cut in the middle of a letter, so it is read as
## bytes.
static func _text(path: String) -> String:
	return (
		FileAccess.get_file_as_bytes(path).get_string_from_utf8()
		if FileAccess.file_exists(path)
		else ""
	)


## The longest first, so that the name is not cut out of the middle of a path.
static func _secrets() -> PackedStringArray:
	var found: PackedStringArray = []
	for variable: String in ["USERPROFILE", "HOME"]:
		var home: String = OS.get_environment(variable).simplify_path()
		if home.length() < 2:
			continue
		for path: String in [home.replace("\\", "/"), home.replace("/", "\\")]:
			found.append(path.c_escape())
			found.append(path)
	for variable: String in ["USERNAME", "USER", "LOGNAME", "COMPUTERNAME", "HOSTNAME"]:
		var name: String = OS.get_environment(variable)
		# A short one is in the middle of too many words.
		if name.length() > 3:
			found.append(name)
	return found


static func _write(path: String, text: String, secrets: PackedStringArray) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var is_written: bool = file.store_string(without(text, secrets))
	file.close()
	return is_written


static func _throw_old_away(root: String) -> void:
	var folders: PackedStringArray = DirAccess.get_directories_at(root)
	folders.sort()
	for index: int in folders.size() - KEPT:
		var folder: String = root.path_join(folders[index])
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
