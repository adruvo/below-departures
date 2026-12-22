class_name FlightStatus
extends RefCounted
## What the departures boards say about a flight, the one on the screen and the one in the terminal.

const CLOSING_SECONDS: float = 15.0


static func text(airport: Airport, state: Dictionary) -> String:
	var phase: String = state["phase"]
	var left: float = _seconds_left(airport, state)
	if phase == "open" and left < CLOSING_SECONDS:
		return "%s %d" % [_say("FLIGHT_CLOSING"), ceili(left)]
	if phase == "expected" or phase == "arrived":
		if phase == "expected" and airport.is_day() and Fields.whole(state, "checked_in") > 0:
			return _say("FLIGHT_CHECKIN")
		var open: float = Fields.number(state, "open") / Airport.TICKS_PER_SECOND
		return _say("FLIGHT_FROM").format({"time": airport.clock_text(open)})
	return _say("FLIGHT_" + phase.to_upper())


static func color(airport: Airport, state: Dictionary) -> Color:
	var phase: String = state["phase"]
	if phase == "open":
		var is_closing: bool = _seconds_left(airport, state) < CLOSING_SECONDS
		return Palette.ALARM if is_closing else Palette.positive()
	return Palette.TEXT_DIM if phase in ["gone", "expected"] else Palette.TEXT


static func _seconds_left(airport: Airport, state: Dictionary) -> float:
	return Fields.number(state, "close") / Airport.TICKS_PER_SECOND - airport.now()


static func _say(key: String) -> String:
	return TranslationServer.translate(key)
