class_name TroubleText
extends RefCounted
## What happens tomorrow, in words. An incident has a sentence of its own, and its effects say when,
## where and how much.

const TICKS: float = Airport.TICKS_PER_SECOND


## "Fog: every plane from 12:40 leaves 48 minutes later".
static func sentence(airport: Airport, incident: Dictionary) -> String:
	var words: Dictionary = numbers(airport, Fields.list(incident, "effects"))
	return _tr("TROUBLE_" + str(incident["id"]).to_upper()).format(words)


## When, where and how much, for the gaps in a sentence. The first effect that knows a word has it.
static func numbers(airport: Airport, effects: Array) -> Dictionary:
	var words: Dictionary = {}
	for effect: Dictionary in effects:
		words.merge(_words(airport, effect))
	return words


## The same of an answer nobody has given yet: its times are still seconds of the day.
static func of_road(airport: Airport, effects: Array) -> Dictionary:
	for effect: Dictionary in effects:
		if effect["do"] == "close_road":
			return {
				"road": Fields.whole(effect, "road") + 1,
				"time": airport.clock_text(Fields.number(effect, "from")),
				"until": airport.clock_text(Fields.number(effect, "until")),
			}
	return {}


## Key of the sentence that says what helps.
static func answer_key(airport: Airport, incident: Dictionary) -> String:
	return CauseText.for_sale(airport, "TROUBLE_%s_ANSWER" % str(incident["id"]).to_upper())


## The field where it happens, [constant Floors.NOWHERE] when that is everywhere or not known yet.
static func place(incident: Dictionary) -> Vector2i:
	return Fields.cell(incident, "place") if incident.has("place") else Floors.NOWHERE


static func _words(airport: Airport, effect: Dictionary) -> Dictionary:
	match str(effect["do"]):
		"later":
			var minutes: int = _minutes(airport, Fields.number(effect, "delay") / TICKS)
			var words: Dictionary = {"time": _time(airport, effect, "from"), "minutes": minutes}
			if effect["flight"] != null:
				words["flight"] = _flight(airport, effect)
			return words
		"other_gate":
			return {
				"flight": _flight(airport, effect),
				"from": Doors.short(airport, Fields.whole(effect, "from")),
				"to": Doors.short(airport, Fields.whole(effect, "to")),
			}
		"stop_belt":
			return {"time": _time(airport, effect, "at")}
		"close_desks":
			return {
				"hall": Fields.whole(effect, "hall") + 1,
				"time": _time(airport, effect, "from"),
				"until": _time(airport, effect, "until"),
			}
		"close_road":
			return {
				"road": Fields.whole(effect, "road") + 1,
				"time": _time(airport, effect, "from"),
				"until": _time(airport, effect, "until"),
			}
		"crowd":
			return {
				"flight": _flight(airport, effect),
				"bags": Fields.whole(effect, "bags"),
				"time": _time(airport, effect, "at"),
			}
		"bring":
			return {"flight": _flight(airport, effect)}
		"money":
			return {"money": absi(Fields.whole(effect, "amount"))}
		"stamps":
			return {"stamps": Fields.whole(effect, "count")}
	return {}


static func _flight(airport: Airport, effect: Dictionary) -> String:
	return str(airport.flight_defs[Fields.whole(effect, "flight")]["code"])


static func _time(airport: Airport, effect: Dictionary, key: String) -> String:
	return airport.clock_text(Fields.number(effect, key) / TICKS)


## How far the clock in the hall goes on in some seconds of the day.
static func _minutes(airport: Airport, seconds: float) -> int:
	var clock: Array = Fields.list(airport.map, "clock")
	var first: float = clock[0]
	var last: float = clock[1]
	return roundi((last - first) * seconds / Fields.number(airport.map, "day_seconds"))


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
