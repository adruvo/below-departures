extends Node
## Proves the clock of the music against the mixer. A capture on the bus of the music counts the
## samples that were really mixed, which has nothing to do with the player the clock asks:
##   godot --headless --path . -- --sound-clock=600

## Emitted in `_process`: the signal of the tree comes before the music has moved its clock.
signal measured

const ALLOWED_MSEC: float = 15.0
const PIECE: String = "costa_mirage"

## Seconds to look on, from --sound-clock=600.
var argument: String = "600"

var _capture: AudioEffectCapture = AudioEffectCapture.new()
var _mixed: int = 0


func _ready() -> void:
	# After the music has moved its clock.
	process_priority = 10
	Audio.enter(PIECE)
	# Another piece would start the clock again.
	Audio.desk.stage.day.resize(1)
	Audio.music.play(MusicPlan.Mood.DAY)
	_capture.buffer_length = 2.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(SoundBuses.MUSIC), _capture)
	while Audio.music.chart == null or Audio.music.piece() != Audio.music.chart.piece:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	await _look_on(argument.to_float())


func _process(_delta: float) -> void:
	measured.emit()


func _look_on(seconds: float) -> void:
	var rate: float = AudioServer.get_mix_rate()
	var clock: MusicClock = Audio.music.clock
	var last: float = clock.seconds
	var backwards: int = 0
	var gaps: PackedFloat32Array = PackedFloat32Array()
	_count()
	_mixed = 0
	var begin: float = clock.seconds
	while clock.seconds - begin < seconds and Audio.music.chart != null:
		await measured
		backwards += int(clock.seconds < last)
		last = clock.seconds
		var before: float = AudioServer.get_time_since_last_mix()
		_count()
		var since: float = AudioServer.get_time_since_last_mix()
		if since < before:
			# The engine has mixed between the two questions, so they do not fit together.
			continue
		var heard: float = _mixed / rate + since
		gaps.append((clock.seconds - begin - heard) * 1000.0)
	var ordered: PackedFloat32Array = gaps.duplicate()
	ordered.sort()
	var middle: float = ordered[ordered.size() >> 1]
	var worst: float = maxf(ordered[-1] - middle, middle - ordered[0])
	var half: int = gaps.size() >> 1
	print(
		(
			"CLOCK %d frames, %.0f s, %d times backwards, worst %.1f ms, 99 of 100 within %.1f ms"
			% [gaps.size(), last - begin, backwards, worst, _within(ordered, middle, 0.99)]
		)
	)
	var late: int = 0
	for gap: float in gaps:
		late += int(absf(gap - middle) > ALLOWED_MSEC)
	print("CLOCK %d frames further away than %.0f ms" % [late, ALLOWED_MSEC])
	print("CLOCK drift %.2f ms" % (_mean(gaps.slice(half)) - _mean(gaps.slice(0, half))))
	await Audio.hush()
	var is_right: bool = backwards == 0 and _within(ordered, middle, 0.99) <= ALLOWED_MSEC
	get_tree().quit(0 if is_right else 1)


func _count() -> void:
	var frames: int = _capture.get_frames_available()
	_mixed += frames
	_capture.get_buffer(frames)


static func _within(ordered: PackedFloat32Array, middle: float, share: float) -> float:
	var ways: PackedFloat32Array = PackedFloat32Array()
	for gap: float in ordered:
		ways.append(absf(gap - middle))
	ways.sort()
	return ways[int((ways.size() - 1) * share)]


static func _mean(values: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for value: float in values:
		sum += value
	return sum / values.size()
