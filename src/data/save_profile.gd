class_name SaveProfile
extends RefCounted
## Typed access to the save data, so views never touch raw keys.

const CAREERS: int = SaveMigrations.CAREERS
const CAREER_KEYS: PackedStringArray = ["airports", "current", "hints"]


## Text of the simulation at this airport, "" when it was never played.
static func world(data: Dictionary, airport: String) -> String:
	return str(_airport(data, airport).get("world", ""))


## Stores the state of an airport and makes it the one "Continue" opens.
static func store_world(
	data: Dictionary,
	airport: String,
	text: String,
	day: int,
	finished: bool,
	medals: Array,
	star: bool = false,
	carried_bags: int = 0
) -> void:
	_part(data, "airports")[airport] = {
		"world": text,
		"day": day,
		"finished": finished,
		"medals": medals,
		"star": star,
		"carried": carried_bags,
	}
	open_airport(data, airport)


## Makes an airport the one "Continue" opens.
static func open_airport(data: Dictionary, airport: String) -> void:
	data["current"] = airport


## The career that is played now, one of `CAREERS`.
static func slot(data: Dictionary) -> int:
	return clampi(_int_of(data.get("slot")), 0, CAREERS - 1)


## What belongs to one career, to be read with the other functions here. {} for one not begun.
static func career_in(data: Dictionary, wanted: int) -> Dictionary:
	if wanted == slot(data):
		return _career_of(data)
	return _shelf(data)[wanted]


## Puts the career that is played on the shelf and takes another one down.
static func switch_career(data: Dictionary, wanted: int) -> void:
	if wanted == slot(data):
		return
	var shelf: Array = _shelf(data)
	shelf[slot(data)] = _career_of(data)
	var next: Dictionary = shelf[wanted]
	shelf[wanted] = {}
	start_over(data)
	data.merge(next, true)
	data["slot"] = wanted
	data["shelf"] = shelf


## Whether a career waits on the shelf.
static func has_other_career(data: Dictionary) -> bool:
	return _shelf(data).any(func(career: Dictionary) -> bool: return not career.is_empty())


static func clear_career(data: Dictionary, wanted: int) -> void:
	if wanted == slot(data):
		start_over(data)
		return
	var shelf: Array = _shelf(data)
	shelf[wanted] = {}
	data["shelf"] = shelf


static func _career_of(data: Dictionary) -> Dictionary:
	var career: Dictionary = {}
	for key: String in CAREER_KEYS:
		if data.has(key):
			career[key] = data[key]
	return career


## Always one entry per career, whatever the file says.
static func _shelf(data: Dictionary) -> Array:
	var stored: Variant = data.get("shelf")
	var shelf: Array = []
	if stored is Array:
		var entries: Array = stored
		for entry: Variant in entries.slice(0, CAREERS):
			shelf.append(entry if entry is Dictionary else {})
	while shelf.size() < CAREERS:
		shelf.append({})
	return shelf


## A new career. Blueprints stay, they belong to the player.
static func start_over(data: Dictionary) -> void:
	data["airports"] = {}
	data["hints"] = []
	data["current"] = ""


## The airport played last, "" for a new player.
static func current(data: Dictionary) -> String:
	return str(data.get("current", ""))


static func day(data: Dictionary, airport: String) -> int:
	return _int_of(_airport(data, airport).get("day", 1))


static func is_finished(data: Dictionary, airport: String) -> bool:
	return _airport(data, airport).get("finished", false) == true


## Bronze 1, silver 2, gold 3 for on time, compact and energy.
static func medals(data: Dictionary, airport: String) -> PackedInt32Array:
	var result: PackedInt32Array = [0, 0, 0]
	var stored: Variant = _airport(data, airport).get("medals")
	if stored is Array:
		var items: Array = stored
		for index: int in mini(items.size(), result.size()):
			result[index] = _int_of(items[index])
	return result


## Whether the great contract of an airport was on target once.
static func has_star(data: Dictionary, airport: String) -> bool:
	return _airport(data, airport).get("star", false) == true


## Bags that ever left from an airport in the right plane.
static func carried(data: Dictionary, airport: String) -> int:
	return _int_of(_airport(data, airport).get("carried", 0))


## The first of the airports that open this one.
static func opener(airport: String) -> String:
	return GameConfig.AIRPORTS[maxi(GameConfig.AIRPORTS.find(airport) - 2, 0)]


## The first airport is always open. Every finished one opens the next two, so that whoever is stuck
## at one can go to another.
static func is_open(data: Dictionary, airport: String) -> bool:
	var index: int = Edition.airports().find(airport)
	if index <= 0:
		return index == 0
	var first: int = GameConfig.AIRPORTS.find(opener(airport))
	var earlier: PackedStringArray = GameConfig.AIRPORTS.slice(first, index)
	return Array(earlier).any(func(id: String) -> bool: return is_finished(data, id))


## Each one {name, parts}; parts as the simulation describes them.
static func blueprints(data: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var stored: Variant = data.get("blueprints")
	if stored is Array:
		var items: Array = stored
		for item: Variant in items:
			if item is Dictionary:
				var blueprint: Dictionary = item
				result.append(blueprint)
	return result


static func store_blueprints(data: Dictionary, blueprints_now: Array[Dictionary]) -> void:
	data["blueprints"] = blueprints_now


## The schedule of `date` as it was left, "" when it was not begun or is over.
static func daily_world(data: Dictionary, date: int) -> String:
	var daily: Dictionary = _part(data, "daily")
	return str(daily.get("world", "")) if _int_of(daily.get("date")) == date else ""


## The machine of the last evening of this schedule as a code, "" before the first one.
static func daily_machine(data: Dictionary, date: int) -> String:
	var daily: Dictionary = _part(data, "daily")
	return str(daily.get("machine", "")) if _int_of(daily.get("date")) == date else ""


## Only one schedule is kept, that of the day it belongs to.
static func store_daily(data: Dictionary, date: int, text: String, machine: String) -> void:
	data["daily"] = {"date": date, "world": text, "machine": machine}


static func has_seen_hint(data: Dictionary, hint: String) -> bool:
	return _hints(data).has(hint)


static func mark_hint(data: Dictionary, hint: String) -> void:
	var seen: Array = _hints(data)
	if not seen.has(hint):
		seen.append(hint)
	data["hints"] = seen


static func _hints(data: Dictionary) -> Array:
	var stored: Variant = data.get("hints")
	if stored is Array:
		var hints: Array = stored
		return hints
	return []


static func _airport(data: Dictionary, airport: String) -> Dictionary:
	var stored: Variant = _part(data, "airports").get(airport)
	if stored is Dictionary:
		var result: Dictionary = stored
		return result
	return {}


static func _part(data: Dictionary, key: String) -> Dictionary:
	var stored: Variant = data.get(key)
	if stored is Dictionary:
		var part: Dictionary = stored
		return part
	var fresh: Dictionary = {}
	data[key] = fresh
	return fresh


static func _int_of(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return 0
