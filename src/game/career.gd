class_name Career
extends RefCounted
## The airports of a career in the save: which one is played, and how one is written back.

## Kept with the hints, so that the last page comes once.
const ENDING: String = "ending"
## What the simulation remembers of the last bag, see `quill.home` in content/stories.json.
const LAST_BAG: String = "quill_home_"


## The airport "Continue" leads to.
static func current_id() -> String:
	var id: String = SaveProfile.current(Save.data)
	return id if Edition.airports().has(id) else Catalog.airports()[0]


## Opens the airport "Continue" leads to. Null when it was played and no text of it can be read:
## `Airport.refusal` says why, and nothing is changed until the player has decided.
static func open_current() -> Airport:
	return _open(current_id())


## The airport "Continue" leads to, only to look at: nothing in the save is touched, and nothing of
## it is ever written. Null when there is none that can be read.
static func copy_of_current() -> Airport:
	var id: String = SaveProfile.current(Save.data)
	if not Edition.airports().has(id) or not SaveProfile.has_begun(Save.data, id):
		return null
	for text: String in Save.texts_of(_file_of(id)):
		var airport: Airport = Airport.open(id, 0, text)
		if airport != null:
			return airport
	return null


## Whether the last bag of all has come to its end and nobody has seen the last page yet. It asks the
## airport and not the scene: whoever closed the game in between finds the page all the same.
static func is_ending(airport: Airport) -> bool:
	var is_last: bool = airport.id == Catalog.airports()[-1] and Session.is_career()
	var is_over: bool = is_last and not airport.is_day() and not end_of_last_bag(airport).is_empty()
	return is_over and not SaveProfile.has_seen_hint(Save.data, ENDING)


## How the last bag ended, `home`, `kept` or `missed`, and "" before it came.
static func end_of_last_bag(airport: Airport) -> String:
	for flag: String in Fields.list(airport.sim.books(), "flags"):
		if flag.begins_with(LAST_BAG):
			return flag.trim_prefix(LAST_BAG)
	return ""


## Keeps the airport as it stood when the lights went down, to see the last evening again.
static func keep_ending(airport: Airport) -> void:
	Save.keep_world(_file_of(ENDING), airport.sim)


static func has_kept_ending() -> bool:
	return SaveProfile.has_seen_hint(Save.data, ENDING) and not _ending_texts().is_empty()


## The last evening once more. Null when it cannot be read any more.
static func open_ending() -> Airport:
	for text: String in _ending_texts():
		var airport: Airport = Airport.open(Catalog.airports()[-1], 0, text)
		if airport != null:
			return airport
	return null


static func _ending_texts() -> PackedStringArray:
	return Save.texts_of(_file_of(ENDING))


## The last finished airport before `airport`, as it was left, or null when there is none to come
## from.
static func before(airport: Airport) -> Airport:
	for index: int in range(Catalog.airports().find(airport.id) - 1, -1, -1):
		var id: String = Catalog.airports()[index]
		if SaveProfile.is_finished(Save.data, id):
			return _open(id)
	return null


## A fresh start at an airport that cannot be read. The old text is only put aside, and what was
## reached there stays reached.
static func start_again(id: String) -> void:
	Save.put_world_aside(_file_of(id))
	keep(_begin(id))
	Save.save_game()


## The day that runs begins once more, with the machine and the money of this morning.
static func begin_day_again(airport: Airport) -> bool:
	return airport.is_day() and Save.back_to_morning(_file_of(airport.id))


## Puts the state of an airport into the save and makes it the one that is played.
static func keep(airport: Airport, is_morning: bool = false) -> void:
	var books: Dictionary = airport.sim.books()
	Save.keep_world(_file_of(airport.id), airport.sim, is_morning)
	SaveProfile.store_airport(
		Save.data,
		airport.id,
		Fields.whole(books, "day"),
		Fields.flag(books, "finished"),
		Fields.list(books, "medals"),
		airport.sim.has_star(),
		Fields.whole(books, "carried")
	)
	SaveProfile.store_memory(Save.data, books)


static func _file_of(id: String) -> String:
	return WorldFiles.name_of(SaveProfile.slot(Save.data), id)


static func _open(id: String) -> Airport:
	if not SaveProfile.has_begun(Save.data, id):
		return _begin(id)
	return open_first(_file_of(id), func(text: String) -> Airport: return Airport.open(id, 0, text))


## The first evening of an airport. Who comes there may know what happened at the others.
static func _begin(id: String) -> Airport:
	var airport: Airport = Airport.open(id, randi())
	var memory: Dictionary = SaveProfile.memory(Save.data)
	if memory.values().any(func(list: Array) -> bool: return not list.is_empty()):
		airport.order(memory.merged({"do": "remember"}))
	return airport


## Opens the newest text of an airport that can be read. One of a newer version of the game is not
## passed over for an older one: it waits for the update.
static func open_first(world: String, open: Callable) -> Airport:
	var texts: PackedStringArray = Save.texts_of(world)
	Airport.refusal = "missing"
	for index: int in texts.size():
		var airport: Airport = open.call(texts[index])
		if airport != null:
			if index > 0:
				Save.put_world_aside(world)
				Events.toast_requested.emit("TOAST_SAVE_RECOVERED")
			return airport
		push_warning("Airport %s cannot be opened: %s" % [world, Airport.refusal])
		if Airport.is_from_newer_game():
			break
	return null
