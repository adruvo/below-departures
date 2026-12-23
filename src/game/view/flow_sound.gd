class_name FlowSound
extends Node
## The sound of the airport comes from what happens in it: more bags, more wheels; every
## reader and every arm is heard, only thinner the more there are. Closer is louder.

const SILENT: float = -60.0
const NEAR: float = 14.0
const FAR: float = 95.0
## Motions of the simulation (sim::event::MotionKind) that are heard, and how loud.
const VOICES: Dictionary[int, Array] = {
	1: [&"read", -13.0],
	2: [&"push", -10.0],
	4: [&"scan", -14.0],
	6: [&"alarm", -9.0],
	9: [&"tower_in", -20.0],
	10: [&"tower_out", -19.0],
	11: [&"load", -8.0],
	12: [&"mishap", -5.0],
	13: [&"lift", -15.0],
	14: [&"cart_go", -10.0],
	15: [&"cart_stop", -12.0],
}
const MOST_A_SECOND: float = 11.0
const FULL_BELTS: float = 70.0
## Bags in the whole airport at which the band plays with everybody.
const FULL_AIRPORT: float = 260.0

var _view: AirportView
var _rollers: AudioStreamPlayer
var _hall: AudioStreamPlayer
var _night: AudioStreamPlayer
var _budget: float = 0.0


func set_up(view: AirportView) -> void:
	_view = view
	_rollers = _loop(&"rollers")
	_hall = _loop(&"hall")
	_night = _loop(&"night")
	view.stepped.connect(_on_stepped)
	view.airport.happened.connect(_on_event)


func _process(delta: float) -> void:
	_budget = minf(_budget + delta * MOST_A_SECOND, 4.0)
	var is_running: bool = _view.airport.is_day() and not _view.pace.paused
	var closeness: float = _closeness()
	var bags: float = clampf(_view.shown_bags() / FULL_BELTS, 0.0, 1.0)
	var wheels: float = linear_to_db(0.12 + 0.75 * sqrt(bags)) - 11.0 - 9.0 * (1.0 - closeness)
	_lead(_rollers, wheels if is_running else SILENT, delta)
	_lead(_hall, -17.0 - 6.0 * closeness if is_running else SILENT, delta)
	_lead(_night, SILENT if _view.airport.is_day() else -19.0, delta)
	Audio.music.play(MusicBox.Mood.DAY if _view.airport.is_day() else MusicBox.Mood.BUILD)
	Audio.music.set_drive(_view.airport.sim.bag_count() / FULL_AIRPORT if is_running else 0.0)
	_rollers.pitch_scale = 1.0 + 0.05 * _view.pace.level


## 1 right above the belts, 0 high over the airport.
func _closeness() -> float:
	return 1.0 - clampf(inverse_lerp(NEAR, FAR, _view.rig.current_distance()), 0.0, 1.0)


func _on_stepped(motions: PackedInt32Array) -> void:
	var window: Rect2 = _view.rig.window()
	for index: int in range(0, motions.size(), 3):
		if _budget < 1.0:
			return
		var what: int = motions[index + 2]
		var at: Vector2i = Floors.flat(Vector2i(motions[index], motions[index + 1]))
		if not VOICES.has(what) or not window.has_point(Vector2(at)):
			continue
		_budget -= 1.0
		var sound: StringName = VOICES[what][0]
		var loudness: float = VOICES[what][1]
		Audio.play_sfx(sound, 0.06, loudness - 8.0 * (1.0 - _closeness()))


func _on_event(event: Dictionary) -> void:
	match str(event["type"]):
		"plane_arrived", "plane_left":
			Audio.play_sfx(&"jet", 0.08, -13.0)
		"gate_called":
			Audio.play_sfx(&"gate_called", 0.0, -9.0)
		"chute_opened":
			Audio.play_sfx(&"gate_open", 0.0, -9.0)
		"chute_closed":
			Audio.play_sfx(&"gate_close", 0.0, -10.0)
		"lost":
			Audio.play_sfx(&"lost", 0.05, -12.0)
		"fuse_blown":
			Audio.play_sfx(&"spark", 0.0, -5.0)
			Audio.play_sfx(&"day_end", 0.0, -12.0)
		"power_back":
			Audio.play_sfx(&"gate_open", 0.0, -5.0)
		"trouble":
			if event["stage"] == "begins":
				Audio.play_sfx(&"announce", 0.0, -7.0)
		"day_started":
			Audio.play_sfx(&"day_start", 0.0, -7.0)
		"day_ended":
			Audio.play_sfx(&"day_end", 0.0, -7.0)


func _loop(sound: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = Audio.stream(sound)
	stream.loop = true
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = SILENT
	add_child(player)
	player.play()
	return player


static func _lead(player: AudioStreamPlayer, goal: float, delta: float) -> void:
	player.volume_db = lerpf(player.volume_db, goal, 1.0 - exp(-4.0 * delta))
