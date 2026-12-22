extends GdUnitTestSuite


func test_one_second_is_twenty_beats_at_every_speed() -> void:
	for level: int in Pace.SPEEDS.size():
		var pace: Pace = Pace.new()
		pace.level = level
		var steps: int = 0
		for frame: int in 60:
			steps += pace.advance(1.0 / 60.0)
		assert_int(steps).is_between(19 * pace.speed(), 20 * pace.speed())


func test_share_runs_from_one_beat_to_the_next() -> void:
	var pace: Pace = Pace.new()
	assert_int(pace.advance(0.025)).is_equal(0)
	assert_float(pace.share).is_equal_approx(0.5, 0.001)
	assert_int(pace.advance(0.03)).is_equal(1)
	assert_float(pace.share).is_equal_approx(0.1, 0.001)


func test_pause_stops_everything() -> void:
	var pace: Pace = Pace.new()
	pace.paused = true
	assert_int(pace.advance(1.0)).is_equal(0)
	assert_float(pace.airport_seconds(1.0)).is_equal(0.0)


func test_a_long_hitch_is_skipped() -> void:
	assert_int(Pace.new().advance(3.0)).is_equal(Pace.MOST_BEATS)


func test_speed_stays_in_range() -> void:
	var pace: Pace = Pace.new()
	pace.change(-1)
	assert_int(pace.speed()).is_equal(1)
	pace.change(9)
	assert_int(pace.speed()).is_equal(8)
	assert_float(pace.airport_seconds(0.5)).is_equal(4.0)
