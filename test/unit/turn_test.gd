extends GdUnitTestSuite

## Views that look at the airport again and again must not all do so in the same frame.

const FRAME: float = 1.0 / 60.0


func test_twelve_views_are_spread_over_the_frames() -> void:
	var turns: Array[Turn] = []
	for index: int in 12:
		turns.append(Turn.take())
	for turn: Turn in turns:
		assert_bool(turn.is_due(FRAME)).is_true()
	var seen: int = 0
	for frame: int in 600:
		var due: int = 0
		for turn: Turn in turns:
			due += int(turn.is_due(FRAME))
		assert_int(due).is_less_equal(2)
		seen += due
	# Twice a second for ten seconds, a little less for the first wait.
	assert_int(seen).is_between(12 * 18, 12 * 20)
