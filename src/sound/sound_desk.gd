class_name SoundDesk
extends RefCounted
## Decides what is heard, when, how loud and from where. It is told what happens and what time it is
## in the music, and hands out the strokes that are due; players and buses are not its business.

## Up to half a frame early is on time.
const EARLY: float = 0.008
## Seconds between the two tones of a cleared bag when nobody keeps time.
const PLAIN_SPACING: float = 0.13
## A row of belts is laid one by one, and a tone climbs the scale of the piece with them.
const LAID: StringName = &"place"
const LAID_EVERY: float = 0.085
const LAID_LEVEL: float = -2.0
const LAID_WITH: StringName = &"marimba"
const LAID_STEPS: PackedInt32Array = [-12, -8, -5, -3, 0, 2, 4, 7, 9, 12]
const LAID_TONE_LEVEL: float = -5.0
const LAID_TONE_RISE: float = 0.4

var book: SoundBook = SoundBook.new()
var stage: SoundStage
## Whether the machine plays along in the chord of the music, or is only wood and rubber.
var has_tones: bool = true
## How full the airport is, and how close the camera, both 0 to 1.
var share: float = 0.0
var closeness: float = 1.0

var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
var _bodies: MachineBodies = MachineBodies.new(_chance)
var _voices: MachineVoices = MachineVoices.new(_chance)
var _signals: SignalDesk = SignalDesk.new()
var _due: Array[SoundCue] = []
var _now: float = 0.0
var _chart: MusicChart
var _moment: float = 0.0


func _init(chance_seed: int = 0) -> void:
	stage = book.stage(SoundBook.COMMON)
	if chance_seed == 0:
		_chance.randomize()
	else:
		_chance.seed = chance_seed


## The chart that plays and the second in it, null while there is no music.
func keep_time(chart: MusicChart, moment: float) -> void:
	if chart != _chart:
		_voices.forget()
	_chart = chart
	_moment = moment


## `side` from -1, left, to 1, right. False when the sound came too soon after the last of its kind.
func say(sound: StringName, side: float = 0.0, louder: float = 0.0) -> bool:
	var rule: SoundRule = book.rules[sound]
	if not _signals.admit(rule, _now):
		return false
	for cue: SoundCue in _signals.say(rule, side, _now, _timing(), _moment, stage):
		cue.volume += louder
		_due.append(cue)
	return true


## So many belts were laid in one stroke.
func lay(count: int) -> void:
	if count <= 1:
		say(LAID)
		return
	var gong: PackedInt32Array = SignalDesk.PLAIN_GONG if _chart == null else _chart.gong
	for index: int in mini(count, LAID_STEPS.size()):
		var at: float = _now + index * LAID_EVERY
		_due.append(SoundCue.create(LAID, SoundRule.Rank.HAND, at).with(LAID_LEVEL))
		if has_tones:
			var tone: SoundCue = SoundCue.create(LAID_WITH, SoundRule.Rank.INTERFACE, at)
			var louder: float = LAID_TONE_LEVEL + LAID_TONE_RISE * index
			_due.append(tone.on_note(gong[-1] + LAID_STEPS[index]).with(louder))


## `count` movements of one kind that the player sees.
func report(rule: SoundRule, count: int, side: float) -> void:
	if rule.weight > 0.0:
		_bodies.report(rule, count, side, _now)
	if rule.voice.is_empty():
		return
	if not has_tones:
		_due.append_array(_plain(rule, side))
	elif _chart != null:
		_voices.report(rule.voice, side, _chart, _moment, share)


## The strokes that are due now.
func advance(delta: float) -> Array[SoundCue]:
	_now += delta
	_due.append_array(_bodies.advance(_now, share, closeness))
	_due.append_array(_signals.advance(_now, _timing(), _moment, stage))
	if _chart != null and has_tones:
		_due.append_array(_voices.advance(_now, _chart, _moment + EARLY, stage, closeness))
	var ready: Array[SoundCue] = []
	var later: Array[SoundCue] = []
	for cue: SoundCue in _due:
		if cue.at <= _now + EARLY:
			ready.append(cue)
		else:
			later.append(cue)
	_due = later
	return ready


## Nothing that waits is played any more.
func forget() -> void:
	_due.clear()
	_bodies.forget()
	_voices.forget()
	_signals.forget()


func _timing() -> MusicChart:
	return _chart if has_tones else null


## Without tones only what tells something has one: read, and cleared.
func _plain(rule: SoundRule, side: float) -> Array[SoundCue]:
	if rule.plain.is_empty() or not _signals.admit(rule, _now):
		return []
	var who: StringName = stage.voices[rule.voice].instrument
	var cues: Array[SoundCue] = []
	for index: int in rule.plain.size():
		var at: float = _now + index * PLAIN_SPACING
		var cue: SoundCue = SoundCue.create(who, SoundRule.Rank.MACHINE, at)
		var volume: float = MachineVoices.LEVEL + MachineVoices.FAR_AWAY * (1.0 - closeness)
		cues.append(cue.on_note(rule.plain[index]).with(volume, side))
	return cues
