extends GdUnitTestSuite

## The report of the busiest days still fits on the screen, button included.


func before() -> void:
	Settings.use_path(create_temp_dir("report").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)


func after() -> void:
	Settings.set_reduced_motion(false)


func test_a_late_report_fits_and_names_new_contracts_first() -> void:
	var airport: Airport = Airport.open("puddleton", 5)
	for day: int in 10:
		airport.sim.let_bot_prepare()
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(400)
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	var contracts: int = Fields.list(report, "contracts").size()
	assert_int(contracts).is_greater(ReportScreen.MOST_CONTRACTS)
	var screen: ReportScreen = ReportScreen.create(airport)
	add_child(screen)
	auto_free(screen)
	for frame: int in 4:
		await get_tree().process_frame
	var button: Button = screen.find_children("*", "Button", true, false)[-1]
	var room: Rect2 = screen.get_viewport_rect()
	assert_bool(room.encloses(button.get_global_rect())).is_true()
	var more: String = tr("REPORT_MORE_MET").format(
		{"count": contracts - ReportScreen.MOST_CONTRACTS}
	)
	var labels: Array[String] = []
	for node: Node in screen.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	assert_array(labels).contains([more])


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
	var screen: ReportScreen = ReportScreen.create(airport)
	add_child(screen)
	auto_free(screen)
	var labels: Array[String] = []
	for node: Node in screen.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	assert_array(labels).contains(["REPORT_LEAVES_SOON"])
