class_name Catalog
extends RefCounted
## What there is to play and in which order: content/index.json. A new airport is an entry there and
## its own files, nothing in the scripts knows one by name.

const FILE: String = "index.json"

static var _entries: Dictionary[String, Dictionary] = {}
static var _airports: PackedStringArray = []


## In the order a career visits them. A copy, like every list that is handed out.
static func airports() -> PackedStringArray:
	if _airports.is_empty():
		for entry: Dictionary in ContentFiles.parsed(FILE)["airports"]:
			_airports.append(str(entry["id"]))
			_entries[str(entry["id"])] = entry
	return _airports.duplicate()


## Those that are in the demo.
static func demo() -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in airports():
		if _entry(id).get("demo", false) == true:
			found.append(id)
	return found


## Any finished one of these opens the airport. Empty for the one a career begins with.
static func needs(airport: String) -> PackedStringArray:
	return _words(airport, "needs")


## Tips that are explained here, because they are needed here first.
static func tips(airport: String) -> PackedStringArray:
	return _words(airport, "tips")


## For reaching the goal.
static func achievement(airport: String) -> String:
	return str(_entry(airport)["achievement"])


static func _entry(airport: String) -> Dictionary:
	airports()
	return _entries.get(airport, {})


static func _words(airport: String, key: String) -> PackedStringArray:
	var words: Array = _entry(airport).get(key, [])
	return PackedStringArray(words)
