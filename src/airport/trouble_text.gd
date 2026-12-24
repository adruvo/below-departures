class_name TroubleText
extends RefCounted
## What goes wrong tomorrow, in words: see sim::trouble::Trouble.

const TICKS: float = Airport.TICKS_PER_SECOND


## "Fog: every plane from 12:40 leaves 48 minutes later". "" on a quiet day.
static func sentence(airport: Airport, trouble: Dictionary) -> String:
	if trouble.is_empty():
		return ""
	var what: String = trouble["what"]
	var words: Dictionary = {}
	match what:
		"fog":
			words["time"] = _time(airport, trouble, "from")
			words["minutes"] = _minutes(airport, Fields.number(trouble, "delay") / TICKS)
		"gate_change":
			words["flight"] = _flight(airport, trouble)
			words["from"] = Fields.whole(trouble, "from") + 1
			words["to"] = Fields.whole(trouble, "to") + 1
		"motor":
			words["time"] = _time(airport, trouble, "at")
		"strike":
			words["hall"] = Fields.whole(trouble, "hall") + 1
			words["time"] = _time(airport, trouble, "from")
			words["until"] = _time(airport, trouble, "until")
		"team":
			words["flight"] = _flight(airport, trouble)
			words["bags"] = Fields.whole(trouble, "bags")
			words["time"] = _time(airport, trouble, "at")
	return _tr("TROUBLE_" + what.to_upper()).format(words)


## Key of the sentence that says what helps.
static func answer_key(airport: Airport, trouble: Dictionary) -> String:
	return CauseText.for_sale(airport, "TROUBLE_%s_ANSWER" % str(trouble["what"]).to_upper())


## The field where it happens, [constant Floors.NOWHERE] when that is everywhere or not known yet.
static func place(airport: Airport, trouble: Dictionary) -> Vector2i:
	match str(trouble.get("what", "")):
		"motor":
			var failing: Dictionary = airport.sim.failing()
			return Fields.cell(failing) if not failing.is_empty() else Floors.NOWHERE
		"gate_change":
			return airport.chute_cell(Fields.whole(trouble, "to"))
		"strike":
			return airport.source_cell(Fields.whole(trouble, "hall"))
		"team":
			var flight: Dictionary = airport.flight_defs[Fields.whole(trouble, "flight")]
			return airport.source_cell(Fields.whole(flight, "source"))
	return Floors.NOWHERE


static func _flight(airport: Airport, trouble: Dictionary) -> String:
	return str(airport.flight_defs[Fields.whole(trouble, "flight")]["code"])


static func _time(airport: Airport, trouble: Dictionary, key: String) -> String:
	return airport.clock_text(Fields.number(trouble, key) / TICKS)


## How far the clock in the hall goes on in some seconds of the day.
static func _minutes(airport: Airport, seconds: float) -> int:
	var clock: Array = Fields.list(airport.map, "clock")
	var first: float = clock[0]
	var last: float = clock[1]
	return roundi((last - first) * seconds / Fields.number(airport.map, "day_seconds"))


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
