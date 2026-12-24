class_name NightPhrases
extends RefCounted
## At night nobody plays a whole tune. Over the quiet ground single phrases are set, each at the bar
## for which it was written, with some seconds of silence between two of them.

## Seconds of silence before a phrase, the shortest and the longest that is drawn. Then it waits for
## its bar.
const SILENCE: Vector2 = Vector2(4.0, 8.0)
## In one round of the ground.
const MOST: int = 2
const NONE: int = -1

var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
var _round: int = NONE
var _bar: int = NONE
var _said: int = 0
var _due: float = 0.0


## A seed other than 0 picks the same phrases every time.
func _init(chance_seed: int = 0) -> void:
	if chance_seed == 0:
		_chance.randomize()
	else:
		_chance.seed = chance_seed


## Another piece begins.
func forget() -> void:
	_round = NONE
	_bar = NONE


## The phrase that begins in this moment, or NONE. `moment` goes on over the end of a round.
func next(chart: MusicChart, moment: float, heard: MusicLog) -> int:
	var round_now: int = floori(moment / chart.seconds())
	if round_now != _round:
		_round = round_now
		_said = 0
		_due = moment + _silence()
	var bar: int = floori(moment / chart.bar_seconds())
	if bar == _bar:
		return NONE
	_bar = bar
	if _said >= MOST or moment < _due:
		return NONE
	var left: float = chart.seconds() - fposmod(moment, chart.seconds())
	var choice: PackedInt32Array = PackedInt32Array()
	for index: int in chart.phrases.size():
		var phrase: MusicChart.Phrase = chart.phrases[index]
		var fits: bool = posmod(bar, chart.phrase_bars) == phrase.bar and phrase.seconds <= left
		if fits and heard.is_fresh(phrase_name(chart, index)):
			choice.append(index)
	if choice.is_empty():
		return NONE
	var picked: int = choice[_chance.randi_range(0, choice.size() - 1)]
	heard.hear(phrase_name(chart, picked))
	_said += 1
	_due = moment + chart.phrases[picked].seconds + _silence()
	return picked


static func phrase_name(chart: MusicChart, index: int) -> StringName:
	return StringName("%s_%d" % [chart.piece, index + 1])


func _silence() -> float:
	return _chance.randf_range(SILENCE.x, SILENCE.y)
