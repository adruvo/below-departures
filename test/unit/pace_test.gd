extends GdUnitTestSuite


func test_one_second_is_twenty_beats_at_every_speed() -> void:
	for level: int in Pace.SPEEDS.size():
		var pace: Pace = Pace.new()
		pace.level = level
		var steps: int = 0
		for frame: int in 60:
			steps += pace.advance(1.0 / 60.0)
		assert_int(steps).is_between(19 * pace.speed(), 21 * pace.speed())


func test_share_runs_from_one_beat_to_the_next() -> void:
	var pace: Pace = Pace.new()
	pace.advance(0.02)
	assert_float(pace.share).is_equal_approx(0.4, 0.001)
	pace.advance(0.035)
	assert_bool(pace.is_beat).is_true()
	assert_float(pace.share).is_equal_approx(0.1, 0.001)


func test_steps_are_due_half_a_beat_before_their_picture() -> void:
	var pace: Pace = Pace.new()
	assert_int(pace.advance(0.02)).is_equal(0)
	assert_int(pace.advance(0.01)).is_equal(1)
	assert_bool(pace.is_beat).is_false()
	assert_bool(pace.is_ahead).is_true()
	assert_int(pace.advance(0.01)).is_equal(0)
	assert_int(pace.advance(0.015)).is_equal(0)
	assert_bool(pace.is_beat).is_true()
	assert_bool(pace.is_ahead).is_false()


func test_slow_frames_run_and_show_in_one() -> void:
	var pace: Pace = Pace.new()
	for frame: int in 10:
		assert_int(pace.advance(0.05)).is_equal(1)
		assert_bool(pace.is_beat).is_true()


func test_the_end_of_the_day_leaves_nothing_waiting() -> void:
	var pace: Pace = Pace.new()
	pace.advance(0.03)
	pace.finish()
	assert_bool(pace.is_beat).is_true()
	assert_bool(pace.is_ahead).is_false()


func test_pause_stops_everything() -> void:
	var pace: Pace = Pace.new()
	pace.paused = true
	assert_int(pace.advance(1.0)).is_equal(0)
	assert_float(pace.airport_seconds(1.0)).is_equal(0.0)


func test_the_highest_speed_waits_while_bags_are_stuck() -> void:
	var pace: Pace = Pace.new()
	pace.level = Pace.SPEEDS.size() - 1
	assert_int(pace.speed()).is_equal(16)
	pace.is_stuck = true
	assert_int(pace.speed()).is_equal(Pace.MOST_WHEN_STUCK)
	pace.level = 0
	assert_int(pace.speed()).is_equal(1)


func test_a_long_hitch_is_skipped() -> void:
	assert_int(Pace.new().advance(3.0)).is_equal(Pace.MOST_BEATS)


func test_speed_stays_in_range() -> void:
	var pace: Pace = Pace.new()
	pace.change(-1)
	assert_int(pace.speed()).is_equal(1)
	pace.change(9)
	assert_int(pace.speed()).is_equal(16)
	assert_float(pace.airport_seconds(0.5)).is_equal(8.0)


func test_time_runs_ahead_until_another_speed_is_chosen() -> void:
	var pace: Pace = Pace.new()
	pace.is_running_ahead = true
	assert_int(pace.advance(1.0 / 60.0)).is_equal(Pace.AHEAD_STEPS)
	assert_bool(pace.is_beat).is_true()
	pace.choose(1)
	assert_bool(pace.is_running_ahead).is_false()
	assert_int(pace.speed()).is_equal(2)


func test_the_lookout_calls_once_for_the_same_thing() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	var lookout: Lookout = Lookout.over(airport)
	airport.order({"do": "open_day"})
	lookout.begin()
	assert_bool(lookout.is_needed()).is_false()
	var loss: Dictionary = {"type": "lost", "flight": 0, "reason": "late", "cell": [3, 0]}
	airport.happened.emit(loss)
	assert_bool(lookout.is_needed()).is_true()
	lookout.begin()
	airport.happened.emit(loss)
	assert_bool(lookout.is_needed()).is_false()
	airport.happened.emit({"type": "chute_opened", "flight": 0, "stand": 1})
	assert_bool(lookout.is_needed()).is_false()


func test_a_good_day_runs_at_the_highest_speed_most_of_the_time() -> void:
	for id: String in ["puddleton", "fogmoor", "aurora_north"]:
		var airport: Airport = Airport.open(id, 7)
		BotPlayer.prepare(airport)
		assert_str(airport.order({"do": "open_day"})).is_empty()
		var moments: int = 0
		var stuck: int = 0
		while airport.is_day():
			airport.run(Airport.TICKS_PER_SECOND)
			moments += 1
			stuck += 0 if airport.sim.jams().is_empty() else 1
		assert_int(stuck * 3).is_less(moments)
