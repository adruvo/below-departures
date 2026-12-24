class_name SoundBeds
extends Node
## What is always there: the belts, which get fuller with the load, people in the hall, and the
## empty hall at night. They fade into each other and never stop with a click.

const BELTS: PackedStringArray = ["belt_empty", "belt_busy", "belt_full"]
const HALL: String = "hall"
const NIGHT: String = "night"
const SILENT: float = -60.0
## Decibels of the belts from close by, and what a far camera takes away.
const BELT_LEVEL: float = 8.0
const BELT_FAR: float = -6.0
const HALL_LEVEL: float = -17.0
const HALL_NEAR: float = -6.0
const NIGHT_LEVEL: float = -19.0
## What a jam takes away from the belts.
const JAM_TAKES: float = 0.55
const LOAD_SECONDS: float = 3.0
const FADE_SECONDS: float = 0.8

var share: float = 0.0
var closeness: float = 1.0
var is_running: bool = false
var is_night: bool = false
var is_jammed: bool = false

var _players: Dictionary[String, AudioStreamPlayer] = {}
var _gains: Dictionary[String, float] = {}
var _load: float = 0.0
var _open: float = 0.0
var _night: float = 0.0
var _jam: float = 0.0


func set_up(bank: SoundBank) -> void:
	for bed: String in BELTS + PackedStringArray([HALL, NIGHT]):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = bank.bed(bed)
		player.bus = SoundBuses.BEDS
		player.volume_db = SILENT
		add_child(player)
		player.play()
		player.stream_paused = true
		_players[bed] = player
		_gains[bed] = bank.bed_gain(bed)


func _process(delta: float) -> void:
	_load = _towards(_load, share, delta, LOAD_SECONDS)
	_open = _towards(_open, float(is_running), delta, FADE_SECONDS)
	_night = _towards(_night, float(is_night), delta, FADE_SECONDS)
	_jam = _towards(_jam, float(is_jammed), delta, FADE_SECONDS)
	var far: float = 1.0 - closeness
	var belts: float = db_to_linear(BELT_LEVEL + BELT_FAR * far)
	belts *= _open * (1.0 - JAM_TAKES * _jam)
	var levels: PackedFloat32Array = crossfade(_load)
	for index: int in BELTS.size():
		_set_level(BELTS[index], belts * levels[index])
	_set_level(HALL, db_to_linear(HALL_LEVEL + HALL_NEAR * closeness) * _open)
	_set_level(NIGHT, db_to_linear(NIGHT_LEVEL) * _night)


## How much of the empty, the busy and the full belt is heard; together always the same power.
static func crossfade(share_now: float) -> PackedFloat32Array:
	var low: float = clampf(share_now * 2.0, 0.0, 1.0) * PI / 2.0
	var high: float = clampf(share_now * 2.0 - 1.0, 0.0, 1.0) * PI / 2.0
	return [cos(low), sin(low) * cos(high), sin(high)]


## A bed that nobody hears costs nothing.
func _set_level(bed: String, linear: float) -> void:
	var level: float = linear_to_db(maxf(linear, 0.0001)) + _gains[bed]
	_players[bed].stream_paused = linear < 0.001
	_players[bed].volume_db = maxf(level, SILENT)


static func _towards(now: float, goal: float, delta: float, seconds: float) -> float:
	return lerpf(now, goal, 1.0 - exp(-delta / seconds))
