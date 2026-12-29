class_name MusicBox
extends Node
## The band of the airport. A piece is a handful of layers that play together from one stream, so
## they never drift; `layers` says how loud each one is. A piece never stops between its rounds, it
## only falls silent: its clock and its chords go on, and the machine plays along with them.

const FOLDER: String = "res://assets/audio/music"
const SILENT: float = -60.0
## One piece leaves while the next one comes.
const LEAVE_SECONDS: float = 2.5
const COME_SECONDS: float = 0.3
## Before a round in which nobody plays the band fades away.
const OUTRO_SECONDS: float = 3.5
## The clock looks at the player every so many frames. The answer can take milliseconds, because it
## waits until the engine has mixed.
const LOOK_EVERY: int = 8
## After a frame that took so long it looks at once.
const LONG_FRAME: float = 0.034
## A silence belongs to the quiet hours. From this load on the band plays, and below the second one
## it may rest again.
const RUSH: Vector2 = Vector2(0.6, 0.4)
## No phrase is set before the ground is there.
const GROUND_IS_THERE: float = 0.9

var layers: MusicLayers = MusicLayers.new()
var clock: MusicClock = MusicClock.new()
## The piece that plays, null before the first one is there.
var chart: MusicChart

## The clock of the airport stands: only the calm layer goes on.
var is_waiting: bool = false

var _stage: SoundStage
var _menu: Array[StringName] = []
var _mood: int = -1
var _plan: MusicPlan
## The round of the clock in which the plan began.
var _first_round: int = 0
## The round of the plan that plays.
var _round: int = 0
var _player: AudioStreamPlayer
var _stream: AudioStreamSynchronized
## The piece that is being read from the disk, null when there is none.
var _next: MusicChart
var _hold: float = 0.0
var _until_look: int = 0
var _is_rush: bool = false
var _loudness: float = 0.0
var _heard: MusicLog = MusicLog.new()
var _phrases: NightPhrases = NightPhrases.new()
var _phrase_streams: Array[AudioStreamOggVorbis] = []
var _solo: SoloPlayer = SoloPlayer.new()
## The files of a solo that are being read, none when there is none.
var _solo_paths: PackedStringArray = []
var _is_performing: bool = false
## The band waits for the end of the solo, whatever the hour.
var _is_lasting: bool = false
var _is_filmed: bool = not Engine.get_write_movie_path().is_empty()


func set_up(menu: Array[StringName]) -> void:
	_menu = menu
	add_child(_solo)


## Whose pieces are played from now on.
func enter(stage: SoundStage) -> void:
	_stage = stage
	_mood = -1


## Other music, unless this kind plays already.
func play(mood: MusicPlan.Mood) -> void:
	if _mood == mood or (_is_lasting and is_performing() and mood != MusicPlan.Mood.MENU):
		return
	_mood = mood
	_end_solo()
	var pieces: Array[StringName] = _menu
	if mood != MusicPlan.Mood.MENU:
		pieces = _stage.day if mood == MusicPlan.Mood.DAY else _stage.night
	_plan = MusicPlan.new(mood, pieces, _heard.longest_ago(pieces, randf()))
	_read_next()


## Whether a solo is heard or about to be.
func is_performing() -> bool:
	return _is_performing and (_solo.playing or not _solo_paths.is_empty())


## Plays a piece from its beginning to its end instead of the band, until other music is wanted, or,
## when it `lasts`, until it is over. `voices` are more files of it, which play along.
func perform(solo: StringName, lasts: bool = false, voices: Array[StringName] = []) -> void:
	_is_lasting = lasts
	_is_performing = true
	_solo_paths.clear()
	for voice: StringName in [solo] + voices:
		_solo_paths.append("%s/%s.ogg" % [FOLDER, voice])
		ResourceLoader.load_threaded_request(_solo_paths[-1])


## Until the next `play`.
func stop() -> void:
	_mood = -1
	_end_solo()
	_solo.stop()
	_plan = null
	_next = null
	chart = null
	if _player != null:
		_drop(_player)
		_player = null


## Nobody plays for so long: the hall is quiet after a day, and a won goal has its own music.
func hold(seconds: float) -> void:
	_hold = maxf(_hold, seconds)


func piece() -> StringName:
	return _plan.piece() if _plan != null else &""


## Whether the band is heard in this moment.
func is_sounding() -> bool:
	return _player != null and _loudness > 0.01


func _process(delta: float) -> void:
	_hold = maxf(_hold - delta, 0.0)
	_heard.advance(delta)
	if not _solo_paths.is_empty():
		_perform_when_read()
	if _next != null:
		_start_when_read()
	if _player == null:
		return
	_until_look -= 1
	if _until_look > 0 and delta < LONG_FRAME:
		clock.run(delta)
	else:
		_until_look = LOOK_EVERY
		clock.follow(_player.get_playback_position(), _since_mix(), delta)
		if clock.is_off:
			_until_look = 0
	var index: int = clock.rounds() - _first_round
	_is_rush = layers.share > (RUSH.y if _is_rush else RUSH.x)
	if _is_rush and index > _round and _plan.round_at(index) == MusicPlan.Round.REST:
		_plan.skip_rest(index)
	_round = index
	if _plan.is_over(index):
		_go_on(index)
		index = 0
		_round = 0
	_mix(index, delta)
	if not chart.phrases.is_empty():
		_set_phrase(index)


func _go_on(rounds_done: int) -> void:
	_plan.go_on()
	_first_round += rounds_done
	if _plan.piece() != chart.piece:
		_read_next()


## A piece is some megabytes: it is read beside the game, and the old one plays on until then.
func _read_next() -> void:
	_next = MusicChart.read(_plan.piece())
	for path: String in _files(_next) + _phrase_files(_next):
		ResourceLoader.load_threaded_request(path)


func _start_when_read() -> void:
	for path: String in _files(_next) + _phrase_files(_next):
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	if _player != null:
		_leave(_player)
	if not _is_performing:
		_solo.leave()
	chart = _next
	_next = null
	_phrases.forget()
	_phrase_streams.clear()
	for path: String in _phrase_files(chart):
		_phrase_streams.append(ResourceLoader.load_threaded_get(path))
	_stream = _stream_of(chart)
	_player = AudioStreamPlayer.new()
	_player.bus = SoundBuses.MUSIC
	_player.stream = _stream
	add_child(_player)
	clock.start(chart.seconds())
	_first_round = 0
	_round = 0
	_loudness = 0.0
	_mix(0, 0.0)
	_player.play()


func _mix(index: int, delta: float) -> void:
	layers.is_calm = is_waiting or get_tree().paused
	layers.has_tune = _plan.has_tune(index, _heard)
	layers.advance(delta)
	var goal: float = 1.0 if _is_heard(index) else 0.0
	var seconds: float = COME_SECONDS if goal > _loudness else OUTRO_SECONDS
	_loudness = move_toward(_loudness, goal, delta / seconds)
	_player.volume_db = linear_to_db(maxf(_loudness, 0.001))
	for layer: int in chart.layers.size():
		var level: float = maxf(layers.level(chart.layers[layer]), 0.001)
		_stream.set_sync_stream_volume(layer, linear_to_db(level))


func _set_phrase(index: int) -> void:
	if _is_performing or _loudness < GROUND_IS_THERE or not _is_heard(index):
		return
	var phrase: int = _phrases.next(chart, clock.seconds, _heard)
	if phrase != NightPhrases.NONE:
		_solo.perform(_phrase_streams[phrase])


func _perform_when_read() -> void:
	for path: String in _solo_paths:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	var together: AudioStreamSynchronized = AudioStreamSynchronized.new()
	together.stream_count = _solo_paths.size()
	var seconds: float = 0.0
	for index: int in _solo_paths.size():
		var voice: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(_solo_paths[index])
		voice.loop = false
		together.set_sync_stream(index, voice)
		seconds = maxf(seconds, voice.get_length())
	_solo_paths.clear()
	_solo.perform(together)
	hold(seconds)


func _end_solo() -> void:
	if _is_performing:
		_hold = 0.0
	_is_performing = false
	_solo_paths.clear()
	_solo.leave()


## Not in a round of rest, and not in the last bars before one.
func _is_heard(index: int) -> bool:
	if _hold > 0.0 or _plan.is_resting(index):
		return false
	return clock.left() > OUTRO_SECONDS or not _plan.rests_after(index, _is_rush)


func _leave(player: AudioStreamPlayer) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", SILENT, LEAVE_SECONDS)
	tween.tween_callback(_drop.bind(player))


## While a film is written the engine mixes frame by frame, and the clock on the wall says nothing.
func _since_mix() -> float:
	return 0.0 if _is_filmed else AudioServer.get_time_since_last_mix()


static func _drop(player: AudioStreamPlayer) -> void:
	player.stop()
	player.queue_free()


static func _stream_of(of: MusicChart) -> AudioStreamSynchronized:
	var paths: PackedStringArray = _files(of)
	var stream: AudioStreamSynchronized = AudioStreamSynchronized.new()
	stream.stream_count = paths.size()
	for index: int in paths.size():
		var layer: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(paths[index])
		layer.loop = true
		stream.set_sync_stream(index, layer)
	return stream


static func _files(of: MusicChart) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for layer: String in of.layers:
		paths.append("%s/%s_%s.ogg" % [FOLDER, of.piece, layer])
	return paths


static func _phrase_files(of: MusicChart) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for index: int in of.phrases.size():
		paths.append("%s/%s.ogg" % [FOLDER, NightPhrases.phrase_name(of, index)])
	return paths
