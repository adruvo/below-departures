class_name SaveMigrations
extends RefCounted
## Save format versions and the chain that upgrades old files step by step.
##
## To change the format: bump CURRENT_VERSION, add a step _vN_to_vN+1 to migrate(), add
## test/fixtures/saves/vN+1.json and a test. Never edit an old step.
##
## v1: {version, airports: {id: {world, day, finished, medals}}, current, blueprints: [],
##      hints: []}. world is the text of the simulation, which has its own version.
## v2: with "slot" and "shelf". airports, current and hints belong to the career in "slot"; the
##      others wait on the shelf, each {airports, current, hints} or {}.
## v3: no texts of the simulation any more, each has a file of its own (`WorldFiles`). Only until
##      they are written an older profile carries them along in "worlds", by the names of the files.
## v4: blueprints are share codes, which say what flights and gates are called in their rules.
##      Before that each was {airport, parts}, the first ones without the airport.
##      Later: "memory" of a career, {flags, seen}. Nobody misses it in an older file.

const CURRENT_VERSION: int = 4
## Careers side by side.
const CAREERS: int = 3


static func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"airports": {},
		"current": "",
		"blueprints": [],
		"hints": [],
		"slot": 0,
		"shelf": _empty_shelf(),
	}


## Version stored in the data, 0 when missing or not a whole number.
static func version_of(data: Dictionary) -> int:
	var raw: Variant = data.get("version", 0)
	if raw is int:
		var whole: int = raw
		return whole
	if raw is float:
		var number: float = raw
		if number == floor(number):
			return int(number)
	return 0


static func can_migrate(data: Dictionary) -> bool:
	var version: int = version_of(data)
	return version >= 1 and version <= CURRENT_VERSION


## Returns upgraded data at CURRENT_VERSION, or an empty dictionary when the version is
## unknown (missing, zero, or newer than this build).
static func migrate(data: Dictionary) -> Dictionary:
	if not can_migrate(data):
		return {}
	var upgraded: Dictionary = data.duplicate(true)
	if version_of(upgraded) == 1:
		upgraded = _v1_to_v2(upgraded)
	if version_of(upgraded) == 2:
		upgraded = _v2_to_v3(upgraded)
	if version_of(upgraded) == 3:
		upgraded = _v3_to_v4(upgraded)
	return _fill_missing(upgraded, defaults())


## The only career there was is the first of three.
static func _v1_to_v2(data: Dictionary) -> Dictionary:
	data["slot"] = 0
	data["shelf"] = _empty_shelf()
	data["version"] = 2
	return data


static func _v2_to_v3(data: Dictionary) -> Dictionary:
	var worlds: Dictionary = {}
	for career: int in CAREERS:
		var airports: Dictionary = _table(SaveProfile.career_in(data, career).get("airports"))
		for id: String in airports:
			_take_world(worlds, WorldFiles.name_of(career, id), _table(airports[id]))
	var daily: Dictionary = _table(data.get("daily"))
	_take_world(worlds, WorldFiles.DAILY, daily)
	daily["begun"] = worlds.has(WorldFiles.DAILY)
	data["worlds"] = worlds
	data["version"] = 3
	return data


static func _v3_to_v4(data: Dictionary) -> Dictionary:
	var codes: Array = []
	var stored: Variant = data.get("blueprints")
	var blueprints: Array = stored if stored is Array else []
	for item: Variant in blueprints:
		var blueprint: Dictionary = _table(item)
		var parts: Variant = blueprint.get("parts")
		var airport: String = str(blueprint.get("airport", data.get("current", "")))
		var code: String = ""
		if parts is Array:
			var list: Array = parts
			code = SimWorld.old_blueprint_code(airport, list)
		if not code.is_empty():
			codes.append({"code": code})
	data["blueprints"] = codes
	data["version"] = 4
	return data


static func _take_world(worlds: Dictionary, name: String, entry: Dictionary) -> void:
	var text: String = str(entry.get("world", ""))
	entry.erase("world")
	if not text.is_empty():
		worlds[name] = text


static func _table(value: Variant) -> Dictionary:
	if value is Dictionary:
		var table: Dictionary = value
		return table
	return {}


static func _empty_shelf() -> Array:
	var shelf: Array = []
	for slot: int in CAREERS:
		shelf.append({})
	return shelf


## Adds keys that exist in the template but not in the data. Keeps everything else.
static func _fill_missing(data: Dictionary, template: Dictionary) -> Dictionary:
	for key: Variant in template:
		if not data.has(key):
			data[key] = template[key]
		elif data[key] is Dictionary and template[key] is Dictionary:
			var child: Dictionary = data[key]
			var child_template: Dictionary = template[key]
			data[key] = _fill_missing(child, child_template)
	return data
