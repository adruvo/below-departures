class_name StringTable
extends RefCounted
## Questions about the string table.


## Whether the language of the player has a text of its own for this key.
static func has(key: String) -> bool:
	for table: Translation in TranslationServer.find_translations(
		TranslationServer.get_locale(), false
	):
		if not table.get_message(key).is_empty():
			return true
	return false
