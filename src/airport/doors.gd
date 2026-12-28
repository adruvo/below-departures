class_name Doors
extends RefCounted
## Names of the ways out: gates have numbers, carousels where a family waits have letters.

const FIRST_LETTER: int = 65


## Whether people come here for their bags, instead of a plane.
static func is_family(airport: Airport, stand: int) -> bool:
	var place: Dictionary = Fields.list(airport.map, "stands")[stand]
	return Fields.flag(place, "reclaim")


## How many of them are gates. In every airport file the carousels follow behind them.
static func gates(airport: Airport) -> int:
	for stand: int in airport.stand_count():
		if is_family(airport, stand):
			return stand
	return airport.stand_count()


## "7", or "A".
static func short(airport: Airport, stand: int) -> String:
	return letter(stand, gates(airport))


## The same where nobody knows the airport, only where its carousels begin.
static func letter(stand: int, first_family: int) -> String:
	return str(stand + 1) if stand < first_family else char(FIRST_LETTER + stand - first_family)


## A text about a gate, with {gate} filled in. About a carousel it is the one that ends in _HOME.
static func words(airport: Airport, key: String, stand: int, more: Dictionary = {}) -> String:
	var ending: String = "_HOME" if is_family(airport, stand) else ""
	var gaps: Dictionary = {"gate": short(airport, stand)}
	return TranslationServer.translate(key + ending).format(gaps.merged(more))


## "Gate 7", or "Carousel A".
static func title(airport: Airport, stand: int) -> String:
	return words(airport, "GATE_NUMBER", stand)
