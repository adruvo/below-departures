extends GdUnitTestSuite
## The memory for tunes, the phrases of the night, and who plays alone.

const DAY_SECONDS: int = 400
const NIGHT_SECONDS: int = 480


func test_a_tune_is_forgotten_after_twenty_minutes() -> void:
	var heard: MusicLog = MusicLog.new()
	var tunes: Array[StringName] = [&"one", &"two", &"three"]
	assert_bool(heard.is_fresh(&"one")).is_true()
	heard.hear(&"one")
	heard.advance(60.0)
	heard.hear(&"two")
	assert_bool(heard.is_fresh(&"one")).is_false()
	assert_int(heard.longest_ago(tunes, 0.99)).is_equal(2)
	heard.hear(&"three")
	assert_int(heard.longest_ago(tunes, 0.0)).is_equal(0)
	heard.advance(MusicLog.MEMORY - 30.0)
	assert_float(heard.now()).is_equal_approx(MusicLog.MEMORY + 30.0, 0.001)
	assert_bool(heard.is_fresh(&"one")).is_true()
	assert_bool(heard.is_fresh(&"two")).is_false()


## Four days and nights at normal speed, second by second.
func test_no_tune_comes_twice_in_twenty_minutes_at_any_airport() -> void:
	var book: SoundBook = SoundBook.new()
	for id: String in Catalog.airports():
		var heard: MusicLog = MusicLog.new()
		var starts: Dictionary[StringName, float] = {}
		var tunes: int = 0
		for day: int in 4:
			tunes += _play_day(book.stage(id).day, heard, starts)
			heard.advance(NIGHT_SECONDS)
		assert_int(tunes).is_greater_equal(4)


func test_phrases_begin_on_their_bar_after_a_silence_and_do_not_come_again() -> void:
	var book: SoundBook = SoundBook.new()
	for id: String in Catalog.airports():
		var chart: MusicChart = MusicChart.read(book.stage(id).night[0])
		assert_int(chart.phrases.size()).is_equal(12)
		var heard: MusicLog = MusicLog.new()
		var phrases: NightPhrases = NightPhrases.new(7)
		var last_end: float = 0.0
		var said: Dictionary[int, bool] = {}
		for frame: int in int(chart.seconds() * 4.0 * 30.0):
			var moment: float = frame / 30.0
			heard.advance(1.0 / 30.0)
			var index: int = phrases.next(chart, moment, heard)
			if index == NightPhrases.NONE:
				continue
			assert_bool(said.has(index)).is_false()
			said[index] = true
			var bar: int = floori((moment + 0.001) / chart.bar_seconds())
			assert_int(bar % chart.phrase_bars).is_equal(chart.phrases[index].bar)
			var after: float = fposmod(moment + 0.001, chart.bar_seconds())
			assert_float(after).is_less(0.04)
			assert_float(moment - last_end).is_greater_equal(NightPhrases.SILENCE.x - 0.05)
			last_end = moment + chart.phrases[index].seconds
		assert_int(said.size()).is_between(4, 8)
		phrases.forget()


func test_every_phrase_is_a_file_as_long_as_the_chart_says() -> void:
	var book: SoundBook = SoundBook.new()
	for id: String in Catalog.airports():
		var chart: MusicChart = MusicChart.read(book.stage(id).night[0])
		for index: int in chart.phrases.size():
			var path: String = (
				"%s/%s.ogg" % [MusicBox.FOLDER, NightPhrases.phrase_name(chart, index)]
			)
			var stream: AudioStream = load(path)
			assert_float(stream.get_length()).is_equal_approx(chart.phrases[index].seconds, 0.02)


func test_a_solo_plays_once_and_leaves_when_other_music_is_wanted() -> void:
	var box: MusicBox = auto_free(MusicBox.new())
	var book: SoundBook = SoundBook.new()
	add_child(box)
	box.set_up(book.menu)
	box.enter(book.stage("meridian"))
	box.play(MusicPlan.Mood.BUILD)
	box.perform(&"everybody_home")
	var solo: SoloPlayer = box.find_children("*", "SoloPlayer", true, false)[0]
	for frame: int in 600:
		await get_tree().process_frame
		if solo.playing:
			break
	assert_bool(solo.playing).is_true()
	assert_float(solo.stream.get_length()).is_greater(150.0)
	# The same music that is asked for in every frame does not end it.
	box.play(MusicPlan.Mood.BUILD)
	await get_tree().process_frame
	assert_float(solo.volume_db).is_equal(0.0)
	box.play(MusicPlan.Mood.DAY)
	await get_tree().create_timer(SoloPlayer.LEAVE_SECONDS + 0.3).timeout
	assert_bool(solo.playing).is_false()
	box.stop()


func _play_day(
	pieces: Array[StringName], heard: MusicLog, starts: Dictionary[StringName, float]
) -> int:
	var plan: MusicPlan = MusicPlan.new(MusicPlan.Mood.DAY, pieces, heard.longest_ago(pieces, 0.5))
	var length: float = MusicChart.read(plan.piece()).seconds()
	var tunes: int = 0
	var begin: float = heard.now()
	var last: int = -1
	for second: int in DAY_SECONDS:
		heard.advance(1.0)
		var index: int = int((heard.now() - begin) / length)
		if plan.is_over(index):
			plan.go_on()
			begin = heard.now()
			length = MusicChart.read(plan.piece()).seconds()
			index = 0
			last = -1
		if plan.has_tune(index, heard) and index != last:
			last = index
			tunes += 1
			var piece: StringName = plan.piece()
			assert_float(heard.now() - starts.get(piece, -INF)).is_greater_equal(MusicLog.MEMORY)
			starts[piece] = heard.now()
	return tunes
