class_name ModelBoard
extends RefCounted
## Boards of the Model Room as airports: small, with fixed gates and flights, one evening long. See
## docs/architecture.md, "The Model Room".


## A board nobody plays, only its content.
static func content_of(board: String) -> SimWorld:
	var sim: SimWorld = SimWorld.new()
	var problem: String = sim.read_board(board, ContentFiles.text)
	assert(problem.is_empty(), problem)
	return sim


## A board before it opens: as it is given, or with the machine of a solution. One that does not fit
## any more leaves the board as it is given.
static func open(board: String, solution: String = "") -> Airport:
	var sim: SimWorld = content_of(board)
	sim.begin(0)
	if not solution.is_empty():
		sim.lay(solution)
	return Airport.around(sim, board)


static func title(board: String) -> String:
	return "MODEL_" + board.to_upper()


## What is asked, in one sentence.
static func request(board: String) -> String:
	return title(board) + "_ASK"
