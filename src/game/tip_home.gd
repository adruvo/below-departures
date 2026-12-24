class_name TipHome
## The airport where a tip belongs: the first one that needs what it says. Whoever comes to a later
## airport has long found it out, so nothing is explained there again. The lists are in
## content/index.json.

const FIRST_WORDS: String = "first_"


## True while the player is at the home of the tip or on the way there.
static func is_open(tip: String, airport: String) -> bool:
	if tip.begins_with(FIRST_WORDS):
		return tip == FIRST_WORDS + airport
	var ahead: PackedStringArray = Catalog.airports().slice(Catalog.airports().find(airport))
	return Array(ahead).any(func(id: String) -> bool: return Catalog.tips(id).has(tip))
