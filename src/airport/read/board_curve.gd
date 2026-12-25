class_name BoardCurve
extends RefCounted
## How the solutions of others lie, for one number of a board. Less is better, so the best are on
## the left.

const MOST_COLUMNS: int = 12

## The least number of each column, and how many solutions are in it.
var starts: PackedInt32Array = []
var counts: PackedInt32Array = []
## The column of the player, -1 without a solution.
var mine: int = -1
## The best that others have, -1 without any.
var best_of_others: int = -1
## These are the answers of our own bots, and the page says so.
var is_by_bots: bool = false


## `values` are the numbers of others, `own` is -1 without one.
static func of(values: PackedInt32Array, own: int) -> BoardCurve:
	var curve: BoardCurve = BoardCurve.new()
	var all: Array = Array(values)
	if own >= 0:
		all.append(own)
	if all.is_empty():
		return curve
	if not values.is_empty():
		curve.best_of_others = Array(values).min()
	var least: int = all.min()
	var most: int = all.max()
	var width: int = ceili((most - least + 1) / float(MOST_COLUMNS))
	for column: int in int((most - least) / float(width)) + 1:
		curve.starts.append(least + column * width)
		curve.counts.append(0)
	for value: int in values:
		curve.counts[int((value - least) / float(width))] += 1
	if own >= 0:
		curve.mine = int((own - least) / float(width))
	return curve


## Whether nobody else has a better number than `own`.
func is_unbeaten(own: int) -> bool:
	return best_of_others >= 0 and own <= best_of_others


## The same for the answers of our bots: what there is without anybody else.
static func of_bots(board: String, number: int, own: int) -> BoardCurve:
	var values: PackedInt32Array = []
	for answer: Dictionary in RoomCatalog.answers(board):
		values.append(RoomCatalog.numbers_of(answer)[number])
	var curve: BoardCurve = of(values, own)
	curve.is_by_bots = true
	return curve
