class_name SaveStore
extends RefCounted
## The files of a player: a small profile and, beside it, the airports (see `WorldFiles`). Writing
## is done by the `Scribe` of the native library, which never leaves half a file.
##
## Reading the profile: main file, else .bak, else what the airports say about themselves. A
## broken main file is kept as .corrupt. One of a newer version waits as .newer, together with its
## airports, until the game knows that version.

enum Status {NEW, OK, MIGRATED, RECOVERED_FROM_BACKUP, REBUILT, RESET_CORRUPT, RESET_NEWER_VERSION}

const BACKUP: String = ".bak"
const CORRUPT: String = ".corrupt"
const NEWER: String = ".newer"
const OLDER: String = ".older"

var path: String
var worlds: WorldFiles
var last_status: Status = Status.NEW


func _init(save_path: String) -> void:
	path = save_path
	worlds = WorldFiles.new(save_path)


## Always returns usable data at the current version. Check last_status for what happened.
func load_data() -> Dictionary:
	_take_back_newer()
	var main_exists: bool = FileAccess.file_exists(path)
	if not main_exists and not FileAccess.file_exists(path + BACKUP):
		return _from_worlds(Status.NEW)

	var main: Dictionary = _read(path) if main_exists else {}
	if not main.is_empty():
		if SaveMigrations.can_migrate(main):
			var migrated: bool = SaveMigrations.version_of(main) < SaveMigrations.CURRENT_VERSION
			last_status = Status.MIGRATED if migrated else Status.OK
			return SaveMigrations.migrate(main)
		if SaveMigrations.version_of(main) > SaveMigrations.CURRENT_VERSION:
			_swap(NEWER, "")
			last_status = Status.RESET_NEWER_VERSION
			return SaveMigrations.defaults()

	if main_exists:
		_move(path, path + CORRUPT)
	var backup: Dictionary = _read(path + BACKUP)
	if not backup.is_empty() and SaveMigrations.can_migrate(backup):
		last_status = Status.RECOVERED_FROM_BACKUP
		return SaveMigrations.migrate(backup)
	return _from_worlds(Status.RESET_CORRUPT)


## The profile as it goes into its file.
static func text_of(data: Dictionary) -> String:
	var to_write: Dictionary = data.duplicate()
	to_write["version"] = SaveMigrations.CURRENT_VERSION
	return JSON.stringify(to_write, "\t")


func delete_all() -> void:
	for ending: String in ["", BACKUP, CORRUPT, NEWER, OLDER]:
		if FileAccess.file_exists(path + ending):
			DirAccess.remove_absolute(path + ending)
	worlds.clear_all()


## Without a profile the airports still know their day and their medals.
func _from_worlds(otherwise: Status) -> Dictionary:
	var data: Dictionary = SaveMigrations.defaults()
	for world: String in worlds.names():
		if world != WorldFiles.DAILY:
			SaveProfile.remember(data, world, _read(worlds.path_of(world)))
	last_status = Status.REBUILT if SaveProfile.has_career(data) else otherwise
	return data


## The game was put back to an older version and is up to date again.
func _take_back_newer() -> void:
	if SaveMigrations.can_migrate(_read(path + NEWER)):
		_swap(OLDER, NEWER)


## Puts the profile and its airports aside under one ending, and takes others in their place.
func _swap(away: String, back: String) -> void:
	_move(path, path + away)
	_move_folder(worlds.folder, worlds.folder + away)
	if not back.is_empty():
		_move(path + back, path)
		_move_folder(worlds.folder + back, worlds.folder)


## Parsed dictionary, or empty when the file is missing, unreadable or not a JSON object.
func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var text: String = FileAccess.get_file_as_string(file_path)
	if text.is_empty():
		return {}
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return {}
	if json.data is Dictionary:
		var parsed: Dictionary = json.data
		return parsed
	return {}


func _move(from: String, to: String) -> void:
	if not FileAccess.file_exists(from):
		return
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	DirAccess.rename_absolute(from, to)


func _move_folder(from: String, to: String) -> void:
	if not DirAccess.dir_exists_absolute(from):
		return
	for file: String in DirAccess.get_files_at(to) if DirAccess.dir_exists_absolute(to) else []:
		DirAccess.remove_absolute(to.path_join(file))
	DirAccess.remove_absolute(to)
	DirAccess.rename_absolute(from, to)
