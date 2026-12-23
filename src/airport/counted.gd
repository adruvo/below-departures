class_name Counted
extends RefCounted
## Texts with a number whose words change with it: KEY for most numbers, KEY_ONE for one and, in
## languages that need it, KEY_FEW for two to four.


static func text(key: String, count: int) -> String:
	var special: String = key
	if count == 1:
		special = key + "_ONE"
	elif count >= 2 and count <= 4:
		special = key + "_FEW"
	var words: String = TranslationServer.translate(special)
	return words if words != special else String(TranslationServer.translate(key))
