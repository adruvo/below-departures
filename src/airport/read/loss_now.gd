class_name LossNow
extends RefCounted
## Bags of the last day that did not catch their plane, all for the same reason.

var bags: int = 0
var title: String = ""
## Since when.
var since: String = ""
var flights: Array[FlightNow] = []
var cell: Vector2i = Floors.NOWHERE


func has_place() -> bool:
	return cell != Floors.NOWHERE
