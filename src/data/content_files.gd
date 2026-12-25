class_name ContentFiles
extends RefCounted
## Reads the files in content/. The simulation gets their text. Whoever wants to know about an
## airport asks `Airport.map`, which has numbers where the file has names.

const ROOT: String = "res://content"


static func text(file: String) -> String:
	return FileAccess.get_file_as_string(ROOT.path_join(file))


static func has(file: String) -> bool:
	return FileAccess.file_exists(ROOT.path_join(file))


static func parsed(file: String) -> Dictionary:
	var data: Variant = JSON.parse_string(text(file))
	assert(data is Dictionary, "content/%s is not a JSON object" % file)
	var result: Dictionary = data
	return result
