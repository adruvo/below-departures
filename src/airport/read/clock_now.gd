class_name ClockNow
extends RefCounted
## The time of the airport. One object that is written in every frame.

## The day that runs or comes next, from 1.
var day: int = 1
var is_day: bool = false
## Since midnight, on the clock in the hall.
var minutes: int = 0
## Of the simulation, since the airport opened this morning.
var seconds: float = 0.0


func text() -> String:
	return "%02d:%02d" % [int(minutes / 60.0), minutes % 60]
