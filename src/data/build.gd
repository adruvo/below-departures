class_name Build
extends RefCounted
## Which game this is, to the commit. `tools/build_id.py` writes the file before an export.

const FILE: String = "res://content/build.txt"
const UNKNOWN: String = "not exported"


## "0.1.0 (3ee33f1)", the version for people and the state of the files for whoever looks for a
## mistake.
static func text() -> String:
	return "%s (%s)" % [ProjectSettings.get_setting("application/config/version"), commit()]


static func commit() -> String:
	if not FileAccess.file_exists(FILE):
		return UNKNOWN
	return FileAccess.get_file_as_string(FILE).strip_edges()
