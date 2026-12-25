extends GdUnitTestSuite

## Letters on flaps: only what is new falls, soon it is still, and then it says what it should.

const LONGEST: float = Tokens.FLAP_STEPS * Tokens.FLAP_TIME + 12 * Tokens.FLAP_STAGGER


func before_test() -> void:
	Juice.reduced_motion = false


func after_test() -> void:
	Juice.reduced_motion = false


func _flaps(cells: int) -> FlapText:
	var flaps: FlapText = FlapText.create(cells, 40.0)
	add_child(flaps)
	auto_free(flaps)
	return flaps


func test_letters_fall_and_come_to_rest() -> void:
	var flaps: FlapText = _flaps(5)
	flaps.show_text("12:07")
	assert_bool(flaps.is_still()).is_false()
	flaps._process(LONGEST)
	assert_bool(flaps.is_still()).is_true()
	assert_str(_seen(flaps)).is_equal("12:07")
	assert_bool(flaps.is_processing()).is_false()


func test_only_new_letters_fall() -> void:
	var flaps: FlapText = _flaps(5)
	flaps.show_text("12:07")
	flaps._process(LONGEST)
	flaps.show_text("12:08")
	flaps._process(Tokens.FLAP_TIME * 0.5)
	assert_str(_seen(flaps).left(4)).is_equal("12:0")
	flaps._process(Tokens.FLAP_TIME)
	assert_str(_seen(flaps)).is_equal("12:08")


func test_a_clock_can_be_read_while_it_falls() -> void:
	var flaps: FlapText = _flaps(5)
	flaps.show_text("07:19")
	flaps._process(LONGEST)
	flaps.show_text("07:52")
	for step: int in 30:
		flaps._process(Tokens.FLAP_TIME * 0.5)
		assert_bool(_seen(flaps).replace(":", "").is_valid_int()).is_true()


func test_reduced_motion_shows_the_text_at_once() -> void:
	Juice.reduced_motion = true
	var flaps: FlapText = _flaps(4)
	flaps.show_text("Žiar")
	assert_bool(flaps.is_still()).is_true()
	assert_str(_seen(flaps)).is_equal("ŽIAR")


func test_numbers_keep_to_the_right() -> void:
	Juice.reduced_motion = true
	var flaps: FlapText = _flaps(4)
	flaps.is_right = true
	flaps.show_text("23")
	assert_str(_seen(flaps)).is_equal("  23")


func test_a_text_that_is_too_long_is_cut_at_the_last_cell() -> void:
	Juice.reduced_motion = true
	var flaps: FlapText = _flaps(3)
	flaps.show_text("BOARDING")
	assert_str(_seen(flaps)).is_equal("BOA")


func _seen(flaps: FlapText) -> String:
	var text: String = ""
	for index: int in flaps._cells:
		text += flaps._letter(index)
	return text


## Later digits of the old time beside earlier ones of the new are a time that never was.
func test_a_clock_never_shows_a_time_that_is_not() -> void:
	var flaps: FlapText = _flaps(5)
	flaps.is_clock = true
	var minute: int = 7 * 60 + 58
	for step: int in 200:
		minute += 1
		var now: String = "%02d:%02d" % [minute / 60, minute % 60]
		flaps.show_text(now)
		flaps._process(0.05)
		assert_str(_seen(flaps)).is_equal(now)
