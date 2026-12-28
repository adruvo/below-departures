class_name Parking
extends RefCounted
## Where the plane of a flight stands. One that leaves stands at its gate. One that comes home
## stands at the nearest gate nobody needs in that time, and its bags are driven to the hatch.

const NOWHERE: int = -1
## Ticks between two planes at one gate, for the push back of one and the arrival of the other.
const APART: int = 25 * int(Airport.TICKS_PER_SECOND)


static func of(airport: Airport, flight: Dictionary, flights: Array[Dictionary]) -> int:
	var stand: int = Fields.whole(flight, "stand")
	if not Doors.is_family(airport, stand):
		return stand
	var hatch: int = airport.source_cell(Fields.whole(flight, "hall")).x
	var built: PackedByteArray = airport.sim.built_stands()
	var best: int = NOWHERE
	for gate: int in Doors.gates(airport):
		if built[gate] == 0 or not _is_free(gate, flight, flights):
			continue
		if best == NOWHERE or _away(airport, gate, hatch) < _away(airport, best, hatch):
			best = gate
	return best


static func _is_free(gate: int, flight: Dictionary, flights: Array[Dictionary]) -> bool:
	for other: Dictionary in flights:
		if Fields.whole(other, "stand") != gate or str(other["phase"]) == "off":
			continue
		var is_before: bool = Fields.whole(other, "close") + APART < Fields.whole(flight, "open")
		var is_after: bool = Fields.whole(other, "open") > Fields.whole(flight, "close") + APART
		if not is_before and not is_after:
			return false
	return true


static func _away(airport: Airport, gate: int, column: int) -> int:
	return absi(airport.chute_cell(gate).x - column)
