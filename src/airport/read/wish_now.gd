class_name WishNow
extends RefCounted
## A wish of today and how far it is, or how it went.

enum State { OPEN, KEPT, BROKEN, TOO_FEW }

var title: String = ""
var rule: String = ""
var flights: Array[FlightNow] = []
var state: State = State.OPEN
## "34 of 90".
var count: String = ""
## What the first bag did that broke it, and where.
var slip: String = ""
var cell: Vector2i = Floors.NOWHERE


func has_place() -> bool:
	return state == State.BROKEN and cell != Floors.NOWHERE


func reads_like(other: WishNow) -> bool:
	return title == other.title and count == other.count and slip == other.slip
