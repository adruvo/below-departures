class_name FinaleScript
extends RefCounted
## What happens on the last evening, and when. It knows no picture and no sound: it is told how the
## last bag stands and how much time has passed, and says what to show. Every way to the end is one
## that ends: a bag that is stuck is given up when its plane has gone.

signal scene_changed(scene: Scene)
## "" when nobody says anything.
signal line_changed(key: String)
## This guest speaks, -1 when nobody does.
signal guest_spoke(index: int)

enum Scene { NONE, LIGHTS, GLASS, RIDE, END, QUILL, OVER }

const LIGHTS_SECONDS: float = 5.0
const GLASS_SECONDS: float = 6.0
## Long enough to read it twice, and then nobody says a word.
const LINE_SECONDS: float = 4.6
const QUIET_SECONDS: float = 1.8
## Whoever stands further along the way speaks up after so long, when the bag does not come.
const PATIENCE: float = 5.0
const END_SECONDS: float = 7.0
const QUILL_SECONDS: float = 8.0
const ENDS: Dictionary[String, String] = {
	"home": "ENDING_HOME", "kept": "ENDING_KEPT", "missed": "ENDING_MISSED"
}

var scene: Scene = Scene.NONE
## How the bag ended, "" while nobody knows.
var end: String = ""
## How many guests the bag has come to.
var passed: int = 0
## The player wants to see how it ends.
var is_skipping: bool = false

var _guests: Array[FinaleGuests.Guest] = []
var _left: float = 0.0
var _quiet: float = 0.0
var _next: int = 0
var _has_begun: bool = false
var _has_waited: bool = false


func _init(guests: Array[FinaleGuests.Guest]) -> void:
	_guests = guests


## Seconds that the bag still has to ride for everybody to have their say, and for the silence at
## the end of it.
func seconds_of_ride() -> float:
	var one: float = LINE_SECONDS + QUIET_SECONDS
	var lines: int = _guests.size() - _next + 2 - int(_has_begun) - int(_has_waited)
	return lines * one + clampf(_left + QUIET_SECONDS - _quiet, 0.0, one)


## Seconds until the ride begins.
func seconds_to_ride() -> float:
	match scene:
		Scene.LIGHTS:
			return _left + GLASS_SECONDS
		Scene.GLASS:
			return _left
	return 0.0


func is_running() -> bool:
	return scene != Scene.NONE and scene != Scene.OVER


## Past everything that is said on the way, to the end of the bag.
func skip() -> void:
	is_skipping = scene < Scene.END
	if is_skipping:
		_left = 0.0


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
	if scene == Scene.RIDE:
		_ride(seconds)
	elif _left <= 0.0:
		_go_on()


func _go_on() -> void:
	match scene:
		Scene.LIGHTS:
			_go(Scene.GLASS, 0.0 if is_skipping else GLASS_SECONDS, "ENDING_GLASS")
		Scene.GLASS:
			_go(Scene.RIDE, 0.0, "")
		Scene.END:
			_go(Scene.QUILL, QUILL_SECONDS, "ENDING_QUILL")
		Scene.QUILL:
			_go(Scene.OVER, 0.0, "")


## One after the other, as the bag comes by, and a silence after each of them.
func _ride(seconds: float) -> void:
	if _left > 0.0 and not is_skipping:
		return
	if _quiet == 0.0 and _has_begun:
		guest_spoke.emit(-1)
		line_changed.emit("")
	_quiet += seconds
	if _has_begun and _quiet < QUIET_SECONDS and not is_skipping:
		return
	if not end.is_empty():
		guest_spoke.emit(-1)
		_go(Scene.END, END_SECONDS, ENDS[end])
	elif not is_skipping:
		_let_speak()


func _let_speak() -> void:
	if not _has_begun:
		_has_begun = true
		_say("ENDING_TROLLEY")
	elif _next < _guests.size():
		if passed > _next or _quiet > PATIENCE:
			guest_spoke.emit(_next)
			_say(_guests[_next].says())
			_next += 1
	elif not _has_waited:
		_has_waited = true
		_say("ENDING_WAIT")


func _say(line: String) -> void:
	_left = LINE_SECONDS
	_quiet = 0.0
	line_changed.emit(line)


func _go(next: Scene, seconds: float, line: String) -> void:
	scene = next
	_left = seconds
	scene_changed.emit(scene)
	line_changed.emit(line)
