class_name LastRun
extends RefCounted
## Whether the game before this one ended by itself. It leaves a mark when it starts and takes it
## away when it closes, so a mark that is still there belongs to a game that crashed or was killed.

const MARK: String = "user://running"

## Known once `begin` was called. The interface may offer a report then, see `Save.make_report`.
static var ended_badly: bool = false


static func begin(mark: String = MARK) -> void:
	ended_badly = FileAccess.file_exists(mark)
	var file: FileAccess = FileAccess.open(mark, FileAccess.WRITE)
	if file != null:
		file.store_string(Build.text())
		file.close()


static func end(mark: String = MARK) -> void:
	if FileAccess.file_exists(mark):
		DirAccess.remove_absolute(mark)
