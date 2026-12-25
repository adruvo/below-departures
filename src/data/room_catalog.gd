class_name RoomCatalog
extends RefCounted
## The boards of the Model Room: content/boards.json says which lie in which drawer,
## content/answers.json what our bots found on them. The demo has neither, its room is empty.

const FILE: String = "boards.json"
const ANSWERS: String = "answers.json"
## The numbers of a solution in the order of the rules, less is better in each.
const NUMBERS: PackedStringArray = ["price", "room", "time"]

static var _drawers: Array[Dictionary] = []
static var _answers: Dictionary = {}


## Each {needs, solved, boards}, see native/sim/src/content/board.rs. Not to be changed.
static func drawers() -> Array[Dictionary]:
	if _drawers.is_empty() and ContentFiles.has(FILE):
		var all: Array = ContentFiles.parsed(FILE)["drawers"]
		_drawers.assign(all)
	return _drawers


static func boards(drawer: int) -> PackedStringArray:
	var all: Array = drawers()[drawer]["boards"]
	return PackedStringArray(all)


## The drawer a board lies in, -1 when there is no such board.
static func drawer_of(board: String) -> int:
	for drawer: int in drawers().size():
		if boards(drawer).has(board):
			return drawer
	return -1


## The number of a board in the room, from 1 on, 0 when there is no such board.
static func number_of(board: String) -> int:
	var before: int = 0
	for drawer: int in drawers().size():
		var place: int = boards(drawer).find(board)
		if place >= 0:
			return before + place + 1
		before += boards(drawer).size()
	return 0


## What our bots found, each {price, room, time, code}.
static func answers(board: String) -> Array[Dictionary]:
	if _answers.is_empty():
		_answers = ContentFiles.parsed(ANSWERS)
	var known: Array = _answers.get(board, [])
	var found: Array[Dictionary] = []
	found.assign(known)
	return found


## The numbers of an answer in the order of `NUMBERS`.
static func numbers_of(answer: Dictionary) -> PackedInt32Array:
	var numbers: PackedInt32Array = []
	for number: String in NUMBERS:
		var value: float = answer[number]
		numbers.append(int(value))
	return numbers
