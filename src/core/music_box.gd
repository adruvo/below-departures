class_name MusicBox
extends Node
## The band of the airport. Every piece has two layers that play together, see art/audio/music.py:
## one is always there, the other comes in when the belts are full.

enum Mood { MENU, BUILD, DAY }

const PIECES: Dictionary[Mood, Array] = {
	Mood.MENU: [&"lounge"],
	Mood.BUILD: [&"night_mail", &"lounge"],
	Mood.DAY: [&"first_shift", &"rush_hour"],
}
const SILENT: float = -50.0
const FADE_SECONDS: float = 2.5
## Rounds of a piece before the next one, and the quiet between two.
const ROUNDS: int = 2
const REST_SECONDS: float = 14.0
## The second layer never jumps in: this much of its way a second.
const DRIVE_SPEED: float = 0.12
const CALM_LAYER: int = 0
const DRIVE_LAYER: int = 1

var _players: Array[AudioStreamPlayer] = []
var _current: int = 0
var _mood: int = -1
var _next_piece: int = 0
var _drive: float = 0.0
var _wanted_drive: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	for index: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = SILENT
		add_child(player)
		_players.append(player)
	# Read while nobody waits: the band changes in the very frame in which a day begins or ends.
	for titles: Array in PIECES.values():
		for title: StringName in titles:
			for layer: String in ["calm", "drive"]:
				ResourceLoader.load_threaded_request(Audio.path_of("%s_%s" % [title, layer]))


func _process(delta: float) -> void:
	if _mood < 0:
		return
	_drive = move_toward(_drive, _wanted_drive, DRIVE_SPEED * delta)
	_mix()
	_left -= delta
	if _left <= 0.0:
		_play_next()


## Other music, unless this kind plays already.
func play(mood: Mood) -> void:
	if _mood == mood:
		return
	_mood = mood
	_next_piece = randi() % PIECES[mood].size()
	_play_next()


## Until the next `play`.
func stop() -> void:
	_mood = -1
	for player: AudioStreamPlayer in _players:
		player.stop()


## `share` of the second layer, 0 to 1.
func set_drive(share: float) -> void:
	_wanted_drive = clampf(share, 0.0, 1.0)


func piece() -> StringName:
	return PIECES[_mood][posmod(_next_piece - 1, PIECES[_mood].size())] if _mood >= 0 else &""


func drive() -> float:
	return _drive


func _play_next() -> void:
	var pieces: Array = PIECES[_mood]
	var title: StringName = pieces[_next_piece % pieces.size()]
	_next_piece = (_next_piece + 1) % pieces.size()
	var layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
	layers.stream_count = 2
	layers.set_sync_stream(CALM_LAYER, _layer(title, "calm"))
	layers.set_sync_stream(DRIVE_LAYER, _layer(title, "drive"))
	_left = layers.get_sync_stream(CALM_LAYER).get_length() * ROUNDS + REST_SECONDS
	_fade(_players[_current], SILENT)
	_current = 1 - _current
	var player: AudioStreamPlayer = _players[_current]
	player.stream = layers
	player.volume_db = SILENT
	_mix()
	player.play()
	_fade(player, 0.0)


## Plays its rounds and ends by itself.
func _layer(title: StringName, layer: String) -> AudioStream:
	var once: AudioStream = Audio.stream("%s_%s" % [title, layer])
	var list: AudioStreamPlaylist = AudioStreamPlaylist.new()
	list.loop = false
	list.stream_count = ROUNDS
	for index: int in ROUNDS:
		list.set_list_stream(index, once)
	return list


func _mix() -> void:
	var layers: AudioStreamSynchronized = _players[_current].stream
	if layers != null:
		layers.set_sync_stream_volume(DRIVE_LAYER, linear_to_db(maxf(_drive, 0.003)))


func _fade(player: AudioStreamPlayer, goal: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", goal, FADE_SECONDS)
	if goal <= SILENT:
		tween.tween_callback(player.stop)
