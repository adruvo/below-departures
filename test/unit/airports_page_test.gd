extends GdUnitTestSuite

## The page of airports: nothing sticks out of a card, in any language, and two steps fly there.


func before() -> void:
	Settings.use_path(create_temp_dir("select").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	Save.use_path(create_temp_dir("select").path_join("save.json"))


func after() -> void:
	Settings.set_reduced_motion(false)
	TranslationServer.set_locale("en")


func _open_page() -> AirportsPage:
	# The first two are open, the others are locked.
	SaveProfile.store_airport(Save.data, "puddleton", 14, true, [3, 2, 1])
	var page: AirportsPage = auto_free(AirportsPage.create())
	add_child(page)
	while not page.is_shown:
		await get_tree().process_frame
	return page


func test_every_card_holds_its_words() -> void:
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		var page: AirportsPage = await _open_page()
		for id: String in GameConfig.AIRPORTS:
			var card: BoardingPass = page.card_of(id)
			var held: Control = card.get_child(0)
			assert_float(held.get_combined_minimum_size().y).is_less_equal(card.size.y)


func test_the_airport_of_the_career_is_chosen_and_a_press_flies() -> void:
	SaveProfile.open_airport(Save.data, "puddleton")
	var page: AirportsPage = await _open_page()
	var flown: Array[String] = []
	page.airport_chosen.connect(flown.append)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(page.card_of("puddleton"))
	assert_bool(page.card_of("costa_mirage").disabled).is_true()
	page.card_of("alpine_halt").pressed.emit()
	assert_array(flown).is_empty()
	page.fly_button().pressed.emit()
	page.card_of("alpine_halt").pressed.emit()
	assert_array(flown).is_equal(["alpine_halt", "alpine_halt"])
