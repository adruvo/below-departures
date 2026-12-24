extends GdUnitTestSuite
## The band: charts, clock, rounds and layers.

const COSTA: Array[StringName] = [&"second_suitcase", &"terrace_at_six"]


func test_every_layer_is_as_long_as_the_chart() -> void:
	for piece: StringName in _all_pieces():
		var chart: MusicChart = MusicChart.read(piece)
		assert_int(chart.gong.size()).is_equal(4)
		assert_int(chart.gong_steps()).is_between(1, 3)
		for layer: String in chart.layers:
			var stream: AudioStream = load("%s/%s_%s.ogg" % [MusicBox.FOLDER, piece, layer])
			assert_float(stream.get_length()).is_equal_approx(chart.seconds(), 0.001)


func test_every_airport_has_music_of_its_own() -> void:
	var book: SoundBook = SoundBook.new()
	var used: Array[StringName] = []
	for id: String in Catalog.airports():
		var stage: SoundStage = book.stage(id)
		assert_int(stage.day.size()).is_equal(2)
		for piece: StringName in stage.day + stage.night + ([stage.goal] as Array[StringName]):
			assert_bool(used.has(piece)).is_false()
			used.append(piece)
	assert_int(used.size()).is_equal(8 * 4)


func test_seven_eighths_are_tapped_in_quarters() -> void:
	var chart: MusicChart = MusicChart.read(&"shade_at_noon")
	assert_int(chart.bar_steps).is_equal(14)
	assert_float(chart.pulse_seconds()).is_equal_approx(120.0 / 236.0, 0.0001)
	assert_int(chart.gong_steps()).is_equal(3)
	chart = MusicChart.read(&"second_suitcase")
	assert_float(chart.pulse_seconds()).is_equal_approx(60.0 / 126.0, 0.0001)


func test_the_chart_knows_bars_steps_and_masks() -> void:
	var chart: MusicChart = MusicChart.read(&"second_suitcase")
	assert_int(chart.bar_steps).is_equal(16)
	assert_int(chart.step_after(chart.step_seconds * 3.5)).is_equal(4)
	assert_bool(chart.is_first_of_bar(32)).is_true()
	assert_bool(chart.is_open(6, 0.0)).is_true()
	assert_bool(chart.is_open(3, 0.0)).is_false()
	assert_bool(chart.is_open(3, 0.5)).is_true()
	assert_bool(chart.is_open(10, 0.9)).is_true()
	assert_object(chart.bar_at(64 * 16)).is_same(chart.bar_at(0))


func test_the_nearest_tone_of_a_name() -> void:
	assert_int(MusicChart.near(0, 72)).is_equal(72)
	assert_int(MusicChart.near(11, 72)).is_equal(71)
	assert_int(MusicChart.near(5, 57)).is_equal(53)
	assert_int(MusicChart.near(2, 57)).is_equal(62)


func test_the_clock_never_runs_backwards_and_counts_rounds() -> void:
	var clock: MusicClock = MusicClock.new()
	clock.start(10.0)
	var last: float = 0.0
	# A mixer that shows its place in blocks, and a wall clock that is read too late now and then,
	# once by a whole block.
	for frame: int in 3000:
		var now: float = frame / 60.0
		var block: float = floorf(now / 0.0116) * 0.0116
		var late: float = 0.004 if frame % 7 == 0 else 0.0
		var wrong: float = 0.09 if frame % 501 == 500 else 0.0
		if frame % 3 == 0:
			clock.follow(fposmod(block, 10.0), now - block + late + wrong, 1.0 / 60.0)
		else:
			clock.run(1.0 / 60.0)
		assert_float(clock.seconds).is_greater_equal(last)
		assert_float(absf(clock.seconds - now)).is_less(0.015)
		last = clock.seconds
	assert_int(clock.rounds()).is_equal(4)
	assert_float(clock.left()).is_between(0.0, 0.1)


func test_the_clock_believes_a_leap_when_it_comes_twice() -> void:
	var clock: MusicClock = MusicClock.new()
	clock.start(10.0)
	clock.follow(1.0, 0.0, 1.0)
	clock.follow(1.2, 0.0, 0.016)
	assert_float(clock.seconds).is_equal_approx(1.016, 0.0001)
	assert_bool(clock.is_off).is_true()
	clock.follow(1.2, 0.016, 0.016)
	assert_float(clock.seconds).is_equal_approx(1.216, 0.0001)
	clock.follow(1.2, 0.032, 0.016)
	assert_bool(clock.is_off).is_false()


func test_a_reading_of_an_old_piece_of_sound_does_not_cost_the_clock_a_long_frame() -> void:
	var clock: MusicClock = MusicClock.new()
	clock.start(10.0)
	clock.follow(1.0, 0.0, 1.0)
	# The engine mixed between the two questions: the old position with the new time.
	clock.follow(1.0, 0.0, 0.08)
	assert_float(clock.seconds).is_equal_approx(1.08, 0.0001)
	assert_bool(clock.is_off).is_true()
	clock.follow(1.09, 0.0, 0.01)
	assert_float(clock.seconds).is_equal_approx(1.09, 0.0001)
	assert_bool(clock.is_off).is_false()


func test_the_clock_waits_for_sound_that_has_fallen_behind() -> void:
	var clock: MusicClock = MusicClock.new()
	clock.start(10.0)
	clock.follow(1.0, 0.0, 1.0)
	clock.follow(1.0, 0.0, 0.1)
	for frame: int in 5:
		clock.follow(1.0, 0.0, 0.03)
		assert_float(clock.seconds).is_equal_approx(1.1, 0.0001)
	clock.follow(1.12, 0.0, 0.01)
	assert_float(clock.seconds).is_equal_approx(1.12, 0.0001)


func test_a_third_of_the_day_and_more_than_half_of_the_night_are_silent() -> void:
	var pieces: Array[StringName] = [&"one", &"two"]
	for mood: MusicPlan.Mood in [MusicPlan.Mood.DAY, MusicPlan.Mood.BUILD]:
		var plan: MusicPlan = MusicPlan.new(mood, pieces)
		var rests: int = 0
		var tunes: int = 0
		var index: int = 0
		while not plan.is_over(index):
			rests += int(plan.is_resting(index))
			tunes += int(plan.round_at(index) == MusicPlan.Round.TUNE)
			index += 1
		assert_int(tunes).is_equal(1 if mood == MusicPlan.Mood.DAY else 2)
		assert_float(float(rests) / index).is_between(0.3, 0.6)
		assert_bool(plan.is_resting(index)).is_true()
		assert_str(plan.piece()).is_equal("one")
		plan.go_on()
		assert_str(plan.piece()).is_equal("two")


func test_a_rush_gives_up_every_second_rest() -> void:
	var plan: MusicPlan = MusicPlan.new(MusicPlan.Mood.DAY, [&"one", &"two"])
	assert_bool(plan.is_resting(2)).is_true()
	for piece: String in ["one", "two", "one", "two"]:
		assert_str(plan.piece()).is_equal(piece)
		assert_bool(plan.rests_after(1, true)).is_equal(piece == "one")
		assert_bool(plan.rests_after(1, false)).is_true()
		plan.skip_rest(2)
		assert_bool(plan.is_over(2)).is_equal(piece == "two")
		assert_bool(plan.is_resting(2)).is_true()
		plan.go_on()


func test_layers_open_with_the_load_and_a_jam_takes_the_drums_away() -> void:
	var layers: MusicLayers = MusicLayers.new()
	layers.has_tune = true
	_wait(layers, 30.0)
	assert_float(layers.level(MusicLayers.CALM)).is_equal(1.0)
	assert_float(layers.level(MusicLayers.RUN)).is_less(0.01)
	assert_float(layers.level(MusicLayers.TUNE)).is_equal_approx(0.9, 0.01)
	layers.share = 0.3
	layers.advance(0.1)
	assert_float(layers.level(MusicLayers.RUN)).is_less(0.1)
	_wait(layers, 30.0)
	assert_float(layers.level(MusicLayers.RUN)).is_greater(0.98)
	assert_float(layers.level(MusicLayers.BUSY)).is_less(0.01)
	layers.share = 1.0
	_wait(layers, 30.0)
	assert_float(layers.level(MusicLayers.BUSY)).is_greater(0.98)
	layers.is_jammed = true
	_wait(layers, 10.0)
	assert_float(layers.level(MusicLayers.RUN)).is_less(0.35)
	assert_float(layers.level(MusicLayers.BUSY)).is_less(0.1)
	layers.is_calm = true
	_wait(layers, 30.0)
	assert_float(layers.level(MusicLayers.RUN) + layers.level(MusicLayers.TUNE)).is_less(0.01)


func test_the_band_plays_the_pieces_of_the_airport() -> void:
	var box: MusicBox = auto_free(MusicBox.new())
	var book: SoundBook = SoundBook.new()
	add_child(box)
	box.set_up(book.menu)
	box.enter(book.stage("costa_mirage"))
	box.play(MusicPlan.Mood.DAY)
	assert_array(COSTA).contains([box.piece()])
	assert_bool(await _until_playing(box, box.piece())).is_true()
	assert_bool(box.is_sounding()).is_true()
	box.play(MusicPlan.Mood.BUILD)
	assert_bool(await _until_playing(box, box.piece())).is_true()
	box.hold(5.0)
	await get_tree().create_timer(0.1).timeout
	assert_float(box.clock.seconds).is_greater(0.0)
	box.stop()
	assert_str(box.piece()).is_equal("")
	assert_bool(box.is_sounding()).is_false()


func _all_pieces() -> Array[StringName]:
	var book: SoundBook = SoundBook.new()
	var pieces: Array[StringName] = book.menu.duplicate()
	for id: String in Catalog.airports():
		pieces.append_array(book.stage(id).day + book.stage(id).night)
	return pieces


func _until_playing(box: MusicBox, piece: StringName) -> bool:
	for frame: int in 300:
		await get_tree().process_frame
		if box.chart != null and box.chart.piece == piece and box.is_sounding():
			return true
	return false


func _wait(layers: MusicLayers, seconds: float) -> void:
	for step: int in roundi(seconds / 0.1):
		layers.advance(0.1)
