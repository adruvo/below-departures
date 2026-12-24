class_name Tongues
extends RefCounted
## The languages of the game for tests, and one with every word a good third longer, as German is.

const ALL: PackedStringArray = ["en", "sk", LONGER]
const LONGER: String = "longer"
const EXPANSION: String = "internationalization/pseudolocalization/"


static func speak(language: String) -> void:
	var is_longer: bool = language == LONGER
	Settings.set_language("en" if is_longer else language)
	for setting: String in ["replace_with_accents", "double_vowels", "fake_bidi", "override"]:
		ProjectSettings.set_setting(EXPANSION + setting, false)
	ProjectSettings.set_setting(EXPANSION + "expansion_ratio", 0.38)
	ProjectSettings.set_setting(EXPANSION + "prefix", "")
	ProjectSettings.set_setting(EXPANSION + "suffix", "")
	TranslationServer.pseudolocalization_enabled = is_longer
	TranslationServer.reload_pseudolocalization()
