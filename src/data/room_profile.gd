class_name RoomProfile
extends RefCounted
## What the player has solved in the Model Room, in the save data under "room":
## {board: {edition, solutions: [{code, numbers: [price, room, time], edition}], asked}}. It belongs
## to the player like the blueprints, not to one of the careers. The edition beside the solutions is
## that of the last one that was found.

const KEY: String = "room"


## The solutions that are kept: the cheapest, the smallest and the quickest, so at most three.
static func solutions(data: Dictionary, board: String) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	var stored: Variant = _entry(data, board).get("solutions")
	if stored is Array:
		var items: Array = stored
		for item: Variant in items:
			if not item is Dictionary:
				continue
			var solution: Dictionary = item
			if _is_whole(solution):
				kept.append(solution)
	return kept


static func is_solved(data: Dictionary, board: String) -> bool:
	return not solutions(data, board).is_empty()


## The best number there is of one kind, -1 before the board was solved. What was found under an
## older edition of the board only counts as long as there is nothing newer.
static func best(data: Dictionary, board: String, number: int) -> int:
	var found: Dictionary = best_solution(data, board, number)
	return -1 if found.is_empty() else numbers_of(found)[number]


## The solution that is best in one number, {} before the board was solved.
static func best_solution(data: Dictionary, board: String, number: int) -> Dictionary:
	return _best_of(solutions(data, board), number, _newest(data, board))


## Puts a solution to the others. Whichever is best at nothing any more is dropped. Returns the
## places of the numbers in which this one is the best now.
static func keep(
	data: Dictionary, board: String, code: String, numbers: PackedInt32Array, edition: int
) -> PackedInt32Array:
	var before: Array[Dictionary] = solutions(data, board)
	var all: Array[Dictionary] = before
	all = all.filter(func(old: Dictionary) -> bool: return old["code"] != code)
	var fresh: Dictionary = {"code": code, "numbers": Array(numbers), "edition": edition}
	all.append(fresh)
	var kept: Array[Dictionary] = []
	var won: PackedInt32Array = []
	for number: int in RoomCatalog.NUMBERS.size():
		var first: Dictionary = _best_of(all, number, edition)
		var old: Dictionary = _best_of(before, number, edition)
		# The same machine once more, or one that is as good, is no new best.
		if first == fresh and (old.is_empty() or numbers_of(old)[number] > numbers[number]):
			won.append(number)
		if not kept.has(first):
			kept.append(first)
	var entry: Dictionary = _entry(data, board).duplicate()
	entry["solutions"] = kept
	entry["edition"] = edition
	_room(data)[board] = entry
	return won


## The machine as it was left the last time, "" for an empty board.
static func draft(data: Dictionary, board: String) -> String:
	return str(_entry(data, board).get("draft", ""))


static func keep_draft(data: Dictionary, board: String, code: String) -> void:
	var entry: Dictionary = _entry(data, board).duplicate()
	entry["draft"] = code
	_room(data)[board] = entry


## Whether somebody asked what is wrong with the machine. The board has a question mark then.
static func was_told(data: Dictionary, board: String) -> bool:
	return _entry(data, board).get("asked", false) == true


static func mark_told(data: Dictionary, board: String) -> void:
	var entry: Dictionary = _entry(data, board).duplicate()
	entry["asked"] = true
	_room(data)[board] = entry


static func count_solved(data: Dictionary, drawer: int) -> int:
	var is_done: Callable = func(board: String) -> bool: return is_solved(data, board)
	return Array(RoomCatalog.boards(drawer)).filter(is_done).size()


## The door of the room, from the goal of the first airport on.
static func is_room_open(data: Dictionary) -> bool:
	return not Edition.is_demo() and _was_finished(data, Catalog.airports()[0])


## A drawer needs so many boards of the one before, and that one of the careers has come to the last
## airport whose parts its boards use. Of the first one it needs the goal.
static func is_drawer_open(data: Dictionary, drawer: int) -> bool:
	return is_room_open(data) and has_reached(data, drawer) and missing(data, drawer) == 0


static func has_reached(data: Dictionary, drawer: int) -> bool:
	var airport: String = RoomCatalog.drawers()[drawer]["needs"]
	return _careers(data).any(
		func(career: Dictionary) -> bool: return SaveProfile.has_begun(career, airport)
	)


## So many boards of the drawer before are still to be solved.
static func missing(data: Dictionary, drawer: int) -> int:
	var wanted: float = RoomCatalog.drawers()[drawer]["solved"]
	if drawer == 0:
		return 0
	return maxi(int(wanted) - count_solved(data, drawer - 1), 0)


static func numbers_of(solution: Dictionary) -> PackedInt32Array:
	var numbers: Array = solution["numbers"]
	return PackedInt32Array(numbers)


static func edition_of(solution: Dictionary) -> int:
	var edition: float = solution["edition"]
	return int(edition)


static func _was_finished(data: Dictionary, airport: String) -> bool:
	return _careers(data).any(
		func(career: Dictionary) -> bool: return SaveProfile.is_finished(career, airport)
	)


static func _careers(data: Dictionary) -> Array[Dictionary]:
	var careers: Array[Dictionary] = []
	for slot: int in SaveProfile.CAREERS:
		careers.append(SaveProfile.career_in(data, slot))
	return careers


## Of two that are equal in this number the one that is better in the others. Those of an older
## edition come last: nobody knows what they are worth now.
static func _best_of(all: Array[Dictionary], number: int, newest: int) -> Dictionary:
	var found: Dictionary = {}
	for one: Dictionary in all:
		if found.is_empty() or _rank(one, number, newest) < _rank(found, number, newest):
			found = one
	return found


static func _newest(data: Dictionary, board: String) -> int:
	var edition: Variant = _entry(data, board).get("edition")
	if edition is float or edition is int:
		var number: float = edition
		return int(number)
	return 0


static func _rank(solution: Dictionary, number: int, newest: int) -> Array[int]:
	var numbers: PackedInt32Array = numbers_of(solution)
	var is_old: int = 0 if edition_of(solution) == newest else 1
	return [is_old, numbers[number], numbers[0], numbers[1], numbers[2]]


## A file somebody has changed by hand may hold anything.
static func _is_whole(solution: Dictionary) -> bool:
	var numbers: Variant = solution.get("numbers")
	if not (numbers is Array and solution.get("code") is String):
		return false
	var list: Array = numbers
	var is_number: Callable = func(value: Variant) -> bool: return value is int or value is float
	var is_complete: bool = list.size() == RoomCatalog.NUMBERS.size() and list.all(is_number)
	return is_complete and is_number.call(solution.get("edition"))


static func _entry(data: Dictionary, board: String) -> Dictionary:
	var stored: Variant = _room(data).get(board)
	return stored if stored is Dictionary else {}


static func _room(data: Dictionary) -> Dictionary:
	if not data.get(KEY) is Dictionary:
		data[KEY] = {}
	return data[KEY]
