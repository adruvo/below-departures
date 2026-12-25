class_name ModelTable
extends RefCounted
## A board of the Model Room on the table: everything its screen can do. The parts are laid through
## `airport` like everywhere else; here is what only a board has.

## The board stands there afresh. `airport` is the same object with another world in it.
signal opened

var board: String
var airport: Airport

## The solution was handed in already.
var _is_kept: bool = false


func _init(board_id: String, solution: String = "") -> void:
	board = board_id
	airport = ModelBoard.open(board, solution)
	airport.is_silent = now().is_silent


## Lets the bags come. Returns why not, or "".
func run() -> String:
	return airport.order({"do": "open_day"})


## The next try, with the machine as it is. Also in the middle of a run.
func again() -> void:
	_open(airport.sim.solution())


## The board as it was given.
func clear() -> void:
	_open("")


## Another machine, of a friend or one that was kept. Returns why it does not fit, or "".
func lay(solution: String) -> String:
	var trial: Airport = ModelBoard.open(board)
	var problem: String = trial.sim.lay(solution)
	if problem.is_empty():
		_open(solution)
	return problem


## The machine as a code for others.
func code() -> String:
	return airport.sim.solution()


func now() -> BoardNow:
	var state: BoardNow = BoardNow.new()
	var size: Vector2i = airport.sim.size_of_machine()
	state.price = size.x
	state.room = size.y
	state.is_running = airport.is_day()
	var books: Dictionary = airport.sim.books()
	state.is_over = not state.is_running and Fields.whole(books, "day") > 1
	var rules: Dictionary = airport.sim.rules()
	state.is_silent = rules.get("is_silent", false)
	if rules.has("most_changes"):
		state.changes_left = Fields.whole(rules, "most_changes") - airport.sim.changes()
	if state.is_over:
		var report: Dictionary = Fields.group(books, "report")
		state.delivered = Fields.whole(report, "delivered")
		state.planned = Fields.whole(report, "planned")
		for contract: Dictionary in Fields.list(report, "contracts"):
			state.wish = contract.get("wish", {})
		var numbers: PackedInt32Array = airport.sim.scores()
		state.is_solved = not numbers.is_empty()
		state.time = numbers[2] if state.is_solved else -1
	return state


## After the last bag: keeps a solution in the profile and hands its numbers in, those that are the
## best of this player now. Returns their places in `RoomCatalog.NUMBERS`.
func finish(data: Dictionary) -> PackedInt32Array:
	var numbers: PackedInt32Array = airport.sim.scores()
	if _is_kept or not now().is_over or numbers.is_empty():
		return []
	_is_kept = true
	var edition: int = airport.sim.edition()
	var won: PackedInt32Array = RoomProfile.keep(data, board, code(), numbers, edition)
	var plan: PackedByteArray = airport.sim.plan()
	for number: int in won:
		var leaderboard: String = BoardJury.leaderboard(board, number, edition)
		Platform.backend.submit_score(leaderboard, numbers[number], plan)
	return won


## What is wrong with the machine, each in a few words. At a repair the slip of the board says so
## from then on.
func ask_what_is_wrong(data: Dictionary) -> PackedStringArray:
	if now().is_silent:
		RoomProfile.mark_told(data, board)
		airport.is_silent = false
		airport.tell_all()
	var answers: PackedStringArray = []
	var wrong: Array = airport.sim.faults()
	if now().is_over:
		wrong = Fields.list(Fields.group(airport.sim.books(), "report"), "damages")
	for why: Dictionary in wrong:
		var answer: String = CauseText.title(airport, why)
		if not answers.has(answer):
			answers.append(answer)
	return answers


func _open(solution: String) -> void:
	# The airport stays the same object: a whole picture and its interface hang on it.
	var fresh: Airport = ModelBoard.open(board, solution)
	var refusal: String = airport.sim.resume(fresh.sim.save_text())
	assert(refusal.is_empty(), refusal)
	airport.refresh_look()
	_is_kept = false
	opened.emit()
