class_name MusicPlan
extends RefCounted
## Which piece plays, and when it is silent. A piece is played in rounds: the band alone, the band
## with the tune, and rounds in which nobody plays, so that a tune stays welcome. At night the tune
## is a few phrases over a quiet ground.

enum Mood { MENU, BUILD, DAY }
enum Round { REST, BAND, TUNE }

## A third of the day and more than half of the night have no music.
const ROUNDS: Dictionary[Mood, Array] = {
	Mood.MENU: [Round.TUNE, Round.BAND, Round.REST],
	Mood.BUILD: [Round.TUNE, Round.REST, Round.TUNE, Round.REST, Round.REST],
	Mood.DAY: [Round.BAND, Round.TUNE, Round.REST],
}

var _mood: Mood
var _pieces: Array[StringName] = []
var _rounds: Array = []
var _next: int = 0
## The round that asked for its tune last, and what it was told.
var _asked: int = -1
var _is_granted: bool = false
var _is_rest_due: bool = true


func _init(mood: Mood, pieces: Array[StringName], first: int = 0) -> void:
	_mood = mood
	_pieces = pieces
	_rounds = ROUNDS[mood].duplicate()
	_next = first


## The piece whose turn it is.
func piece() -> StringName:
	return _pieces[_next % _pieces.size()]


## What happens in a round of this piece.
func round_at(index: int) -> Round:
	return _rounds[mini(index, _rounds.size() - 1)]


## A round gets its tune only when nobody has heard that for a long time.
func has_tune(index: int, heard: MusicLog) -> bool:
	if round_at(index) != Round.TUNE:
		return false
	if _asked != index:
		_asked = index
		_is_granted = heard.is_fresh(piece())
		if _is_granted:
			heard.hear(piece())
	return _is_granted


## Whether a rest comes after this round. In a rush it may be one that is given up.
func rests_after(index: int, is_rush: bool) -> bool:
	return is_resting(index + 1) and (_is_rest_due or not is_rush)


## The hall is full, and the next piece comes at once instead of a rest. Only every second rest is
## given up, and never the first one: a crowded machine alone is worth hearing too.
func skip_rest(index: int) -> void:
	_is_rest_due = not _is_rest_due
	if _is_rest_due:
		_rounds.resize(index)


## Whether nobody plays in a round, or the piece has had all of them.
func is_resting(index: int) -> bool:
	return is_over(index) or round_at(index) == Round.REST


## Whether the piece has had all its rounds.
func is_over(index: int) -> bool:
	return index >= _rounds.size()


## The next piece is another one, where there is more than one.
func go_on() -> void:
	_next += 1
	_asked = -1
	_rounds = ROUNDS[_mood].duplicate()
