extends GdUnitTestSuite

## What a hold bar waits for: the five choices as a panel gets them and as the rules take them.

const BAR: Vector2i = Vector2i(6, 5)

var _airport: Airport


func before_test() -> void:
	TranslationServer.set_locale("en")
	_airport = Airport.open("puddleton", 5)


func after() -> void:
	TranslationServer.set_locale("en")


func test_every_choice_goes_to_the_simulation_and_back() -> void:
	var choices: Array[HoldNow] = [
		HoldNow.of(HoldNow.BAGS, 20),
		HoldNow.of(HoldNow.HOUR, 60),
		HoldNow.of(HoldNow.GATE, 1),
		HoldNow.tied_to(Vector2i(8, 2)),
		HoldNow.of(HoldNow.FUSE, 80),
	]
	(
		assert_array(choices.map(func(hold: HoldNow) -> StringName: return hold.by))
		. is_equal(HoldNow.TITLES.keys())
	)
	for hold: HoldNow in choices:
		var again: HoldNow = HoldNow.read({"config": {"hold": hold.to_fields()}})
		assert_dict(again.to_fields()).is_equal(hold.to_fields())
	assert_object(HoldNow.read({"config": "none"})).is_null()


func test_every_choice_has_words_in_both_languages() -> void:
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for by: StringName in HoldNow.TITLES:
			var hold: HoldNow = HoldNow.of(by, 4)
			for text: String in [hold.short(_airport), hold.sentence(_airport)]:
				assert_str(text).is_not_empty().not_contains("{").not_contains("HOLD_")


func test_a_tie_is_drawn_from_the_bar_to_a_frame_around_its_field() -> void:
	var strokes: Array[Transform3D] = TieView.strokes(BAR, BAR + Vector2i(4, 3))
	assert_int(strokes.size()).is_greater(10)
	var frame: Array[Transform3D] = strokes.slice(-4)
	for side: Transform3D in frame:
		var away: Vector3 = side.origin - Floors.spot(BAR + Vector2i(4, 3), side.origin.y)
		assert_float(away.length()).is_equal_approx(TieView.FRAME * 0.5, 0.001)
