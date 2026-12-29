extends GdUnitTestSuite

## No screen ever shows a key instead of words: every text the game can ask for is in the table, in
## both languages and at every airport.

const LANGUAGES: PackedStringArray = ["en", "sk"]


func after_test() -> void:
	TranslationServer.set_locale("en")


func test_every_key_a_screen_can_ask_for_has_words() -> void:
	var families: Dictionary[String, PackedStringArray] = KeyFamilies.new().all()
	var missing: Dictionary[String, bool] = {}
	for language: String in LANGUAGES:
		TranslationServer.set_locale(language)
		for beginning: String in families:
			assert_int(families[beginning].size()).override_failure_message(beginning).is_greater(0)
			for key: String in families[beginning]:
				if not StringTable.has(key):
					missing[language + " " + key] = true
	assert_array(missing.keys()).is_empty()


func test_every_text_that_is_put_together_is_known_here() -> void:
	var families: Dictionary[String, PackedStringArray] = KeyFamilies.new().all()
	var unknown: PackedStringArray = []
	for beginning: String in KeyFamilies.in_source(_source_of("res://src")):
		if not families.has(beginning) and not KeyFamilies.BY_THEMSELVES.has(beginning):
			unknown.append(beginning)
	assert_array(Array(unknown)).is_empty()


func _source_of(dir: String) -> String:
	var text: String = ""
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			text += FileAccess.get_file_as_string(dir.path_join(file))
	for inner: String in DirAccess.get_directories_at(dir):
		text += _source_of(dir.path_join(inner))
	return text
