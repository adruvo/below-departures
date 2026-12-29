extends GdUnitTestSuite
## The voice in the hall: rarely, after the gong, and never without words on the screen.

const KINDS: PackedStringArray = [Announcer.LAST_CALL, Announcer.GATE_CHANGE, Announcer.TROUBLE]


func test_every_airport_has_three_sentences_in_both_languages() -> void:
	var announcer: Announcer = auto_free(Announcer.new())
	assert_array(announcer.airports()).contains_same_exactly_in_any_order(Catalog.airports())
	for id: String in announcer.airports():
		announcer.enter(id)
		for kind: String in KINDS:
			assert_bool(ResourceLoader.exists(Announcer.path_of(id, kind))).is_true()
			for locale: String in GameConfig.SUPPORTED_LOCALES:
				var words: Translation = TranslationServer.get_translation_object(locale)
				assert_str(words.get_message(announcer.line(kind))).is_not_empty()


func test_at_most_one_in_ninety_seconds_and_the_gong_comes_first() -> void:
	var announcer: Announcer = auto_free(Announcer.new())
	add_child(announcer)
	assert_bool(announcer.may_speak()).is_false()
	announcer.enter("puddleton")
	assert_float(announcer.announce(Announcer.LAST_CALL)).is_greater(3.0)
	assert_float(announcer.announce(Announcer.TROUBLE)).is_equal(0.0)
	announcer.advance(1.0)
	assert_bool(announcer.is_speaking()).is_false()
	announcer.advance(1.0)
	assert_bool(announcer.is_speaking()).is_true()
	announcer.advance(Announcer.EVERY - 3.0)
	assert_bool(announcer.may_speak()).is_false()
	announcer.advance(2.0)
	assert_bool(announcer.may_speak()).is_true()
	announcer.enter("")
	assert_bool(announcer.is_speaking()).is_false()


func test_its_words_are_shown_with_captions_and_without() -> void:
	var captions: bool = Settings.data.captions
	var shown: Array[String] = []
	var toasted: Array[String] = []
	var on_caption: Callable = func(line: String, _where: Vector2) -> void: shown.append(line)
	var on_toast: Callable = func(line: String) -> void: toasted.append(line)
	Audio.captioned.connect(on_caption)
	Events.toast_requested.connect(on_toast)
	Audio.enter("costa_mirage")
	Audio.announcer.advance(Announcer.EVERY * 2.0)
	Settings.data.captions = true
	Audio.announce(Announcer.GATE_CHANGE, {"flight": "PH", "gate": 7})
	Audio.announcer.advance(Announcer.EVERY * 2.0)
	Settings.data.captions = false
	Audio.announce(Announcer.TROUBLE)
	Settings.data.captions = captions
	Audio.captioned.disconnect(on_caption)
	Events.toast_requested.disconnect(on_toast)
	Audio.announcer.enter("")
	assert_int(shown.size()).is_equal(2)
	assert_str(shown[0]).contains("PH").contains("7")
	assert_array(toasted).has_size(1)


func test_nobody_speaks_into_the_last_scene() -> void:
	var announcer: Announcer = auto_free(Announcer.new())
	add_child(announcer)
	announcer.enter("meridian")
	announcer.is_held = true
	assert_float(announcer.announce(Announcer.TROUBLE)).is_equal(0.0)
	announcer.is_held = false
	assert_float(announcer.announce(Announcer.TROUBLE)).is_greater(3.0)
	announcer.is_held = true
	announcer.enter("meridian")
	assert_bool(announcer.is_held).is_false()
