extends GdUnitTestSuite

## The page of airports: nothing sticks out of a card, in any language.


func before() -> void:
	Settings.use_path(create_temp_dir("select").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	Save.use_path(create_temp_dir("select").path_join("save.json"))


func after() -> void:
	Settings.set_reduced_motion(false)
	TranslationServer.set_locale("en")


func test_every_card_holds_its_words() -> void:
	# The first two are open, the others are locked.
	SaveProfile.store_world(Save.data, "puddleton", "", 14, true, [3, 2, 1])
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		var screen: AirportSelect = AirportSelect.new()
		add_child(screen)
		for frame: int in 3:
			await get_tree().process_frame
		var cards: Array[Node] = screen.find_children("*", "ChoiceCard", true, false)
		assert_int(cards.size()).is_equal(GameConfig.AIRPORTS.size())
		for card: ChoiceCard in cards:
			var frame_box: Control = card.body.get_parent()
			assert_float(frame_box.get_combined_minimum_size().y).is_less_equal(card.size.y)
		screen.free()
