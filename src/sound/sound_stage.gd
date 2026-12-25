class_name SoundStage
extends RefCounted
## What makes one airport sound like itself: its pieces, its gong, its room, and the instruments
## that the machine plays. content/sounds.json, "stages"; what an airport does not say is "default".

const GOAL: StringName = &"goal"


## An instrument and the note around which it plays.
class Voice:
	extends RefCounted
	var instrument: StringName
	var about: int

	func _init(from: Array) -> void:
		instrument = StringName(str(from[0]))
		var note: float = from[1]
		about = int(note)


var day: Array[StringName] = []
var night: Array[StringName] = []
var gong: StringName
## The feast after a won goal.
var goal: StringName
## Bags below at which everybody plays.
var full: float
var voices: Dictionary[String, Voice] = {}
## Size, damping and wetness of the hall.
var room: Dictionary


static func read(from: Dictionary) -> SoundStage:
	var stage: SoundStage = SoundStage.new()
	stage.day.assign(Fields.list(from, "day"))
	stage.night.assign(Fields.list(from, "night"))
	stage.gong = StringName(str(from["gong"]))
	stage.goal = StringName(str(from["goal"]))
	stage.full = Fields.number(from, "full")
	stage.room = Fields.group(from, "room")
	var voices_there: Dictionary = Fields.group(from, "voices")
	for role: String in voices_there:
		stage.voices[role] = Voice.new(Fields.list(voices_there, role))
	return stage


## The file of a sound: the feast is another one at every airport.
func recording(sound: StringName) -> StringName:
	return goal if sound == GOAL else sound


## How full the airport is for the ear, 0 to 1.
func share(bags: int) -> float:
	return clampf(bags / full, 0.0, 1.0)
