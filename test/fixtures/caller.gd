class_name Caller
extends RefCounted
## An airport where somebody rings, for tests: no content has a call yet that comes on day one.

const AIRPORT: String = "puddleton"
const RINGS_AT: int = 30
const ID: String = "captain"
const INCIDENTS: Dictionary = {
	ID:
	{
		"when": {"day": 1},
		"asks":
		{
			"rings": {"at": RINGS_AT, "seconds": 15},
			"choices":
			[
				{"id": "wait", "effects": [{"do": "later", "seconds": 20, "flight": "PH"}]},
				{"id": "pay", "effects": [{"do": "money", "amount": -100}]},
				{"id": "bribe", "effects": [{"do": "money", "amount": -99999}]},
			]
		}
	}
}


static func airport() -> Airport:
	var made: Airport = Airport.new()
	made.id = AIRPORT
	var problem: String = made.sim.read_content(AIRPORT, _text)
	assert(problem.is_empty(), problem)
	made._read_map()
	made._begin(7, "")
	made.refresh_look()
	return made


static func _text(file: String) -> String:
	if file != "airports/%s.json" % AIRPORT:
		return ContentFiles.text(file)
	# Written into the text, or every whole number of the file would become a broken one.
	var added: String = '{"incidents": %s,' % JSON.stringify(INCIDENTS)
	return added + ContentFiles.text(file).trim_prefix("{")
