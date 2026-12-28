class_name GateBook
extends RefCounted
## The gates of the coming day, for whoever asks: which of them a flight can leave from, and why
## it cannot leave from the others. Nothing in here is asked for in every frame.

const REASONS: Dictionary[String, String] = {
	"no_ground": "GATE_NO_LAND", "nothing_there": "GATE_NOT_BUILT", "not_now": "ERROR_NOT_NOW"
}
const HOUR: int = 60

var count: int = 0
## How many of them are gates and have a number. Behind them come carousels.
var numbered: int = 0

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport
	count = airport.stand_count()
	numbered = Doors.gates(airport)


## All gates for one flight, by number.
func choices(flight: FlightNow) -> Array[GateChoice]:
	var found: Array[GateChoice] = []
	for gate: int in count:
		found.append(choice(flight, gate))
	return found


func choice(flight: FlightNow, gate: int) -> GateChoice:
	var made: GateChoice = GateChoice.new()
	made.gate = gate
	if flight.gate == gate:
		made.state = GateChoice.State.MINE
		made.words = _tr("GATE_NOW")
		return made
	var command: Dictionary = {"do": "move_flight", "flight": flight.index, "stand": gate}
	var problem: String = _airport.sim.check(command)
	if problem.is_empty():
		made.words = _tr("GATE_FREE")
	elif problem == "stand_taken":
		made.state = GateChoice.State.TAKEN
		made.words = _who_is_there(flight, gate)
	else:
		made.state = GateChoice.State.CLOSED
		made.words = _tr(_reason(problem, gate))
	return made


## "7", or "A" for a carousel.
func name_of(gate: int) -> String:
	return Doors.short(_airport, gate)


## "Gate 7: free", or what stands in the way there.
func clash(gate: int, why: String) -> String:
	return Doors.words(_airport, "GATE_PLAN_CLASH", gate, {"why": why})


## "Gate 7".
func title_of(gate: int) -> String:
	return Doors.title(_airport, gate)


## Why nobody can leave from a gate at all, empty when it stands on land of the airport.
func shut_reason(gate: int) -> String:
	for flight: Dictionary in _airport.flights():
		var command: Dictionary = {
			"do": "move_flight", "flight": Fields.whole(flight, "id"), "stand": gate
		}
		var problem: String = _airport.sim.check(command)
		if problem == "no_ground" or problem == "nothing_there":
			return _tr(REASONS[problem])
	return ""


## Every gate nobody can leave from, with the reason.
func shut() -> Dictionary[int, String]:
	var found: Dictionary[int, String] = {}
	for gate: int in count:
		var reason: String = shut_reason(gate)
		if not reason.is_empty():
			found[gate] = reason
	return found


## The full hours from the first door to the last: the seconds of the day and what the clock says.
func hours(flights: Array[FlightNow]) -> Dictionary[float, String]:
	var first: float = INF
	var last: float = 0.0
	for flight: FlightNow in flights:
		first = minf(first, flight.opens)
		last = maxf(last, flight.closes)
	var clock: Array = Fields.list(_airport.map, "clock")
	var from: float = clock[0]
	var to: float = clock[1]
	var minute: float = Fields.number(_airport.map, "day_seconds") / (to - from)
	var found: Dictionary[float, String] = {}
	if flights.is_empty():
		return found
	var hour: int = floori((from + first / minute) / HOUR)
	while found.is_empty() or found.keys()[-1] < last:
		var seconds: float = (hour * HOUR - from) * minute
		found[seconds] = "%d:00" % (hour % 24)
		hour += 1
	return found


func _reason(problem: String, gate: int) -> String:
	if problem == "wrong_door":
		return "GATE_WRONG_HOME" if gate >= numbered else "GATE_WRONG_GATE"
	return REASONS[problem] if REASONS.has(problem) else "ERROR_" + problem.to_upper()


func _who_is_there(mine: FlightNow, gate: int) -> String:
	for state: Dictionary in _airport.sim.flights():
		var opens: float = Fields.number(state, "open") / Airport.TICKS_PER_SECOND
		var closes: float = Fields.number(state, "close") / Airport.TICKS_PER_SECOND
		var is_other: bool = Fields.whole(state, "id") != mine.index
		if is_other and Fields.whole(state, "stand") == gate:
			if opens < mine.closes and mine.opens < closes:
				var is_known: bool = Fields.flag(state, "is_known")
				return _tr("GATE_TAKEN" if is_known else "GATE_KEPT").format(
					{
						"flight": str(_airport.flight_defs[Fields.whole(state, "id")]["code"]),
						"from": _airport.clock_text(opens),
						"to": _airport.clock_text(closes)
					}
				)
	return _tr("ERROR_STAND_TAKEN")


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
