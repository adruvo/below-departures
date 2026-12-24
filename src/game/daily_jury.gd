class_name DailyJury
extends Node
## Looks at the best of a schedule before anybody sees them: the plan that came with a score is
## played again, and a score it does not earn is left out. One after the other, beside the game.

## The rows that hold so far, with their own ranks. `is_over` when nothing is left to look at.
signal judged(rows: Array[Dictionary], refused: int, is_over: bool)

## Lines on a page, and the one of the player below them.
const MOST_ROWS: int = 10

## The airport of that day, only read.
var sim: SimWorld

var _date: int
var _jury: Jury = Jury.new()
var _waiting: Array[Dictionary] = []
var _good: Array[Dictionary] = []
var _refused: int = 0
var _is_busy: bool = false


static func create(date: int) -> DailyJury:
	var jury: DailyJury = DailyJury.new()
	jury._date = date
	jury.sim = Airport.content_of(Airport.daily_id(date))
	return jury


func look_at(rows: Array[Dictionary]) -> void:
	_waiting = rows.duplicate()
	_good = []
	_refused = 0
	_is_busy = false
	_next()


func _process(_delta: float) -> void:
	if not _is_busy:
		return
	var till: int = _jury.verdict()
	if till == Jury.THINKING:
		return
	_is_busy = false
	var row: Dictionary = _waiting.pop_front()
	if till == Fields.whole(row, "score"):
		row["rank"] = Fields.whole(row, "rank") - _refused
		_good.append(row)
	else:
		_refused += 1
	_next()


func _next() -> void:
	while _good.size() >= MOST_ROWS and not _waiting.is_empty():
		if Fields.flag(_waiting[0], "is_me"):
			break
		_waiting.pop_front()
	judged.emit(_good, _refused, _waiting.is_empty())
	if not _waiting.is_empty():
		var plan: PackedByteArray = _waiting[0]["plan"]
		_jury.hear(sim, "daily", _date, plan)
		_is_busy = true
