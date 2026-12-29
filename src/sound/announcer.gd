class_name Announcer
extends Node
## The loudspeakers of the hall. A voice in no language says what the caption says in words, only
## for what matters, and never twice in a minute and a half: whoever talks all day is not heard.
## Which sentences there are stands in content/announcements.json, with their length in seconds.

const LAST_CALL: String = "last_call"
const GATE_CHANGE: String = "gate_change"
const TROUBLE: String = "trouble"
const FILE: String = "announcements.json"
const FOLDER: String = "res://assets/audio/announcements"
## Seconds of the player between two of them.
const EVERY: float = 90.0
## The gong comes first. Trouble has a longer one.
const AFTER_GONG: float = 1.7
const AFTER_TROUBLE: float = 3.2

## Nobody says anything while it is on.
var is_held: bool = false

var _lengths: Dictionary
var _airport: String = ""
var _kind: String = ""
var _now: float = 0.0
var _last: float = -INF
var _wait: float = 0.0
var _player: AudioStreamPlayer = AudioStreamPlayer.new()


func _init() -> void:
	_lengths = ContentFiles.parsed(FILE)
	_player.bus = SoundBuses.ANNOUNCEMENTS
	add_child(_player)


## Whose hall it is from now on. What was about to be said stays unsaid.
func enter(airport_id: String) -> void:
	_airport = airport_id if _lengths.has(airport_id) else ""
	_kind = ""
	is_held = false
	_player.stop()
	if _airport.is_empty():
		return
	for kind: String in Fields.group(_lengths, _airport):
		ResourceLoader.load_threaded_request(path_of(_airport, kind))


func airports() -> PackedStringArray:
	return PackedStringArray(_lengths.keys())


func may_speak() -> bool:
	return not is_held and not _airport.is_empty() and _now - _last >= EVERY


## The voice follows when the gong is over. Says after how many seconds the hall is quiet, 0 when it
## stays silent.
func announce(kind: String) -> float:
	if not may_speak():
		return 0.0
	_last = _now
	_kind = kind
	_wait = AFTER_TROUBLE if kind == TROUBLE else AFTER_GONG
	return _wait + Fields.number(Fields.group(_lengths, _airport), kind)


## What the caption says.
func line(kind: String) -> String:
	return "ANNOUNCE_%s_%s" % [_airport.to_upper(), kind.to_upper()]


func is_speaking() -> bool:
	return _player.playing


func advance(delta: float) -> void:
	_now += delta
	if _kind.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_player.stream = load(path_of(_airport, _kind))
	_player.play()
	_kind = ""


static func path_of(airport_id: String, kind: String) -> String:
	return "%s/%s_%s.ogg" % [FOLDER, airport_id, kind]
