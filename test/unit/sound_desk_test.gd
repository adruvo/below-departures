extends GdUnitTestSuite
## The rules of docs/art-bible.md, "Audio direction", one by one.

const FRAME: float = 0.02

var _desk: SoundDesk


func before_test() -> void:
	_desk = SoundDesk.new(3)


func _wait(seconds: float) -> Array[SoundCue]:
	var cues: Array[SoundCue] = []
	for frame: int in roundi(seconds / FRAME):
		cues.append_array(_desk.advance(FRAME))
	return cues


func _names(cues: Array[SoundCue]) -> Array[StringName]:
	var names: Array[StringName] = []
	for cue: SoundCue in cues:
		names.append(cue.sound)
	return names


func _report(sound: StringName, count: int = 1, side: float = 0.0) -> void:
	_desk.report(_desk.book.rules[sound], count, side)


func test_two_bodies_at_a_time_and_the_heavy_ones_first() -> void:
	for sound: StringName in [&"read", &"push", &"cart_go", &"store", &"lift"]:
		_report(sound)
	assert_array(_names(_wait(0.08))).contains_exactly_in_any_order([&"cart_go", &"lift"])


func test_what_waits_too_long_is_gone() -> void:
	for sound: StringName in [&"read", &"push", &"cart_go", &"store", &"lift"]:
		_report(sound)
	assert_int(_wait(1.0).size()).is_less_equal(4)


func test_one_kind_pauses_and_longer_in_a_full_hall() -> void:
	for share: float in [0.0, 1.0]:
		_desk = SoundDesk.new(3)
		_desk.share = share
		var heard: int = 0
		for turn: int in 100:
			_report(&"push")
			heard += _wait(0.1).size()
		assert_int(heard).is_between(13, 17 if share > 0.0 else 50)


func test_what_comes_all_the_time_gets_softer() -> void:
	assert_float(MachineBodies.tiredness(0)).is_equal(0.0)
	assert_float(MachineBodies.tiredness(12)).is_equal_approx(1.5, 0.001)
	assert_float(MachineBodies.tiredness(100000)).is_equal(MachineBodies.TIRED.y)


func test_many_at_once_are_louder_but_not_without_end() -> void:
	var levels: PackedFloat32Array = PackedFloat32Array()
	for count: int in [1, 4, 500]:
		_desk = SoundDesk.new(3)
		_report(&"load", count)
		levels.append(_wait(0.1)[0].volume)
	assert_float(levels[1] - levels[0]).is_equal_approx(6.0, 0.01)
	assert_float(levels[2] - levels[0]).is_equal_approx(6.0, 0.01)


func test_far_away_is_softer() -> void:
	_report(&"load")
	var close: float = _wait(0.1)[0].volume
	_desk = SoundDesk.new(3)
	_desk.closeness = 0.0
	_report(&"load")
	assert_float(_wait(0.1)[0].volume).is_equal_approx(close + MachineBodies.FAR_AWAY, 0.01)


func test_trouble_keeps_its_distance() -> void:
	assert_bool(_desk.say(&"alarm")).is_true()
	_wait(1.0)
	assert_bool(_desk.say(&"alarm")).is_false()
	_wait(1.5)
	assert_bool(_desk.say(&"alarm")).is_true()


func test_one_gong_rings_at_a_time_and_the_last_in_line_falls_silent() -> void:
	for gong: int in 6:
		_desk.say(&"gate_opens")
	var cues: Array[SoundCue] = _wait(8.0)
	assert_int(cues.size() % 3).is_equal(0)
	assert_int(cues.size()).is_between(6, 12)
	for index: int in range(1, cues.size()):
		assert_float(cues[index].at).is_greater(cues[index - 1].at)


func test_a_gong_rings_in_the_key_and_on_the_step_of_the_piece() -> void:
	var chart: MusicChart = MusicChart.read(&"lights_under_the_ice")
	_desk.stage = _desk.book.stage("aurora_north")
	_desk.keep_time(chart, 10.0)
	_desk.say(&"all_aboard")
	var cues: Array[SoundCue] = []
	for frame: int in 200:
		_desk.keep_time(chart, 10.0 + frame * FRAME)
		cues.append_array(_desk.advance(FRAME))
	assert_int(cues.size()).is_equal(3)
	assert_str(cues[0].sound).is_equal("chimes_gong")
	assert_int(cues[0].note).is_equal(chart.gong[2])
	assert_int(cues[1].note).is_equal(chart.gong[3])
	assert_int(cues[2].note).is_equal(chart.gong[3] - 12)
	var steps: float = cues[0].at / chart.step_seconds + 10.0 / chart.step_seconds
	assert_float(absf(steps - roundf(steps))).is_less(0.01)


func test_every_voice_is_a_tone_of_the_chord_on_an_open_step() -> void:
	for piece: String in [
		"second_suitcase", "shade_at_noon", "under_the_crane", "lamps_on_the_quay"
	]:
		_desk = SoundDesk.new(3)
		_desk.stage = _desk.book.stage("costa_mirage")
		_desk.share = 0.5
		var chart: MusicChart = MusicChart.read(StringName(piece))
		var on_step: Dictionary[int, int] = {}
		var moment: float = 0.0
		while moment < 40.0:
			moment += FRAME
			_desk.keep_time(chart, moment)
			_report(&"read")
			_report(&"clear")
			_report(&"load")
			for cue: SoundCue in _desk.advance(FRAME):
				if not cue.is_tone():
					continue
				var step: int = roundi((moment - FRAME * 0.5) / chart.step_seconds)
				var bar: MusicChart.Bar = chart.bar_at(step)
				var before: MusicChart.Bar = chart.bar_at(step - 1)
				var tones: Array = Array(bar.tones) + Array(before.tones)
				tones.append(bar.bass)
				tones.append(before.bass)
				assert_array(tones).contains([cue.note % 12])
				on_step[step] = on_step.get(step, 0) + 1
		assert_int(on_step.size()).is_greater(30)


func test_the_workshop_has_no_tones_but_for_read_and_cleared() -> void:
	_desk.has_tones = false
	_desk.keep_time(MusicChart.read(&"second_suitcase"), 3.0)
	for sound: StringName in [&"load", &"store", &"release"]:
		_report(sound)
	for cue: SoundCue in _wait(1.0):
		assert_bool(cue.is_tone()).is_false()
	_report(&"clear")
	var cleared: Array[SoundCue] = _wait(1.0)
	assert_int(cleared.size()).is_equal(2)
	assert_int(cleared[1].note).is_greater(cleared[0].note)


func test_a_row_of_belts_climbs() -> void:
	_desk.lay(25)
	var last: int = 0
	var laid: int = 0
	for cue: SoundCue in _wait(2.0):
		if cue.is_tone():
			assert_int(cue.note).is_greater(last)
			last = cue.note
		else:
			laid += 1
	assert_int(laid).is_equal(SoundDesk.LAID_STEPS.size())


func test_a_jam_knocks_after_a_while_softer_each_time_and_ends_with_a_run() -> void:
	var jam: JamWatch = JamWatch.new()
	var levels: PackedFloat32Array = PackedFloat32Array()
	for step: int in 14:
		assert_bool(jam.advance(0.1, 2, 0.5)).is_false()
	for step: int in 600:
		if jam.advance(0.1, 2, 0.5):
			levels.append(jam.level())
	assert_int(levels.size()).is_equal(JamWatch.MOST_KNOCKS)
	assert_float(levels[0]).is_equal(0.0)
	assert_float(levels[-1]).is_equal(-JamWatch.FAINTEST)
	assert_bool(jam.is_jammed()).is_true()
	jam.advance(0.1, 0, 0.5)
	assert_bool(jam.is_over()).is_true()
	jam.advance(0.1, 0, 0.5)
	assert_bool(jam.is_over()).is_false()
	jam.advance(1.0, 1, 0.5)
	jam.advance(0.1, 0, 0.5)
	assert_bool(jam.is_over()).is_false()


func test_forgetting_leaves_nothing_waiting() -> void:
	_desk.say(&"gate_opens")
	_desk.say(&"gate_opens")
	_report(&"load")
	_desk.forget()
	assert_array(_wait(4.0)).is_empty()


func test_a_role_takes_a_breath_and_two_tones_share_a_step_at_most() -> void:
	var voices: MachineVoices = MachineVoices.new(RandomNumberGenerator.new())
	var chart: MusicChart = MusicChart.read(&"second_suitcase")
	var stage: SoundStage = _desk.book.stage("costa_mirage")
	var last: Dictionary[float, int] = {}
	var bass: PackedFloat64Array = PackedFloat64Array()
	for frame: int in 1000:
		var now: float = frame * FRAME
		for role: String in stage.voices:
			voices.report(role, 0.0, chart, now, 1.0)
		for cue: SoundCue in voices.advance(now, chart, now, stage, 1.0):
			last[cue.at] = last.get(cue.at, 0) + 1
			if cue.sound == stage.voices[MachineVoices.BASS].instrument:
				bass.append(cue.at)
	assert_int(bass.size()).is_greater(10)
	for index: int in range(1, bass.size()):
		assert_float(bass[index] - bass[index - 1]).is_greater(MachineVoices.PAUSE)
	for count: int in last.values():
		# A cleared bag brings a second tone one step later.
		assert_int(count).is_less_equal(MachineVoices.MOST + 1)
