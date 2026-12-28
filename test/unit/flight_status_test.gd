extends GdUnitTestSuite

## What the boards say about a flight from its check-in until it is gone, and in which colour.

var _airport: Airport


func before_test() -> void:
	_airport = Airport.open("puddleton", 3)


func _state(phase: String, close: float, checked_in: int = 0) -> Dictionary:
	return {
		"phase": phase,
		"stand": 0,
		"open": 600,
		"close": int(close * Airport.TICKS_PER_SECOND),
		"checked_in": checked_in,
	}


func test_at_night_a_flight_says_when_its_chute_opens() -> void:
	var text: String = FlightStatus.text(_airport, _state("expected", 90.0, 4))
	assert_str(text).contains(_airport.clock_text(600.0 / Airport.TICKS_PER_SECOND))


func test_check_in_is_only_told_by_day_and_with_a_bag() -> void:
	_airport.order({"do": "open_day"})
	assert_str(FlightStatus.text(_airport, _state("expected", 90.0, 4))).is_equal(
		tr("FLIGHT_CHECKIN")
	)
	assert_str(FlightStatus.text(_airport, _state("expected", 90.0))).is_not_equal(
		tr("FLIGHT_CHECKIN")
	)


func test_the_last_seconds_of_a_chute_are_counted_in_the_colour_of_alarm() -> void:
	var soon: Dictionary = _state("open", 14.0)
	var later: Dictionary = _state("open", 16.0)
	assert_str(FlightStatus.text(_airport, soon)).is_equal("%s 14" % tr("FLIGHT_CLOSING"))
	assert_that(FlightStatus.tone(_airport, soon)).is_equal(FlightStatus.Tone.HURRY)
	assert_str(FlightStatus.text(_airport, later)).is_equal(tr("FLIGHT_OPEN"))
	assert_that(FlightStatus.tone(_airport, later)).is_equal(FlightStatus.Tone.GOOD)


func test_a_flight_that_is_gone_steps_back() -> void:
	assert_that(FlightStatus.tone(_airport, _state("gone", 0.0))).is_equal(FlightStatus.Tone.QUIET)
	assert_that(FlightStatus.tone(_airport, _state("arrived", 90.0))).is_equal(
		FlightStatus.Tone.PLAIN
	)
