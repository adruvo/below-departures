class_name SaveProfile
extends RefCounted
## Typed access to the save data, so views never touch raw keys.

const CAREERS: int = SaveMigrations.CAREERS
const CAREER_KEYS: PackedStringArray = ["airports", "current", "hints", "memory"]
## What the books of an airport say about what was said and what happens only once.
const MEMORY: PackedStringArray = ["flags", "seen"]


## Whether the airport was opened before, so that there has to be a file of it.
static func has_begun(data: Dictionary, airport: String) -> bool:
	return not _airport(data, airport).is_empty()


## Writes down how far an airport is and makes it the one "Continue" opens. What was reached once
## stays reached, whatever becomes of the airport.
static func store_airport(
	data: Dictionary,
	airport: String,
	day_now: int,
	finished: bool,
	medals_now: Array,
	star: bool = false,
	carried_bags: int = 0
) -> void:
	var best: PackedInt32Array = medals(data, airport)
	for index: int in mini(best.size(), medals_now.size()):
		best[index] = maxi(best[index], _int_of(medals_now[index]))
	_part(data, "airports")[airport] = {
		"day": day_now,
		"finished": finished or is_finished(data, airport),
		"medals": Array(best),
		"star": star or has_star(data, airport),
		"carried": maxi(carried_bags, carried(data, airport)),
	}
	open_airport(data, airport)


## Finds out from the file of an airport what the profile has forgotten. `world` is its name, see
## `WorldFiles`.
static func remember(data: Dictionary, world: String, saved: Dictionary) -> void:
	var books: Dictionary = _part(saved, "books")
	var career: int = _int_of(world.get_slice("_", 0).to_int())
	var airport: String = world.trim_prefix("%d_" % career)
	if books.is_empty() or career >= CAREERS or not Edition.airports().has(airport):
		return
	var home: Dictionary = data
	if career != slot(data):
		var shelf: Array = _shelf(data)
		home = shelf[career]
		data["shelf"] = shelf
	var was_finished: bool = books.get("finished", false) == true
	var medals_then: Array = []
	if books.get("medals") is Array:
		medals_then = books["medals"]
	store_airport(
		home,
		airport,
		_int_of(books.get("day")),
		was_finished,
		medals_then,
		false,
		_int_of(books.get("carried"))
	)
	store_memory(home, books)


## Adds what an airport remembers to what its career knows. Nothing is ever forgotten there.
static func store_memory(data: Dictionary, books: Dictionary) -> void:
	var known: Dictionary = memory(data)
	for key: String in MEMORY:
		var list: Array = known[key]
		for thing: Variant in _list(books, key):
			if not list.has(thing):
				list.append(thing)
	data["memory"] = known


## {flags, seen}: what the next airport of this career begins with.
static func memory(data: Dictionary) -> Dictionary:
	var stored: Dictionary = _part(data, "memory")
	var known: Dictionary = {}
	for key: String in MEMORY:
		known[key] = _list(stored, key).duplicate()
	return known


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


static func has_career(data: Dictionary) -> bool:
	return not _part(data, "airports").is_empty() or has_other_career(data)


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
	data["memory"] = {}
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


## The first airport is always open. Every other one has more than one that opens it, so that
## whoever is stuck at one can go to another.
static func is_open(data: Dictionary, airport: String) -> bool:
	if not Edition.airports().has(airport):
		return false
	# Whoever is there already stays, also when an update puts another airport before it.
	var needs: Array = Array(Catalog.needs(airport))
	var is_known: bool = needs.is_empty() or has_begun(data, airport)
	return is_known or needs.any(func(id: String) -> bool: return is_finished(data, id))


## Each one {code}, a share code.
static func blueprints(data: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var stored: Variant = data.get("blueprints")
	if stored is Array:
		var items: Array = stored
		for item: Variant in items:
			if item is Dictionary:
				var blueprint: Dictionary = item
				if blueprint.has("code"):
					result.append(blueprint)
	return result


static func store_blueprints(data: Dictionary, blueprints_now: Array[Dictionary]) -> void:
	data["blueprints"] = blueprints_now


## Whether the schedule of `date` was left in the middle.
static func has_begun_daily(data: Dictionary, date: int) -> bool:
	var daily: Dictionary = _part(data, "daily")
	return _int_of(daily.get("date")) == date and daily.get("begun", false) == true


## The machine of the last evening of this schedule as a code, "" before the first one.
static func daily_machine(data: Dictionary, date: int) -> String:
	var daily: Dictionary = _part(data, "daily")
	return str(daily.get("machine", "")) if _int_of(daily.get("date")) == date else ""


## Only one schedule is kept, that of the day it belongs to.
static func store_daily(data: Dictionary, date: int, is_begun: bool, machine: String) -> void:
	data["daily"] = {"date": date, "begun": is_begun, "machine": machine}


static func has_seen_hint(data: Dictionary, hint: String) -> bool:
	return _hints(data).has(hint)


static func mark_hint(data: Dictionary, hint: String) -> void:
	var seen: Array = _hints(data)
	if not seen.has(hint):
		seen.append(hint)
	data["hints"] = seen


static func _hints(data: Dictionary) -> Array:
	return _list(data, "hints")


static func _list(data: Dictionary, key: String) -> Array:
	var stored: Variant = data.get(key)
	if stored is Array:
		var list: Array = stored
		return list
	return []


static func _airport(data: Dictionary, airport: String) -> Dictionary:
	# A look leaves no trace: a career somebody only looked at would count as one that was begun.
	var begun: Variant = data.get("airports")
	if not begun is Dictionary:
		return {}
	var airports: Dictionary = begun
	var stored: Variant = airports.get(airport)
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
