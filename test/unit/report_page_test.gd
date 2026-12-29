extends GdUnitTestSuite

## The report of the busiest days still fits on the page, button included.


func before() -> void:
	Settings.use_path(create_temp_dir("report").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)


func after() -> void:
	Settings.set_reduced_motion(false)


func test_a_late_report_fits_and_names_new_contracts_first() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	for day: int in 10:
		BotPlayer.prepare(airport)
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(400)
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	var contracts: int = Fields.list(report, "contracts").size()
	assert_int(contracts).is_greater(ReportBook.MOST_CONTRACTS)
	var page: ReportPage = ReportPage.create(Port.new(airport))
	add_child(page)
	auto_free(page)
	for frame: int in 12:
		await get_tree().process_frame
	var button: Button = page.find_children("*", "Button", true, false)[-1]
	var room: Rect2 = page.get_viewport_rect()
	assert_bool(room.encloses(button.get_global_rect())).is_true()
	var more: String = tr("REPORT_MORE_MET").format(
		{"count": contracts - ReportBook.MOST_CONTRACTS}
	)
	var labels: Array[String] = []
	for node: Node in page.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	assert_array(labels).contains([more])


func test_the_day_an_airport_is_won_does_not_say_that_people_wait() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	var page: ReportPage = auto_free(ReportPage.create(Port.new(airport)))
	page.report = DayReport.new()
	page.report.contracts = [ContractDay.new()]
	assert_str(page._headline()).is_equal("REPORT_TITLE_BAD")
	page.report.is_goal_new = true
	page.report.planned = 100
	page.report.delivered = 80
	assert_str(page._headline()).is_equal("REPORT_TITLE_GOAL_ROUGH")
	page.report.delivered = 95
	assert_str(page._headline()).is_equal("REPORT_TITLE_GOAL")


func test_an_airline_warns_before_it_leaves() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	var built: Array[Vector2i] = []
	for x: int in range(1, 16):
		built.append(Vector2i(x, 5))
	var clear: Array = built.map(func(cell: Vector2i) -> Array: return [cell.x, cell.y])
	assert_str(airport.order({"do": "edit", "remove": clear, "place": []})).is_empty()
	for day: int in 2:
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(400)
	var page: ReportPage = ReportPage.create(Port.new(airport))
	add_child(page)
	auto_free(page)
	# The page is filled step by step.
	for frame: int in 12:
		await get_tree().process_frame
	var labels: Array[String] = []
	for node: Node in page.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	assert_array(labels).contains([tr("REPORT_LEAVES_SOON")])


func test_a_medal_says_which_way_is_better_and_why_there_is_none() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	var report: DayReport = Port.new(airport).read.reports.last_day()
	for medal: MedalDay in report.medals:
		var box: MedalBox = auto_free(MedalBox.create(medal))
		var words: String = ""
		for label: Node in box.find_children("*", "Label", true, false):
			words += (label as Label).text + " "
		assert_str(words).contains(medal.explanation)
	# Nearly nothing was carried with nearly no power: that is no saving machine.
	assert_int(report.medals[2].level).is_equal(0)
	assert_str(report.medals[2].next).is_equal(tr("MEDAL_IDLE"))


func test_the_note_finds_its_place_again_when_the_window_changes() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	var canvas: SubViewport = auto_free(SubViewport.new())
	canvas.size = Vector2i(1920, 1080)
	add_child(canvas)
	var page: ReportPage = ReportPage.create(Port.new(airport))
	canvas.add_child(page)
	for frame: int in 12:
		await get_tree().process_frame
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		canvas.size = size
		for frame: int in 4:
			await get_tree().process_frame
		var note: Control = page._note
		if note.get_parent() == page:
			for node: Node in page.foot.get_children():
				var button: Button = node as Button
				if button != null:
					(
						assert_bool(note.get_global_rect().intersects(button.get_global_rect()))
						. is_false()
					)


## The advice comes a while after the day, and it may not lie on what the report says first.
func test_a_late_advice_lies_beside_the_clipboard_too() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	var canvas: SubViewport = auto_free(SubViewport.new())
	canvas.size = Vector2i(1920, 1080)
	add_child(canvas)
	var port: Port = Port.new(airport)
	var page: ReportPage = ReportPage.create(port)
	canvas.add_child(page)
	for frame: int in 12:
		await get_tree().process_frame
	port.read.changed.emit(AirportReader.ADVICE)
	for frame: int in 2:
		await get_tree().process_frame
	assert_object(page.note().get_parent()).is_same(page)
	assert_bool(page.note().get_global_rect().intersects(page.board.get_global_rect())).is_false()
