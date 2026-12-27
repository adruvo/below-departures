extends GdUnitTestSuite

## The people on shift: chosen at night, called once by day, sent to a place in the hall.

const PEOPLE: PackedStringArray = ["bo_larkin", "ines_vidal", "gustav_rehn", "harold", "mrs_pell"]

var _airport: Airport
var _port: Port


func before_test() -> void:
	_airport = Airport.open("costa_mirage", 3)
	_port = Port.new(_airport)


func after_test() -> void:
	Settings.set_language("en")


func _page() -> ShiftPage:
	var page: ShiftPage = auto_free(ShiftPage.create(_port))
	add_child(page)
	while not page.is_shown:
		await get_tree().process_frame
	return page


func _open_day() -> void:
	assert_str(String(_port.orders.open_day())).is_empty()
	_port.read.look_at_all()


func test_everybody_has_words_and_a_face() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for id: String in PEOPLE:
			var key: String = "PERSON_" + id.to_upper()
			for ending: String in ["", "_SAYS", "_JOB", "_POINT", "_DOES"]:
				assert_str(tr(key + ending)).is_not_equal(key + ending)
			assert_object(PeopleText.face(id)).is_not_null()


func test_two_of_them_are_chosen_at_night() -> void:
	var book: ShiftBook = _port.read.shift
	assert_bool(book.is_there()).is_true()
	assert_int(book.seats()).is_equal(2)
	var page: ShiftPage = await _page()
	assert_bool(page.card_of("gustav_rehn").who.is_on).is_true()
	assert_bool(page.card_of("ines_vidal").who.is_on).is_false()
	page.card_of("ines_vidal").button.pressed.emit()
	# Whoever was there first makes room.
	assert_bool(book.person("ines_vidal").is_on).is_true()
	assert_bool(book.person("gustav_rehn").is_on).is_false()
	assert_bool(book.person("bo_larkin").is_on).is_true()
	page.card_of("bo_larkin").button.pressed.emit()
	assert_bool(book.person("bo_larkin").is_on).is_false()


func test_somebody_is_called_once_a_day() -> void:
	_port.orders.choose_shift(["ines_vidal"])
	assert_int(_port.read.shift.waiting()).is_equal(0)
	_open_day()
	var book: ShiftBook = _port.read.shift
	assert_int(book.waiting()).is_equal(1)
	assert_int(book.people().size()).is_equal(1)
	var ines: ColleagueNow = book.people()[0]
	assert_bool(ines.is_waiting).is_true()
	var gate: Vector2i = Vector2i(-1, -1)
	for stand: int in _airport.stand_count():
		if not book.outlook("ines_vidal", _airport.chute_cell(stand)).is_empty():
			gate = _airport.chute_cell(stand)
	assert_that(gate).is_not_equal(Vector2i(-1, -1))
	var pointed: Dictionary = _airport.sim.pointed("ines_vidal", gate)
	assert_str(String(_port.orders.send("ines_vidal", pointed))).is_empty()
	assert_int(book.waiting()).is_equal(0)
	assert_bool(Incidents.is_person(_airport, "ines_vidal")).is_true()
	assert_bool(Incidents.was_asked_for(_airport, "ines_vidal")).is_true()
	assert_bool(Incidents.was_asked_for(_airport, "nobody")).is_false()
	assert_str(book.outlook("ines_vidal", gate)).is_empty()
	# What the player asked for is no trouble that is announced.
	assert_array(Array(Incidents.names(_airport))).not_contains(["ines_vidal"])


func test_the_page_calls_by_day() -> void:
	_open_day()
	var page: ShiftPage = await _page()
	var called: Array[String] = []
	page.called.connect(func(who: String) -> void: called.append(who))
	assert_object(page.first).is_same(page.card_of("gustav_rehn").button)
	(page.first as Button).pressed.emit()
	assert_array(called).is_equal(["gustav_rehn"])
