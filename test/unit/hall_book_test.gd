extends GdUnitTestSuite

## What stands upstairs in front of the desks: put up and away on the page of a hall, and seen in
## its wave.

const HALL: int = 0

var _airport: Airport
var _port: Port


func before_test() -> void:
	_airport = Airport.open("fogmoor", 3)
	_port = Port.new(_airport)


func after_test() -> void:
	Settings.set_language("en")


func _to_evening(evening: int) -> void:
	while Fields.whole(_airport.sim.books(), "day") < evening:
		BotPlayer.prepare(_airport)
		assert_str(_airport.order({"do": "open_day"})).is_empty()
		while _airport.is_day():
			_airport.run(400)
	_port = Port.new(_airport)


func _page() -> HallPage:
	var page: HallPage = auto_free(HallPage.create(_port, HALL))
	add_child(page)
	while not page.is_shown:
		await get_tree().process_frame
	return page


func test_nothing_stands_there_before_its_evening() -> void:
	assert_bool(_port.read.halls.is_open(HALL)).is_false()
	assert_str(_port.read.halls.words(HALL)).is_empty()
	_to_evening(2)
	assert_bool(_port.read.halls.is_open(HALL)).is_true()


func test_every_piece_has_words() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for id: String in Fields.group(_airport.map, "upstairs"):
			var key: String = "PIECE_" + id.to_upper()
			for ending: String in ["", "_JOB"]:
				assert_str(tr(key + ending)).is_not_equal(key + ending)


func test_a_tea_stall_is_put_up_and_away() -> void:
	_to_evening(2)
	var halls: HallBook = _port.read.halls
	var before: PackedInt32Array = halls.wave(HALL)
	var money: int = Fields.whole(_airport.sim.books(), "money")
	var page: HallPage = await _page()
	var tea: PieceCard = page.card_of(&"tea_stall")
	tea.buttons[0].pressed.emit()
	assert_int(halls.free_plots(HALL)).is_equal(HallBook.PLOTS - 1)
	assert_array(halls.wave(HALL)).is_not_equal(before)
	assert_int(Fields.whole(_airport.sim.books(), "money")).is_equal(money - tea.piece.cost)
	assert_str(halls.words(HALL)).is_equal(tr("PIECE_TEA_STALL"))
	page.card_of(&"tea_stall").buttons[0].pressed.emit()
	assert_array(halls.wave(HALL)).is_equal(before)
	assert_int(Fields.whole(_airport.sim.books(), "money")).is_equal(money)


func test_a_signpost_asks_for_a_flight() -> void:
	var sign: PieceNow = PieceNow.new()
	sign.id = PieceNow.SIGNPOST
	var stalls: Array = _port.read.halls.with(HALL, sign, true, "MO")
	assert_array(stalls).contains_exactly([{"hall": HALL, "piece": "signpost", "flight": "MO"}])
	assert_bool(sign.asks_for_flight()).is_true()


func test_an_opening_in_the_wall_means_its_hall() -> void:
	for hall: int in _airport.source_count():
		assert_int(_port.read.halls.at(_airport.source_cell(hall))).is_equal(hall)
	assert_int(_port.read.halls.at(Vector2i(30, 5))).is_equal(-1)
