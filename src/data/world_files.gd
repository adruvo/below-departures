class_name WorldFiles
extends RefCounted
## The airports of a player on the disk, one file each beside the profile: what is played is
## written every few seconds, the others stay as they are. Only the simulation knows what is in one.
##
## `1_puddleton.json` is an airport of the second career, `daily.json` the schedule of a day.
## `.morning` is the same airport when its day began, for reports: every order since then is in the
## file itself. What could not be read is kept as `.old1`, `.old2` and so on.

const DAILY: String = "daily"
const ENDING: String = ".json"

var folder: String


func _init(profile_path: String) -> void:
	folder = profile_path.get_basename() + "_worlds"


static func name_of(slot: int, airport: String) -> String:
	return "%d_%s" % [slot, airport]


func path_of(world: String) -> String:
	return folder.path_join(world + ENDING)


func morning_of(world: String) -> String:
	return folder.path_join(world + ".morning")


func has_morning(world: String) -> bool:
	return FileAccess.file_exists(morning_of(world))


## The airport is again as it was when its day began.
func back_to_morning(world: String) -> bool:
	return has_morning(world) and DirAccess.copy_absolute(morning_of(world), path_of(world)) == OK


## What is kept of an airport, the newest first. Nothing when there is no file.
func texts(world: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for path: String in [path_of(world), path_of(world) + SaveStore.BACKUP]:
		if FileAccess.file_exists(path):
			found.append(FileAccess.get_file_as_string(path))
	return found


## Makes room for a new airport and throws nothing away.
func put_aside(world: String) -> void:
	if not FileAccess.file_exists(path_of(world)):
		return
	var number: int = 1
	while FileAccess.file_exists(_old_path(world, number)):
		number += 1
	DirAccess.rename_absolute(path_of(world), _old_path(world, number))


## Throws away every file of a career.
func clear(slot: int) -> void:
	_remove(name_of(slot, ""))


func clear_all() -> void:
	_remove("")


## Names of the airports that are there.
func names() -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in _files():
		if file.ends_with(ENDING):
			found.append(file.trim_suffix(ENDING))
	return found


func _old_path(world: String, number: int) -> String:
	return folder.path_join("%s.old%d" % [world, number])


func _remove(beginning: String) -> void:
	for file: String in _files():
		if file.begins_with(beginning):
			DirAccess.remove_absolute(folder.path_join(file))


func _files() -> PackedStringArray:
	return DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else []
