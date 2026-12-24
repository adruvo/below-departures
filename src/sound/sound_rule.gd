class_name SoundRule
extends RefCounted
## How one sound of content/sounds.json is treated: its right to be heard, how often it may come,
## and which tones it is played with when it has no recording of its own.

## Who is heard first. Every rank has voices of its own, see VoicePool.
enum Rank { TROUBLE, HAND, INTERFACE, AIRPORT, MACHINE }

const RANKS: Dictionary[String, Rank] = {
	"trouble": Rank.TROUBLE,
	"hand": Rank.HAND,
	"interface": Rank.INTERFACE,
	"airport": Rank.AIRPORT,
	"machine": Rank.MACHINE,
}

var name: StringName
var rank: Rank
## Seconds of the player between two of them.
var gap: float = 0.0
## Decibels added to what the file is played at.
var level: float = 0.0
## Translation key, "" for a sound that says nothing new.
var caption: String = ""
## The sound beside it whose caption is enough for both.
var told_by: StringName
## The motion of the simulation (sim::event::MotionKind) that makes it, or -1.
var motion: int = -1
## How much a body of the machine wants to be heard among others. 0 has no body.
var weight: float = 0.0
## Which voice answers in the chord of the music, "" for none.
var voice: String = ""
## Notes it keeps when the machine plays no tones. `gap` then says how often.
var plain: PackedInt32Array = PackedInt32Array()
## Who plays its tones, "" for a sound with a recording.
var instrument: String = ""
## Tones as places in the gong of the piece that plays.
var gong: PackedInt32Array = PackedInt32Array()
## Tones as half tones above the home of the piece.
var steps: PackedInt32Array = PackedInt32Array()
## So many tones up the chord of the moment.
var climbs: int = 0
## Steps of the music between two tones, 0 for the usual three quarters of a beat.
var spacing: int = 0
## Rings only when no other gong does.
var waits: bool = false
## Plays the home an octave lower when the last tone has rung.
var answer: String = ""


static func read(sound: String, from: Dictionary) -> SoundRule:
	var rule: SoundRule = SoundRule.new()
	rule.name = sound
	rule.rank = RANKS[from["rank"]]
	rule.gap = _number(from, "gap")
	rule.level = _number(from, "level")
	rule.weight = _number(from, "weight")
	rule.caption = str(from.get("caption", ""))
	rule.told_by = str(from.get("told_by", ""))
	rule.voice = str(from.get("voice", ""))
	rule.instrument = str(from.get("instrument", ""))
	rule.answer = str(from.get("answer", ""))
	rule.waits = Fields.flag(from, "waits")
	rule.climbs = int(_number(from, "climbs"))
	rule.spacing = int(_number(from, "spacing"))
	rule.motion = Fields.whole(from, "motion") if from.has("motion") else -1
	rule.plain = _whole_numbers(from, "plain")
	rule.gong = _whole_numbers(from, "gong")
	rule.steps = _whole_numbers(from, "steps")
	return rule


## Whether it is made of single tones instead of a recording.
func is_phrase() -> bool:
	return not instrument.is_empty()


static func _number(from: Dictionary, key: String) -> float:
	return Fields.number(from, key) if from.has(key) else 0.0


static func _whole_numbers(from: Dictionary, key: String) -> PackedInt32Array:
	return PackedInt32Array(Fields.list(from, key)) if from.has(key) else PackedInt32Array()
