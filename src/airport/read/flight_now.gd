class_name FlightNow
extends RefCounted
## One flight of the day as the boards know it.

## As in sim::flight::Phase, without the flights that do not fly.
enum Phase { OFF, EXPECTED, ARRIVED, OPEN, CLOSED, GONE }

const NOBODY_KNOWS: int = -1

## Its code: the name in the content, on the plate and in every save.
var id: StringName
## Its place in the airport file, for the colours and symbols that the simulation paints.
var index: int = 0
var to: String = ""
## Everywhere its bags come down, in short: "3+H2".
var halls: String = ""
var hall: int = 0
var color: Color
var ink: Color
var symbol: int = 1
var phase: Phase = Phase.EXPECTED
## From 0, NOBODY_KNOWS until the tower names it: then it is one from `first_gate` to `last_gate`.
var gate: int = NOBODY_KNOWS
var first_gate: int = NOBODY_KNOWS
var last_gate: int = NOBODY_KNOWS
## The first place that is a carousel and no gate, see [Doors].
var first_family: int = 99
## Seconds since the airport opened, and the same on the clock in the hall.
var opens: float = 0.0
var closes: float = 0.0
var opens_text: String = ""
var closes_text: String = ""
var planned: int = 0
var checked_in: int = 0
var loaded: int = 0
var lost: int = 0
## Bags below that cannot get there in time any more.
var doomed: int = 0
## Something in the plan keeps its bags away from the gate.
var has_fault: bool = false
## Why nobody can move it to another gate, as the ending of an ERROR text. Empty when one can.
var fixed: StringName = &""
## Goes up whenever something above has changed.
var stamp: int = 0


## Gone wrong for good or about to.
func at_risk() -> int:
	return lost + doomed


func is_in_trouble() -> bool:
	return (doomed > 0 or has_fault) and is_ahead()


## Whether its door has still to close.
func is_ahead() -> bool:
	return phase < Phase.CLOSED


func is_full() -> bool:
	return loaded >= planned


func share() -> float:
	return 0.0 if planned == 0 else float(loaded) / planned


## Whether it brings people home instead of taking them away.
func is_homeward() -> bool:
	return gate >= first_family


## Where it goes, or where its people come from.
func where() -> String:
	return tr("FLIGHT_COMES_FROM").format({"to": to}) if is_homeward() else to


## "4", "A" for a carousel, "4-6" while it may be any of these, or "?".
func gate_text() -> String:
	if gate >= 0:
		return Doors.letter(gate, first_family)
	if first_gate < 0:
		return "?"
	if first_gate == last_gate:
		return str(first_gate + 1)
	return "%d-%d" % [first_gate + 1, last_gate + 1]
