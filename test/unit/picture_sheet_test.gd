extends GdUnitTestSuite

var _sheet: PictureSheet


func before_test() -> void:
	Settings.use_path(create_temp_dir("picture_sheet").path_join("settings.cfg"))
	Settings.set_quality(PictureData.Quality.HIGH)
	_sheet = auto_free(PictureSheet.new())
	add_child(_sheet)


func after() -> void:
	Settings.use_path(create_temp_dir("picture_sheet").path_join("none.cfg"))


## The control of the line with this title.
func _line(title: String) -> Control:
	for control: Control in _sheet.rows.find_children("*", "Control", true, false):
		if control.name == title:
			return control
	return null


func _cycle(title: String) -> OptionCycle:
	return _line(title) as OptionCycle


func test_a_level_moves_the_lines_below_it() -> void:
	_cycle("SETTINGS_QUALITY").step(1)
	assert_int(Settings.data.picture.quality()).is_equal(PictureData.Quality.LOW)
	assert_str(_cycle("SETTINGS_SHADOWS").current_text()).is_equal("SETTINGS_SHADOWS_LOW")
	assert_str(_cycle("SETTINGS_SMOOTHING").current_text()).is_equal("FXAA")
	assert_str(_cycle("SETTINGS_RENDER").current_text()).contains("75%")
	assert_bool((_line("SETTINGS_FINE_LIGHT") as SwitchLine).button_pressed).is_false()


func test_a_line_makes_the_level_your_own_and_a_step_leads_back() -> void:
	_cycle("SETTINGS_SHADOWS").step(1)
	assert_int(Settings.data.picture.shadows).is_equal(PictureData.Shadows.NONE)
	assert_str(_cycle("SETTINGS_QUALITY").current_text()).is_equal(PictureSheet.OWN)
	_cycle("SETTINGS_QUALITY").step(-1)
	assert_int(Settings.data.picture.quality()).is_equal(PictureData.Quality.HIGH)
	assert_str(_cycle("SETTINGS_QUALITY").current_text()).is_equal("SETTINGS_QUALITY_HIGH")


func test_the_frame_limit_reaches_the_engine() -> void:
	var limit: OptionCycle = _cycle("SETTINGS_FRAME_LIMIT")
	limit.step(1)
	assert_int(Engine.max_fps).is_equal(30)
	limit.step(1)
	assert_int(Engine.max_fps).is_equal(40)
	limit.step(-1)
	limit.step(-1)
	assert_int(Engine.max_fps).is_equal(0)


func test_every_line_says_what_it_is_for() -> void:
	for control: Control in _sheet.rows.find_children("*", "Control", true, false):
		if control.accessibility_name.is_empty():
			continue
		_sheet.rows.looked_at.emit(String(control.name))
		assert_str(_sheet.hint_text()).is_not_empty().not_contains("_HINT").not_contains("{")


func test_the_card_names_the_time_before_only_when_it_was_another() -> void:
	assert_str(CardMeter.words(0.0, 0.0)).is_equal(tr("SETTINGS_CARD_WAIT"))
	assert_str(CardMeter.words(4.1, 0.0)).contains("4.1").not_contains("was")
	assert_str(CardMeter.words(4.1, 4.0)).not_contains("was")
	assert_str(CardMeter.words(3.0, 4.0)).contains("3.0").contains("4.0")


## Without a window there is one screen that nobody can choose.
func test_the_window_knows_its_screens() -> void:
	assert_int(GameWindow.monitors().size()).is_equal(DisplayServer.get_screen_count())


## Another sheet must not move the tabs away from under the pointer.
func test_the_tabs_stay_where_they_are() -> void:
	var canvas: SubViewport = auto_free(SubViewport.new())
	add_child(canvas)
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800)]:
		canvas.size = size
		var page: SettingsPage = SettingsPage.create()
		canvas.add_child(page)
		var places: Array[Vector2] = []
		for id: StringName in SettingsPage.TABS:
			page.show_tab(id)
			for frame: int in 4:
				await get_tree().process_frame
			places.append(page.tab_of(&"sound").global_position)
		for place: Vector2 in places:
			assert_vector(place).is_equal(places[0])
		page.queue_free()
