extends GdUnitTestSuite

## The pages after a day, and the one page that comes only once.

var _airport: Airport
var _content: Control
var _layer: Node
var _flow: NightFlow


func before_test() -> void:
	Settings.use_path(create_temp_dir("night").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	Save.use_path(create_temp_dir("night").path_join("save.json"))
	_airport = Airport.open("puddleton", 5)
	_content = auto_free(Control.new())
	_layer = auto_free(Node.new())
	_flow = auto_free(NightFlow.new())
	for node: Node in [_content, _layer, _flow]:
		add_child(node)
	_set_up()


func _set_up() -> void:
	var port: Port = Port.new(_airport)
	var shell: Shell = auto_free(Shell.new())
	_content.add_child(shell)
	shell.set_up(port)
	_flow.set_up(_airport, port, _content, PageDesk.new(shell, _layer))


func after() -> void:
	Settings.set_reduced_motion(false)


func test_the_goal_is_celebrated_once_whatever_was_saved_meanwhile() -> void:
	for day: int in 16:
		_play_a_day()
		if _report_says("goal_reached"):
			break
	assert_bool(_report_says("goal_is_new")).is_true()
	# Saved by the clock while the report is still open.
	SaveProfile.store_airport(Save.data, _airport.id, 11, true, [0, 0, 0])
	assert_bool(_opens_the_goal()).is_true()
	_play_a_day()
	assert_bool(_report_says("goal_is_new")).is_false()
	assert_bool(_opens_the_goal()).is_false()


func _play_a_day() -> void:
	BotPlayer.prepare(_airport)
	_airport.order({"do": "open_day"})
	while _airport.is_day():
		_airport.run(400)


func _report_says(key: String) -> bool:
	return Fields.flag(Fields.group(_airport.sim.books(), "report"), key)


func test_any_key_ends_the_moment_after_the_goal_and_so_does_time() -> void:
	for by_key: bool in [true, false]:
		var moment: GoalMoment = GoalMoment.create(_airport.id)
		UiOverlay.open(_content, moment, _layer)
		var ends: Array[bool] = []
		moment.done.connect(ends.append.bind(true))
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		moment._input(key)
		assert_array(ends).is_empty()
		moment._process(1.0 if by_key else GoalMoment.SECONDS)
		moment._input(key)
		assert_array(ends).is_equal([true])


## Goes through the report and says whether the page with the goal follows.
func _opens_the_goal() -> bool:
	for page: Node in _layer.get_children():
		page.free()
	_flow.begin()
	if _layer.get_child(-1) is GoalMoment:
		var moment: GoalMoment = _layer.get_child(-1)
		assert_bool(_content.visible).is_false()
		moment._process(GoalMoment.SECONDS)
	assert_bool(_content.visible).is_true()
	var report: Page = _layer.get_child(-1)
	report.finish()
	return _layer.get_child(-1) is GoalPage


func test_after_the_report_of_a_schedule_comes_its_board() -> void:
	Session.play_daily(20800)
	_airport = Airport.open_daily(20800)
	_set_up()
	_play_a_day()
	_flow._after_report()
	assert_object(_layer.get_node_or_null("DailyPage")).is_not_null()
	Session.play_career()


func test_the_demo_ends_with_its_last_page() -> void:
	Edition.is_demo_forced = true
	_airport = Airport.open("alpine_halt", 5)
	_set_up()
	_play_a_day()
	var left: Array[bool] = []
	_flow.menu_pressed.connect(left.append.bind(true))
	_flow._after_report()
	Edition.is_demo_forced = false
	var page: DemoEndPage = _layer.get_node("DemoEndPage")
	assert_array(left).is_empty()
	page.finish()
	assert_int(left.size()).is_equal(1)


func test_the_campaign_ends_once_with_all_that_was_carried() -> void:
	SaveProfile.store_airport(Save.data, "puddleton", 12, true, [3, 2, 1], true, 9500)
	SaveProfile.store_airport(Save.data, "meridian", 20, true, [1, 1, 1], true, 180000)
	Settings.set_reduced_motion(true)
	var page: EndingPage = auto_free(EndingPage.create())
	add_child(page)
	var said: bool = false
	for label: Label in page.find_children("*", "Label", true, false):
		said = said or label.text.contains(Amounts.number(189500))
	assert_bool(said).is_true()
	assert_bool(Career.is_ending(_airport)).is_false()


## The names of the pages of one night, until the player may build.
func _pages_of_a_night() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	_flow.begin()
	while _layer.get_child_count() > 0:
		var page: Node = _layer.get_child(-1)
		names.append(page.name)
		if page is GoalMoment:
			(page as GoalMoment)._process(GoalMoment.SECONDS)
		else:
			(page as Page).finish()
		page.free()
	return names


func test_homecoming_opens_the_last_page_on_one_night_only() -> void:
	var saved: String = Airport.open("meridian", 1).sim.save_text()
	assert_str(saved).contains('"stamped_before":[]')
	saved = saved.replace('"stamped_before":[]', '"stamped_before":["homecoming"]')
	_airport = Airport.open("meridian", 1, saved)
	_set_up()
	_airport.order({"do": "open_day"})
	while _airport.is_day():
		_airport.run(400)
	var first: PackedStringArray = _pages_of_a_night()
	assert_array(first.slice(0, 3)).is_equal(["GoalMoment", "ReportPage", "EndingPage"])
	assert_bool(SaveProfile.has_seen_hint(Save.data, Career.ENDING)).is_true()
	assert_array(_pages_of_a_night()).not_contains(["GoalMoment", "EndingPage"])
