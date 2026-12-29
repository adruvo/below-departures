class_name FinaleScript
extends RefCounted
## What happens on the last evening, and when. It knows no picture and no sound: it is told how the
## last bag stands and how much time has passed, and says what to show. Every way to the end is one
## that ends: a bag that is stuck is given up when its plane has gone.

signal scene_changed(scene: Scene)
signal line_changed(key: String)
## This guest speaks, -1 when nobody does.
signal guest_spoke(index: int)

enum Scene { NONE, LIGHTS, GLASS, RIDE, END, QUILL, OVER }

const LIGHTS_SECONDS: float = 5.0
const GLASS_SECONDS: float = 6.0
const SECONDS_A_GUEST: float = 5.0
const END_SECONDS: float = 7.0
const QUILL_SECONDS: float = 8.0
const ENDS: Dictionary[String, String] = {
	"home": "ENDING_HOME", "kept": "ENDING_KEPT", "missed": "ENDING_MISSED"
}

var scene: Scene = Scene.NONE
## How the bag ended, "" while nobody knows.
var end: String = ""

var _guests: Array[FinaleGuests.Guest] = []
var _left: float = 0.0
var _next: int = 0


func _init(guests: Array[FinaleGuests.Guest]) -> void:
	_guests = guests


func is_running() -> bool:
	return scene != Scene.NONE and scene != Scene.OVER


## `farewell` as the simulation tells it, empty when the day is over. `end_known` is how it ended
## then.
func advance(farewell: Dictionary, end_known: String, seconds: float) -> void:
	if scene == Scene.NONE:
		if Fields.flag(farewell, "is_last"):
			_go(Scene.LIGHTS, LIGHTS_SECONDS, "ENDING_LIGHTS")
		return
	if scene == Scene.OVER:
		return
	if end.is_empty():
		end = str(farewell["end"]) if farewell.get("end") != null else end_known
	_left -= seconds
	if scene < Scene.END and not end.is_empty() and scene >= Scene.RIDE:
		guest_spoke.emit(-1)
		_go(Scene.END, END_SECONDS, ENDS[end])
	elif _left <= 0.0:
		_go_on()


func _go_on() -> void:
	match scene:
		Scene.LIGHTS:
			_go(Scene.GLASS, GLASS_SECONDS, "ENDING_GLASS")
		Scene.GLASS:
			scene = Scene.RIDE
			scene_changed.emit(scene)
			_let_speak()
		Scene.RIDE:
			_let_speak()
		Scene.END:
			_go(Scene.QUILL, QUILL_SECONDS, "ENDING_QUILL")
		Scene.QUILL:
			_go(Scene.OVER, 0.0, "")


## First everybody who is there, then the one bag that is not.
func _let_speak() -> void:
	_left = SECONDS_A_GUEST
	var is_there: bool = _next < _guests.size()
	guest_spoke.emit(_next if is_there else -1)
	if is_there:
		line_changed.emit(_guests[_next].says())
	elif _next == _guests.size():
		line_changed.emit("ENDING_TROLLEY")
	elif _next == _guests.size() + 1:
		line_changed.emit("ENDING_WAIT")
	_next += 1


func _go(next: Scene, seconds: float, line: String) -> void:
	scene = next
	_left = seconds
	scene_changed.emit(scene)
	line_changed.emit(line)
