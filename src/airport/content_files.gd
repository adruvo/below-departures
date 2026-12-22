class_name ContentFiles
extends RefCounted
## Reads the files in content/. The simulation gets their text; views read what they need for
## drawing (colors, places) from the parsed form.

const ROOT: String = "res://content"


static func text(file: String) -> String:
	return FileAccess.get_file_as_string(ROOT.path_join(file))


static func airport_text(id: String) -> String:
	return text("airports/%s.json" % id)


static func parsed(file: String) -> Dictionary:
	var data: Variant = JSON.parse_string(text(file))
	assert(data is Dictionary, "content/%s is not a JSON object" % file)
	var result: Dictionary = data
	return result
