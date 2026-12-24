class_name ScoreJury
extends Node
## Looks at the best of a leaderboard before anybody sees them: the plan that came with a score is
## played again, and a score it does not earn is left out. One after the other, beside the game.
## `DailyJury` and `BoardJury` say what was played.

## The rows that hold so far, with their own ranks. `is_over` when nothing is left to look at.
signal judged(rows: Array[Dictionary], refused: int, is_over: bool)

## Lines on a page, and the one of the player below them.
const MOST_ROWS: int = 10

## The airport or the board that was played, only read.
var sim: SimWorld

var _scenario: String
## What chance decided, see `SimWorld.deal`.
var _deal: int
var _score: int
var _jury: Jury = Jury.new()
var _waiting: Array[Dictionary] = []
var _good: Array[Dictionary] = []
var _refused: int = 0
var _is_busy: bool = false


## `content` has read what was played, `score` is the place of the score among those of the
## scenario.
func _preside(content: SimWorld, scenario: String, deal: int, score: int) -> void:
	sim = content
	_scenario = scenario
	_deal = deal
	_score = score


func look_at(rows: Array[Dictionary]) -> void:
	_waiting = rows.duplicate()
	_good = []
	_refused = 0
	_is_busy = false
	_next()


func _process(_delta: float) -> void:
	if not _is_busy:
		return
	var earned: int = _jury.verdict(_score)
	if earned == Jury.THINKING:
		return
	_is_busy = false
	var row: Dictionary = _waiting.pop_front()
	if earned == Fields.whole(row, "score"):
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
		_jury.hear(sim, _scenario, _deal, plan)
		_is_busy = true
