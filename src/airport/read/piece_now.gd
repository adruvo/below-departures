class_name PieceNow
extends RefCounted
## Something that may stand in front of the desks of a hall, see sim::upstairs.

const SIGNPOST: StringName = &"signpost"
## A corner in which the people of one flight say goodbye.
const GOODBYE: StringName = &"goodbye"

var id: StringName
var title: String = ""
## What it does to the bags of this hall.
var job: String = ""
var cost: int = 0
var is_up: bool = false
## Whom a signpost sends to the next hall or who says goodbye, "" for nobody.
var flight: String = ""


## Whether it has to be told a flight.
func asks_for_flight() -> bool:
	return id == SIGNPOST or id == GOODBYE
