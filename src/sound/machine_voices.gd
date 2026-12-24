class_name MachineVoices
extends RefCounted
## The tones with which the machine plays along: every one belongs to the chord of the moment and
## falls on a step of the music that its mask leaves open, so many bags become a figure.

## Tones on one step, and how many steps a tone waits for a free one.
const MOST: int = 2
const PATIENCE: int = 5
## Seconds between two tones of one role, in an empty hall and what a full one adds: the roles take
## turns, and no tone is hammered.
const PAUSE: float = 0.12
const PAUSE_WHEN_FULL: float = 0.25
const MEMORY: float = 20.0
const TIRED: Vector2 = Vector2(1.2, 7.0)
const TIRED_COUNT: float = 16.0
const LEVEL: float = -1.0
const ACCENT: float = 2.0
const FAR_AWAY: float = -5.0
const SPREAD: float = 0.8
const WIDTH: float = 0.8
const BASS: String = "bass"
## A cleared bag says it with two tones, the second one higher.
const UP: String = "up"
const HIGHER: int = 6
const SECOND_LEVEL: float = -2.0

var _chance: RandomNumberGenerator
## Side of every tone that waits, by step and role.
var _waiting: Dictionary[int, Dictionary] = {}
## The last step that each role has taken.
var _taken: Dictionary[String, int] = {}
var _heard: Dictionary[String, PackedFloat64Array] = {}


func _init(chance: RandomNumberGenerator) -> void:
	_chance = chance


## Something moved that has a voice. True when a place was found for it.
func report(role: String, side: float, chart: MusicChart, moment: float, share: float) -> bool:
	var first: int = chart.step_after(moment)
	var pause: int = ceili((PAUSE + PAUSE_WHEN_FULL * share) / chart.step_seconds)
	var rested: int = _taken.get(role, first - pause) + pause
	for step: int in range(first, first + PATIENCE):
		if step < rested or not chart.is_open(step, share):
			continue
		var there: Dictionary = _waiting.get_or_add(step, {})
		if there.size() < MOST and not there.has(role):
			there[role] = side
			_taken[role] = step
			return true
	return false


## The tones that are due at a moment of the music.
func advance(
	now: float, chart: MusicChart, moment: float, stage: SoundStage, closeness: float
) -> Array[SoundCue]:
	var cues: Array[SoundCue] = []
	for step: int in _waiting.keys():
		var at: float = step * chart.step_seconds
		if at > moment:
			continue
		for role: String in _waiting[step]:
			var side: float = _waiting[step][role]
			cues.append_array(_tones(role, step, now, chart, stage, side, closeness))
		_waiting.erase(step)
	return cues


func forget() -> void:
	_waiting.clear()
	_taken.clear()


func _tones(
	role: String,
	step: int,
	now: float,
	chart: MusicChart,
	stage: SoundStage,
	side: float,
	closeness: float
) -> Array[SoundCue]:
	var times: int = _remember(role, now)
	var bar: MusicChart.Bar = chart.bar_at(step)
	var voice: SoundStage.Voice = stage.voices[role]
	var tone: int = bar.bass
	if role != BASS:
		tone = bar.tones[(step * PATIENCE + times) % mini(bar.tones.size(), MusicChart.BEST)]
	var note: int = MusicChart.near(tone, voice.about)
	var tired: float = minf(TIRED.x * log(1.0 + times / TIRED_COUNT) / log(2.0), TIRED.y)
	var volume: float = LEVEL - tired + FAR_AWAY * (1.0 - closeness)
	var spread: float = _chance.randfn(0.0, SPREAD)
	var accent: float = ACCENT if chart.is_first_of_bar(step) else 0.0
	var cues: Array[SoundCue] = [
		_cue(voice.instrument, note, now, volume + spread + accent, side * WIDTH)
	]
	if role == UP:
		var higher: int = MusicChart.near(bar.tones[1], note + HIGHER)
		var later: float = now + chart.step_seconds
		cues.append(_cue(voice.instrument, higher, later, volume + SECOND_LEVEL, side * WIDTH))
	return cues


func _remember(role: String, now: float) -> int:
	if not _heard.has(role):
		_heard[role] = PackedFloat64Array()
	while not _heard[role].is_empty() and _heard[role][0] <= now - MEMORY:
		_heard[role].remove_at(0)
	_heard[role].append(now)
	return _heard[role].size()


static func _cue(who: StringName, note: int, at: float, volume: float, side: float) -> SoundCue:
	return SoundCue.create(who, SoundRule.Rank.MACHINE, at).on_note(note).with(volume, side)
