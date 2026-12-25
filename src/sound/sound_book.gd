class_name SoundBook
extends RefCounted
## Everything in content/sounds.json: the rule of every sound, and how each airport sounds.

const FILE: String = "sounds.json"
const COMMON: String = "default"

var rules: Dictionary[StringName, SoundRule] = {}
## Music of the main menu.
var menu: Array[StringName] = []

var _stages: Dictionary
var _by_motion: Dictionary[int, SoundRule] = {}


func _init() -> void:
	var content: Dictionary = ContentFiles.parsed(FILE)
	var sounds: Dictionary = Fields.group(content, "sounds")
	for sound: String in sounds:
		var rule: SoundRule = SoundRule.read(sound, Fields.group(sounds, sound))
		rules[rule.name] = rule
		if rule.motion >= 0:
			_by_motion[rule.motion] = rule
	menu.assign(Fields.list(content, "menu"))
	_stages = Fields.group(content, "stages")


## The sound of a motion of the simulation, null when it is silent on purpose.
func rule_of_motion(kind: int) -> SoundRule:
	return _by_motion.get(kind)


func stage(airport_id: String) -> SoundStage:
	var merged: Dictionary = Fields.group(_stages, COMMON).duplicate()
	# The boards of the Model Room have no sound of their own.
	if _stages.has(airport_id):
		merged.merge(Fields.group(_stages, airport_id), true)
	return SoundStage.read(merged)
