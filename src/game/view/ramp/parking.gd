class_name Parking
extends RefCounted
## Where the planes stand. One that leaves stands at its gate. One that comes home stands at the
## nearest gate nobody needs in that time, and its bags are driven to the hatch.

const NOWHERE: int = -1
## Ticks between two planes at one gate, for the push back of one and the arrival of the other.
const APART: int = 25 * int(Airport.TICKS_PER_SECOND)


## The gate of every flight in the list, or NOWHERE.
static func of(airport: Airport, flights: Array[Dictionary]) -> PackedInt32Array:
	var gates: PackedInt32Array = PackedInt32Array()
	gates.resize(flights.size())
	var homeward: Array[int] = []
	for index: int in flights.size():
		gates[index] = Fields.whole(flights[index], "stand")
		if Doors.is_family(airport, gates[index]):
			gates[index] = NOWHERE
			homeward.append(index)
	homeward.sort_custom(
		func(a: int, b: int) -> bool:
			return Fields.whole(flights[a], "open") < Fields.whole(flights[b], "open")
	)
	for index: int in homeward:
		gates[index] = _nearest(airport, index, flights, gates)
	return gates


static func _nearest(
	airport: Airport, index: int, flights: Array[Dictionary], gates: PackedInt32Array
) -> int:
	var hatch: int = airport.source_cell(Fields.whole(flights[index], "hall")).x
	var built: PackedByteArray = airport.sim.built_stands()
	var best: int = NOWHERE
	var way: int = airport.size.x
	for gate: int in Doors.gates(airport):
		var far: int = absi(airport.chute_cell(gate).x - hatch)
		if far < way and built[gate] == 1 and _is_free(gate, index, flights, gates):
			best = gate
			way = far
	return best


static func _is_free(
	gate: int, index: int, flights: Array[Dictionary], gates: PackedInt32Array
) -> bool:
	var flight: Dictionary = flights[index]
	for at: int in flights.size():
		var other: Dictionary = flights[at]
		if gates[at] != gate or str(other["phase"]) == "off":
			continue
		var is_before: bool = Fields.whole(other, "close") + APART < Fields.whole(flight, "open")
		var is_after: bool = Fields.whole(other, "open") > Fields.whole(flight, "close") + APART
		if not is_before and not is_after:
			return false
	return true
