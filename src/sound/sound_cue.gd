class_name SoundCue
extends RefCounted
## One stroke that is about to be heard: which file, when, how loud and from which side.

## Name of a recording, or of an instrument when `note` is not -1.
var sound: StringName
var note: int = -1
var rank: SoundRule.Rank
## Second on the clock of the desk.
var at: float
## Decibels on top of what the file is made for.
var volume: float
## From -1, left, to 1, right.
var pan: float


static func create(what: StringName, by_rank: SoundRule.Rank, when: float) -> SoundCue:
	var cue: SoundCue = SoundCue.new()
	cue.sound = what
	cue.rank = by_rank
	cue.at = when
	return cue


func with(decibels: float, side: float = 0.0) -> SoundCue:
	volume = decibels
	pan = clampf(side, -1.0, 1.0)
	return self


func on_note(midi: int) -> SoundCue:
	note = midi
	return self


func is_tone() -> bool:
	return note >= 0
