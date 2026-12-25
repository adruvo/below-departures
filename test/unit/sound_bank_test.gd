extends GdUnitTestSuite
## Every sound the game asks for is there, has a rule, and says in words what matters.

const SOURCES: String = "res://src"

var _bank: SoundBank = SoundBank.new()
var _book: SoundBook = SoundBook.new()


func test_every_sound_the_code_plays_has_a_rule_and_every_rule_is_played() -> void:
	var code: String = _read_all(SOURCES)
	var call: RegEx = RegEx.create_from_string('Audio\\.play(?:\\.bind)?\\(\\s*&"(\\w+)"')
	var played: Dictionary[String, bool] = {}
	for found: RegExMatch in call.search_all(code):
		played[found.get_string(1)] = true
	assert_int(played.size()).is_greater(20)
	for sound: String in played:
		assert_bool(_book.rules.has(StringName(sound))).is_true()
	for sound: StringName in _book.rules:
		var is_used: bool = _book.rules[sound].motion >= 0 or code.contains('&"%s"' % sound)
		assert_bool(is_used).override_failure_message("%s is never played" % sound).is_true()


func test_every_rule_has_files_and_every_file_a_rule() -> void:
	var instruments: Array[StringName] = []
	for id: String in Catalog.airports():
		var stage: SoundStage = _book.stage(id)
		instruments.append(stage.gong)
		instruments.append(stage.goal)
		for role: String in stage.voices:
			instruments.append(stage.voices[role].instrument)
	for sound: StringName in _book.rules:
		var rule: SoundRule = _book.rules[sound]
		if rule.is_phrase():
			if rule.instrument != SignalDesk.GONG:
				instruments.append(StringName(rule.instrument))
			if not rule.answer.is_empty():
				instruments.append(StringName(rule.answer))
		elif sound != SoundStage.GOAL and (rule.weight > 0.0 or rule.voice.is_empty()):
			assert_bool(_bank.has_sound(sound)).is_true()
	for sound: StringName in _bank.sounds():
		var is_wanted: bool = _book.rules.has(sound) or instruments.has(sound)
		assert_bool(is_wanted).override_failure_message("nobody plays %s" % sound).is_true()
		for path: String in _bank.files(sound):
			assert_bool(ResourceLoader.exists(path)).is_true()


func test_trouble_and_the_airport_are_told_in_both_languages() -> void:
	for sound: StringName in _book.rules:
		var rule: SoundRule = _book.rules[sound]
		if rule.rank != SoundRule.Rank.TROUBLE and rule.rank != SoundRule.Rank.AIRPORT:
			continue
		if not rule.told_by.is_empty():
			rule = _book.rules[rule.told_by]
		assert_str(rule.caption).is_not_empty()
		for locale: String in GameConfig.SUPPORTED_LOCALES:
			var translation: Translation = TranslationServer.get_translation_object(locale)
			assert_str(translation.get_message(rule.caption)).is_not_empty()


func test_never_the_same_take_twice_and_the_nearest_note_is_bent() -> void:
	var last: String = ""
	var played: Dictionary[String, int] = {}
	for turn: int in 60:
		var take: String = _bank.pick(&"push").take
		assert_str(take).is_not_equal(last)
		played[take] = turn
		last = take
	assert_int(played.size()).is_equal(_bank.files(&"push").size())
	assert_int(SoundBank.nearest(PackedInt32Array([51, 54, 57]), 55)).is_equal(54)
	var stroke: SoundBank.Stroke = _bank.pick(&"marimba", 56)
	assert_float(stroke.pitch).is_equal_approx(pow(2.0, 1.0 / 12.0), 0.0001)


func test_everything_is_unpacked_beside_the_game() -> void:
	var bank: SoundBank = SoundBank.new()
	assert_object(bank.pick(&"stamp").stream).is_null()
	bank.prepare()
	bank.finish()
	assert_bool(bank.is_ready()).is_true()
	for sound: StringName in bank.sounds():
		var stream: AudioStream = bank.pick(sound).stream if not _is_tone(sound) else null
		if stream != null:
			assert_float(stream.get_length()).is_equal_approx(_bank.seconds(sound), 0.6)
	assert_object(bank.pick(&"marimba", 60).stream).is_not_null()


func test_a_bed_loops() -> void:
	for bed: String in SoundBeds.BELTS:
		assert_bool(_bank.bed(bed).loop).is_true()
		assert_float(_bank.bed_gain(bed)).is_less(0.0)
	for share: float in [0.0, 0.3, 0.5, 0.8, 1.0]:
		var power: float = 0.0
		for level: float in SoundBeds.crossfade(share):
			power += level * level
		assert_float(power).is_equal_approx(1.0, 0.0001)


func _is_tone(sound: StringName) -> bool:
	return not _book.rules.has(sound)


func _read_all(folder: String) -> String:
	var text: String = ""
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			text += FileAccess.get_file_as_string(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		text += _read_all(folder.path_join(inner))
	return text
