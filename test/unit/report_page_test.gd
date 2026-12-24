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
