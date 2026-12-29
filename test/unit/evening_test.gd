extends GdUnitTestSuite

## Evenings by a calendar on the table of the player: the card, the letters with a wish and a face,
## two people for one slot, the count of the day and the verdict of the report.

const EVENINGS: int = 9

var _calendars: PackedStringArray = KeyFamilies.with_calendar()


func before_test() -> void:
	Settings.use_path(create_temp_dir("evening").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)


func after_test() -> void:
	Settings.set_language("en")


func after() -> void:
	Settings.set_reduced_motion(false)


## Plays both calendars with the bot, in both languages, and reads all there is to read.
func test_a_career_never_shows_a_key_instead_of_words() -> void:
	for place: int in _calendars.size():
		Settings.set_language("en" if place == 0 else "sk")
		var airport: Airport = Airport.open(_calendars[place], 4)
		var read: AirportReader = AirportReader.new(airport)
		var titles: Dictionary[String, bool] = {}
		var letters: Dictionary[String, bool] = {}
		var wishes: int = 0
		for evening: int in EVENINGS:
			var book: EveningBook = read.evening
			var tonight: EveningNow = book.tonight()
			titles[tonight.title] = true
			var said: PackedStringArray = [tonight.title, tonight.story, tonight.rumour]
			for letter: Letter in read.contracts.offers():
				# Nobody writes the same letter twice.
				var whole: String = " ".join(
					[letter.id, letter.story, letter.says, letter.wish_rule]
				)
				assert_dict(letters).not_contains_keys([whole])
				letters[whole] = true
				said.append_array([letter.title, letter.story, letter.person, letter.says])
				said.append_array([letter.wish, letter.wish_rule])
				said.append_array(letter.notes)
				wishes += int(not letter.wish.is_empty())
				if not letter.wish.is_empty():
					var has_face: bool = letter.picture != null
					assert_bool(has_face).override_failure_message(letter.id).is_true()
			_play(airport)
			for wish: WishNow in _verdicts(read):
				said.append_array([wish.title, wish.rule, wish.count, wish.slip])
			for words: String in said:
				assert_bool(words.contains("{")).override_failure_message(words).is_false()
				var is_key: bool = words.length() > 3 and words == words.to_upper()
				(
					assert_bool(is_key and words.contains("_"))
					. override_failure_message(words)
					. is_false()
				)
		assert_int(titles.size()).is_greater(3)
		assert_int(wishes).is_greater(1)


## Whoever may write again, for whatever reason, has words for it in both languages.
func test_every_letter_that_can_come_again_has_its_text() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for id: String in _calendars:
			var airport: Airport = Airport.open(id, 1)
			if airport.sim.evening().is_empty():
				continue
			for contract: Dictionary in Fields.list(airport.map, "contracts"):
				var name: String = str(contract["id"])
				if _is_crossroads(airport, name):
					continue
				var turns: Array = [null] if contract.has("needs") else [null, "other", "plain"]
				for turn: Variant in turns:
					var key: String = ContractBook.again_key(name, turn)
					(
						assert_bool(StringTable.has(key))
						. override_failure_message("%s has no %s" % [language, key])
						. is_true()
					)
	Settings.set_language("en")


func _is_crossroads(airport: Airport, id: String) -> bool:
	var path: String = "res://content/evenings/%s.json" % airport.id
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for evening: Dictionary in file["evenings"]:
		var letter: Dictionary = evening["letter"]
		if letter.has("people") and letter["contracts"][0] == id:
			return true
	return false


## How long a door is open and what gets through it, before anybody signs.
func test_a_letter_says_how_many_bags_a_belt_loads() -> void:
	Settings.set_language("en")
	var airport: Airport = Airport.open("alpine_halt", 1)
	var door: Dictionary = {
		"flight": 0, "gate": 3, "open": 1280, "bags": 280, "plain": 130, "fast": 260
	}
	var outlook: Dictionary = {"rushes": [], "doors": [door]}
	var lines: PackedStringArray = OutlookText.lines(airport, outlook)
	assert_int(lines.size()).is_equal(1)
	for number: String in ["130", "260", "280", "gate 4"]:
		assert_str(lines[0]).contains(number)
	assert_array(OutlookText.places(airport, outlook)).contains([airport.chute_cell(3)])
	outlook = {"rushes": [], "cold": {"flight": 0, "gate": 1, "warm": [0, 2]}}
	assert_str(OutlookText.lines(airport, outlook)[0]).contains("gate 2").contains("1, 3")


## Dogs in a letter: how many, and how many warm places.
func test_a_letter_warns_of_what_the_hall_cannot_take() -> void:
	var airport: Airport = Airport.open("alpine_halt", 4)
	var read: AirportReader = AirportReader.new(airport)
	var warned: PackedStringArray = []
	var rushed: PackedStringArray = []
	for evening: int in EVENINGS:
		for letter: Letter in read.contracts.offers():
			var catches: String = " ".join(letter.catches)
			if catches.contains(tr("OUTLOOK_BEDS").get_slice("}", 1).get_slice("{", 0)):
				warned.append(letter.id)
				assert_str(catches).not_contains(tr("NEED_PET_CRATE"))
			if catches.contains(tr("OUTLOOK_RUSH").get_slice("}", 2).get_slice("{", 0)):
				rushed.append(letter.id)
		_play(airport)
		read.look_at_all()
	assert_array(warned).contains(["husky_express"])
	assert_array(rushed).contains(["gondola_shuttle", "last_lift"])
	# Nothing to say where nothing is missing.
	assert_array(Array(OutlookText.lines(airport, {"rushes": []}))).is_empty()


func test_a_wish_is_read_at_night_and_counted_by_day() -> void:
	var airport: Airport = _evening_with(
		func(letter: Letter) -> bool: return not letter.wish.is_empty()
	)
	var port: Port = Port.new(airport)
	var board: WishBoard = auto_free(WishBoard.new())
	add_child(board)
	board.set_up(port)
	assert_int(board.lines().size()).is_equal(0)
	BotPlayer.prepare(airport)
	port.read.look_at_all()
	assert_int(board.lines().size()).is_greater(0)
	for wish: WishNow in port.read.evening.wishes:
		assert_str(wish.count).is_empty()
	assert_str(airport.order({"do": "open_day"})).is_empty()
	airport.run(Airport.TICKS_PER_SECOND)
	port.read.look_at_all()
	for wish: WishNow in port.read.evening.wishes:
		assert_str(wish.count).is_not_empty()


func test_one_of_two_people_gets_the_slot() -> void:
	var is_choice: Callable = func(letter: Letter) -> bool: return not letter.person_id.is_empty()
	var airport: Airport = _evening_with(is_choice)
	var page: ContractPage = await _open(airport)
	var letters: Array[ContractLetter] = []
	for sheet: ContractLetter in page.sheets:
		if not sheet.letter.person_id.is_empty():
			letters.append(sheet)
	assert_int(letters.size()).is_equal(2)
	# A key that means nothing here leaves the letters where they are.
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	page._input(key)
	await get_tree().process_frame
	assert_bool(is_instance_valid(page) and not page.is_queued_for_deletion()).is_true()
	var pile: int = AirportReader.new(airport).contracts.offers().size() - page.sheets.size()
	assert_bool(page.skip_button().text.begins_with(str(pile))).is_equal(pile > 0)
	assert_str(letters[0].letter.wish).is_not_equal(letters[1].letter.wish)
	letters[1].sign_button().pressed.emit()
	assert_bool(letters[1].is_answered and letters[0].is_answered).is_true()
	assert_array(Fields.list(airport.sim.evening(), "left")).is_not_null()
	var signed: Array[Letter] = AirportReader.new(airport).contracts.signed()
	var is_there: Callable = func(letter: Letter) -> bool: return letter.id == letters[1].letter.id
	assert_bool(signed.any(is_there)).is_true()


## A guest is no surprise: whoever flies tomorrow in any case stands above the letters.
func test_the_page_names_whoever_flies_tomorrow() -> void:
	var airport: Airport = Airport.open("puddleton", 4)
	_play(airport)
	var evening: EveningNow = AirportReader.new(airport).evening.tonight()
	assert_int(evening.flying.size()).is_greater(1)
	var page: ContractPage = await _open(airport)
	var rows: Array[Node] = page.find_children("*", "PlateRow", true, false)
	assert_int(rows.size()).is_equal(page.sheets.size() + 1)
	var slip: TableSlip = auto_free(TableSlip.create("", ["Somebody has heard something"]))
	add_child(slip)
	slip.fit(300.0)
	assert_float(slip.size.x).is_less_equal(300.0)


func test_letters_are_left_only_when_asked_twice() -> void:
	var page: ContractPage = await _open(_evening_with(func(_letter: Letter) -> bool: return true))
	var closed: Array[bool] = [false]
	page.done.connect(func() -> void: closed[0] = true)
	var escape: InputEventAction = InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	page.get_viewport().push_input(escape)
	assert_bool(closed[0]).is_false()
	page.get_viewport().push_input(escape)
	assert_bool(closed[0]).is_true()


## An airport without cards for stamps takes them back for money, one at a press.
func test_a_spare_stamp_becomes_money() -> void:
	var airport: Airport = Airport.open("old_harbour", 4)
	_play(airport)
	var before: Dictionary = airport.sim.books()
	assert_int(Fields.whole(before, "stamps")).is_greater(0)
	var page: SignedPage = auto_free(SignedPage.create(Port.new(airport)))
	add_child(page)
	while not page.is_shown:
		await get_tree().process_frame
	page.trade_button().pressed.emit()
	var after: Dictionary = airport.sim.books()
	assert_int(Fields.whole(after, "stamps")).is_equal(Fields.whole(before, "stamps") - 1)
	assert_int(Fields.whole(after, "money")).is_greater(Fields.whole(before, "money"))


func test_a_verdict_leads_to_the_place() -> void:
	var wish: WishNow = WishNow.new()
	wish.title = "In one go"
	wish.state = WishNow.State.BROKEN
	wish.cell = Vector2i(3, 4)
	var verdict: WishVerdict = auto_free(WishVerdict.create(wish))
	assert_object(verdict.show_button()).is_not_null()
	wish.state = WishNow.State.KEPT
	var kept: WishVerdict = auto_free(WishVerdict.create(wish))
	assert_str(kept.words()).is_equal("WISH_KEPT")


func test_everybody_who_signs_has_a_name() -> void:
	var airport: Airport = Airport.open("puddleton", 1)
	assert_str(PeopleText.title("puddle_hopper")).is_not_empty()
	assert_object(PeopleText.picture(airport, "puddle_hopper")).is_not_null()
	assert_str(PeopleText.title("nobody")).is_empty()


func test_ground_is_taped_off_for_one_day() -> void:
	var airport: Airport = Airport.open("alpine_halt", 1)
	var floor_view: EveningFloorView = auto_free(EveningFloorView.new())
	add_child(floor_view)
	floor_view.set_up(ViewStage.of(airport))
	assert_int(EveningFloorView.glass(airport).size()).is_equal(8)
	assert_int(EveningFloorView.areas_of(airport, "tape").size()).is_equal(0)
	assert_int(EveningFloorView.areas_of(airport, "damp").size()).is_equal(0)
	airport.map["damp"] = [[0, 0, 4, 6], [6, 0, 2, 2]]
	floor_view.refresh_books()
	assert_int(floor_view._water.get_child_count()).is_equal(2)


func test_what_is_folded_away_says_how_many_bags_it_hides() -> void:
	var report: DayReport = DayReport.new()
	assert_str(report.words_for_the_rest()).is_equal("REPORT_UNFOLD")
	for bags: int in [22, 4]:
		var loss: LossNow = LossNow.new()
		loss.bags = bags
		report.losses.append(loss)
	report.other_bags = 20
	assert_str(report.words_for_the_rest()).contains("24")


## The first evening of a career on which one of the letters is like that.
func _evening_with(is_wanted: Callable) -> Airport:
	var airport: Airport = Airport.open("puddleton", 4)
	var read: AirportReader = AirportReader.new(airport)
	for evening: int in EVENINGS:
		if read.contracts.offers().any(is_wanted):
			return airport
		_play(airport)
	fail("no such evening")
	return airport


func _play(airport: Airport) -> void:
	BotPlayer.prepare(airport)
	assert_str(airport.order({"do": "open_day"})).is_empty()
	while airport.is_day():
		airport.run(400)


func _verdicts(read: AirportReader) -> Array[WishNow]:
	var found: Array[WishNow] = []
	for contract: ContractDay in read.reports.last_day().contracts:
		if contract.wish != null:
			found.append(contract.wish)
	return found


func _open(airport: Airport) -> ContractPage:
	var page: ContractPage = ContractPage.create(Port.new(airport))
	auto_free(page)
	add_child(page)
	while not page.is_shown:
		await get_tree().process_frame
	return page


func test_a_wish_reads_the_same_way_in_every_place() -> void:
	var airport: Airport = Airport.open("puddleton", 4)
	var wish: Dictionary = {"kind": "together", "percent": 90, "seconds": 32}
	assert_str(WishText.title(wish)).is_equal(tr("WISH_TOGETHER"))
	assert_str(WishText.rule(airport, "tea_time", wish)).contains("32")
	assert_str(WishText.count(wish, 3, 80)).contains("80")
