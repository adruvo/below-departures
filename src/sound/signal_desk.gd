class_name SignalDesk
extends RefCounted
## What the airport says and what goes wrong. Two alarms never step on each other, one gong rings at
## a time and the others wait for it, and every gong rings in the key and on the beat of the music.

## A gong that has waited this long falls silent. Nothing is lost: the board says it too.
const PATIENCE: float = 3.0
## After its last tone a gong rings alone for a while.
const RINGS: float = 1.0
## Every tone of a phrase is a little softer than the one before it, those of a climb louder.
const FALL: float = -0.8
const CLIMB: float = 0.6
## Where a climb begins, and how far apart its tones lie.
const CLIMB_FROM: int = 60
const CLIMB_BY: int = 5
const CLIMB_TONES: int = 3
## What is used while there is no music to lean on.
const PLAIN_GONG: PackedInt32Array = [71, 69, 76, 74]
const PLAIN_SPACING: float = 0.36
const OCTAVE: int = 12
## Trouble is heard from its side, but never only on one.
const WIDTH: float = 0.5
const GONG: String = "gong"


class Waiting:
	extends RefCounted
	var rule: SoundRule
	var side: float
	var until: float


var _last: Dictionary[StringName, float] = {}
var _waiting: Array[Waiting] = []
var _free_at: float = 0.0


## Whether a sound may come now; it counts as heard when it may.
func admit(rule: SoundRule, now: float) -> bool:
	if rule.gap > 0.0 and now - _last.get(rule.name, -INF) < rule.gap:
		return false
	_last[rule.name] = now
	return true


## `chart` is null when nobody keeps time.
func say(
	rule: SoundRule, side: float, now: float, chart: MusicChart, moment: float, stage: SoundStage
) -> Array[SoundCue]:
	if not rule.is_phrase():
		var cue: SoundCue = SoundCue.create(stage.recording(rule.name), rule.rank, now)
		return [cue.with(rule.level, side * WIDTH)]
	if rule.waits and (now < _free_at or not _waiting.is_empty()):
		var waiting: Waiting = Waiting.new()
		waiting.rule = rule
		waiting.side = side
		waiting.until = now + PATIENCE
		_waiting.append(waiting)
		return []
	return _ring(rule, side, now, chart, moment, stage)


## The next gong in the line, when it is its turn.
func advance(now: float, chart: MusicChart, moment: float, stage: SoundStage) -> Array[SoundCue]:
	while not _waiting.is_empty() and _waiting[0].until < now:
		_waiting.remove_at(0)
	if _waiting.is_empty() or now < _free_at:
		return []
	var next: Waiting = _waiting.pop_front()
	return _ring(next.rule, next.side, now, chart, moment, stage)


func forget() -> void:
	_waiting.clear()
	_free_at = 0.0


func _ring(
	rule: SoundRule, side: float, now: float, chart: MusicChart, moment: float, stage: SoundStage
) -> Array[SoundCue]:
	var start: float = now
	var spacing: float = PLAIN_SPACING
	if chart != null:
		var step: int = chart.step_after(moment)
		start += step * chart.step_seconds - moment
		var steps: int = rule.spacing if rule.spacing > 0 else chart.gong_steps()
		spacing = (1 if rule.climbs > 0 else steps) * chart.step_seconds
	var notes: PackedInt32Array = _notes(rule, chart, moment)
	var who: StringName = stage.gong if rule.instrument == GONG else StringName(rule.instrument)
	var change: float = CLIMB if rule.climbs > 0 else FALL
	var cues: Array[SoundCue] = []
	for index: int in notes.size():
		var cue: SoundCue = SoundCue.create(who, rule.rank, start + index * spacing)
		cues.append(cue.on_note(notes[index]).with(rule.level + change * index, side * WIDTH))
	var end: float = start + (notes.size() - 1) * spacing
	if not rule.answer.is_empty():
		var low: SoundCue = SoundCue.create(StringName(rule.answer), rule.rank, end)
		cues.append(low.on_note(notes[-1] - OCTAVE).with(rule.level))
	if rule.waits:
		_free_at = end + RINGS
	return cues


static func _notes(rule: SoundRule, chart: MusicChart, moment: float) -> PackedInt32Array:
	var gong: PackedInt32Array = PLAIN_GONG if chart == null else chart.gong
	var notes: PackedInt32Array = PackedInt32Array()
	for place: int in rule.gong:
		notes.append(gong[place])
	for step: int in rule.steps:
		notes.append(gong[-1] + step)
	for index: int in rule.climbs:
		var about: int = CLIMB_FROM + CLIMB_BY * index
		var tone: int = gong[-1] % OCTAVE
		if chart != null:
			tone = chart.bar_at(chart.step_after(moment)).tones[index % CLIMB_TONES]
		notes.append(MusicChart.near(tone, about))
	return notes
