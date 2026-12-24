class_name RulePreview
extends RefCounted
## What a rule would have done with the last bags that came by, or will do with those of the day.

## The flight of each bag, -1 for one that nobody has read. The oldest first.
var flights: PackedInt32Array = PackedInt32Array()
## 1 for each of them that would leave.
var leaves: PackedByteArray = PackedByteArray()
## How many of them would.
var leaving: int = 0
## Bags on tomorrow's list, or today's, that are meant, and all of them. 0 where the rule asks what
## only shows below.
var day: int = 0
var of_day: int = 0


func count() -> int:
	return flights.size()


func reads_like(other: RulePreview) -> bool:
	return (
		other != null
		and flights == other.flights
		and leaves == other.leaves
		and day == other.day
		and of_day == other.of_day
	)
