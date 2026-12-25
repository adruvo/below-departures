extends GdUnitTestSuite

## Things that come to light by a deed, the shelf they lie on, and the bag with the ribbon.

const FIND_AIRPORTS: PackedStringArray = ["puddleton", "alpine_halt"]


func before_test() -> void:
	Settings.use_path(create_temp_dir("shelf").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)


func after_test() -> void:
	Settings.set_language("en")


func after() -> void:
	Settings.set_reduced_motion(false)


func test_every_thing_has_its_words_and_its_picture() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for id: String in FIND_AIRPORTS:
			var airport: Airport = Airport.open(id, 1)
			for fields: Dictionary in airport.sim.keepsakes():
				var key: String = "KEEPSAKE_" + str(fields["id"]).to_upper()
				for ending: String in ["", "_LABEL", "_HINT"]:
					assert_str(tr(key + ending)).is_not_equal(key + ending)
				var thing: KeepsakeNow = ShelfBook.new(airport).thing(str(fields["id"]))
				assert_object(thing.picture).is_not_null()
				assert_bool(thing.can_go).is_false()


func test_an_empty_shelf_says_what_somebody_has_heard() -> void:
	var airport: Airport = Airport.open("puddleton", 3)
	var shelf: ShelfBook = ShelfBook.new(airport)
	assert_bool(shelf.is_there()).is_true()
	assert_int(shelf.things().size()).is_equal(6)
	(
		assert_int(shelf.heard().size())
		. override_failure_message("nobody has said a word yet")
		. is_equal(0)
	)
	var old: ShelfBook = ShelfBook.new(_without_calendar("puddleton"))
	assert_int(old.heard().size()).is_equal(6)
	for thing: KeepsakeNow in old.heard():
		assert_str(thing.title).is_empty()
		assert_str(thing.words).is_not_empty()


func test_what_was_found_lies_there_and_goes_back() -> void:
	var airport: Airport = _with_flags("alpine_halt", ["found_single_ski", "found_left_shoe"])
	var page: ShelfPage = ShelfPage.create(Port.new(airport))
	add_child(auto_free(page))
	while not page.is_shown:
		await get_tree().process_frame
	var shoe: ShelfPlace = page.place_of("left_shoe")
	assert_int(shoe.thing.state).is_equal(KeepsakeNow.State.FOUND)
	assert_object(shoe.give_button()).is_null()
	page.place_of("single_ski").give_button().pressed.emit()
	await get_tree().process_frame
	var ski: ShelfPlace = page.place_of("single_ski")
	assert_int(ski.thing.state).is_equal(KeepsakeNow.State.RETURNED)
	assert_object(ski.give_button()).is_null()


func test_the_report_shows_what_came_to_light() -> void:
	var report: DayReport = DayReport.new()
	var shelf: ShelfBook = ShelfBook.new(_with_flags("puddleton", ["found_sandwich"]))
	report.finds = [shelf.thing("sandwich")]
	report.stories = [tr("RIBBON_HAROLD_STAYS_KEPT")]
	var news: DayNews = auto_free(DayNews.create(report))
	assert_int(news.get_child_count()).is_equal(2)


func test_the_bag_with_the_ribbon_looks_like_no_other() -> void:
	var airport: Airport = Airport.open("puddleton", 2)
	assert_str(airport.order({"do": "sign_contract", "contract": "first_light"})).is_empty()
	assert_int(Incidents.effects(airport, "bring").size()).is_equal(1)
	var parts: PartBook = PartBook.new(airport, FlightBoard.new(airport))
	var ribbon: RuleOption = parts.options(SortRule.KIND)[-1]
	assert_str(ribbon.by).is_equal(SortRule.MARKED)
	var rule: SortRule = SortRule.new().with(ribbon)
	assert_dict(rule.to_fields()).is_equal({"by": "marked", "except": false})
	assert_bool(SortRule.read(rule.to_fields()).has(ribbon)).is_true()
	assert_str(RuleText.short(airport, rule.to_fields())).is_equal(tr("RULE_MARKED"))
	assert_str(airport.order({"do": "open_day"})).is_empty()
	var view: RibbonView = auto_free(RibbonView.new())
	add_child(view)
	view.set_up(ViewStage.of(airport))
	var seen: int = 0
	while airport.is_day():
		airport.run(200)
		airport.sim.take_snapshot(Rect2(-10.0, -10.0, 200.0, 200.0))
		view.move(ViewMoment.new())
		seen = maxi(seen, view.bags().size())
	# Nobody has built anything, so it never comes down. The report tells of it all the same.
	assert_int(seen).is_less_equal(1)
	var report: DayReport = AirportReader.new(airport).reports.last_day()
	assert_array(Array(report.stories)).is_equal([tr("RIBBON_QUILL_FIRST_MISSED")])


func test_chalk_marks_the_place_until_something_came_to_light() -> void:
	assert_int(EveningFloorView.crosses(Airport.open("puddleton", 1)).size()).is_equal(0)
	var old: Airport = _without_calendar("puddleton")
	assert_int(EveningFloorView.crosses(old).size()).is_equal(2)
	var found: Dictionary = {"do": "remember", "flags": ["found_left_shoe"], "seen": []}
	assert_str(old.order(found)).is_empty()
	assert_int(EveningFloorView.crosses(old).size()).is_equal(1)


func _with_flags(id: String, flags: Array) -> Airport:
	var airport: Airport = Airport.open(id, 1)
	assert_str(airport.order({"do": "remember", "flags": flags, "seen": []})).is_empty()
	return airport


## A career from before there were calendars has heard of everything.
func _without_calendar(id: String) -> Airport:
	var saved: String = Airport.open(id, 1).sim.save_text()
	var diary: RegEx = RegEx.create_from_string('"diary":(\\{(?:[^{}]|(?1))*\\})')
	return Airport.open(id, 1, diary.sub(saved, '"diary":null'))
