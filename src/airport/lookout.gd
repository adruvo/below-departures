class_name Lookout
extends RefCounted
## Watches the airport while time runs ahead and says when the player is needed: a jam, a lost bag,
## trouble. Every one of these stops the clock once a day, so nobody is told the same thing twice.

## Events that only happen when somebody should look.
const CALLS: PackedStringArray = ["lost", "harmed", "special_bag", "incident", "fuse_blown"]

var _airport: Airport
var _known: Dictionary[String, bool] = {}
var _is_needed: bool = false


static func over(airport: Airport) -> Lookout:
	var lookout: Lookout = Lookout.new()
	lookout._airport = airport
	airport.happened.connect(lookout._on_event)
	return lookout


## Everything that is wrong right now is known: the player saw it and runs ahead anyway.
func begin() -> void:
	_note_jams()
	_is_needed = false


## Whether something new asks for the player since `begin`.
func is_needed() -> bool:
	_note_jams()
	return _is_needed


func _on_event(event: Dictionary) -> void:
	var type: String = event["type"]
	if type == "day_started":
		_known.clear()
	elif CALLS.has(type):
		# Of one thing at one place: the reason of a loss, the stage of an incident, the kind of bag.
		var what: String = str(event.get("reason", event.get("stage", event.get("bag", ""))))
		_note("%s %s %s" % [type, what, event["cell"]])


func _note_jams() -> void:
	var jams: PackedInt32Array = _airport.sim.jams()
	for index: int in range(0, jams.size(), 3):
		_note("jam %d %d" % [jams[index], jams[index + 1]])


func _note(thing: String) -> void:
	if not _known.has(thing):
		_known[thing] = true
		_is_needed = true
