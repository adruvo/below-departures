extends GdUnitTestSuite
## Whole recorded days played to the sound desk: what a player must hear is there, and what comes
## by the hundred stays bearable.

## An alarm that is not heard must fall this close to one that is.
const NEAR_ALARM: float = 2.4
const SPEEDS: PackedInt32Array = [1, 4]


func test_every_alarm_of_a_day_is_heard() -> void:
	for speed: int in SPEEDS:
		var day: DayReplay = DayReplay.new("fogmoor_day", "fogmoor", speed)
		var rung: PackedFloat64Array = day.times_of(&"alarm")
		assert_int(day.alarms.size()).is_greater(5)
		var missed: int = 0
		for alarm: float in day.alarms:
			var is_told: bool = false
			for time: float in rung:
				is_told = is_told or absf(time - alarm) < NEAR_ALARM
			missed += int(not is_told)
		assert_int(missed).is_equal(0)


func test_the_airport_always_has_a_voice_left() -> void:
	var most: int = VoicePool.VOICES[SoundRule.Rank.AIRPORT]
	for speed: int in SPEEDS:
		var day: DayReplay = DayReplay.new("fogmoor_day", "fogmoor", speed)
		assert_int(day.most_at_once(SoundRule.Rank.AIRPORT)).is_between(3, most)
		var wave: DayReplay = DayReplay.new("costa_evening", "costa_mirage", speed)
		assert_int(wave.most_at_once(SoundRule.Rank.AIRPORT)).is_between(3, most)


func test_the_evening_wave_is_a_figure_and_no_rain() -> void:
	for speed: int in SPEEDS:
		var wave: DayReplay = DayReplay.new("costa_evening", "costa_mirage", speed)
		assert_int(wave.most_at_once()).is_between(4, 32)
		assert_int(wave.most_of_a_take()).is_between(4, 30)
